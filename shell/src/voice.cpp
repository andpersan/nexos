#include "voice.h"
#include "sys.h"
#include "../third_party/sherpa-onnx/c-api.h"
#include <QCoreApplication>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSocketNotifier>
#include <cmath>
#include <deque>
#include <dlfcn.h>
#include <unistd.h>
#include <vector>

QString Voice::dir() { const QString o = qEnvironmentVariable("NEXOS_VOICE_DIR"); return o.isEmpty() ? QDir::homePath() + "/.local/share/nexos/voice" : o; }

// ------------------------------------------------------------------ the speech engine, loaded when it is there
namespace {
#define ENGINE(X) X(CreateOfflineRecognizer) X(DestroyOfflineRecognizer) X(CreateOfflineStream) X(DestroyOfflineStream) X(AcceptWaveformOffline) X(DecodeOfflineStream) X(GetOfflineStreamResult) X(DestroyOfflineRecognizerResult) \
    X(CreateVoiceActivityDetector) X(DestroyVoiceActivityDetector) X(VoiceActivityDetectorAcceptWaveform) X(VoiceActivityDetectorDetected) X(VoiceActivityDetectorEmpty) X(VoiceActivityDetectorPop) X(VoiceActivityDetectorReset) \
    X(CreateOfflineTts) X(OfflineTtsGenerate) X(DestroyOfflineTtsGeneratedAudio)
struct Engine {
#define X(n) decltype(&SherpaOnnx##n) n = nullptr;
    ENGINE(X)
#undef X
    QString error;
    bool load(const QString &d)
    {
        void *h = dlopen((d + "/lib/libsherpa-onnx-c-api.so").toLocal8Bit().constData(), RTLD_NOW);
        if (!h) { error = QString::fromLocal8Bit(dlerror()); return false; }
#define X(n) n = reinterpret_cast<decltype(n)>(dlsym(h, "SherpaOnnx" #n)); if (!n) { error = "missing " #n; return false; }
        ENGINE(X)
#undef X
        return true;
    }
} E;
constexpr int RATE = 16000;

// "Hey Nesu" as the recognizer spells it: different people, accents and microphones give "hey nessu", "hey nezu", "hay nasu", "inazu"...
struct Wake {
    QStringList own; // what it heard while learning somebody's voice
    static QString plain(const QString &t) { static const QRegularExpression no("[^a-z' ]"); return t.toLower().replace('-', ' ').remove(no).simplified(); }
    // Returns how many characters of the plain text the name takes up, or 0
    int match(const QString &t) const
    {
        static const QRegularExpression hey("^(?:h[aei]+[iy]*|[ae]y|he|hi) ?\\w+$");
        for (const auto &o : own) if (t == o || (t.startsWith(o + " ") && hey.match(o).hasMatch())) return o.size();
        static const QRegularExpression full[] = {
            QRegularExpression("^(?:uh |um |oh |ok |okay )?(?:h?[ae]+[iy]*n?g?|hi+n?|h[ae]i?y*n?'?t?|ay|a) ?(?!nice|nicer|niece|mice|messy|macy|nasa|nazi|mayz|maze|noisy|nosy|max|mexi|necess|nacho|nashi|machi|magi)(?:n|m|kn)[aeiy]*(?:s|z|c|sh|x)+[aeiouhyw]{1,3}(?: ?(?:u|oo|sue|su|zoo))?(?= |$)"),
            QRegularExpression("^(?:h?[aei]+n)[aeiy]*(?:s|z)+(?:u|oo|ue|ew)(?= |$)"),
            QRegularExpression("^(?:hey+|hei|he|hay|ay|hi) (?:n|kn)[aeiy]+(?:ss?|z)? (?:sue?|soo|zoo)(?= |$)"),
            QRegularExpression("^(?:hey+|hay|hei) (?:n|m)[aei]s+(?:er|il|ie|a|o|oo|ou)(?= |$)"),
            QRegularExpression("^h[ea]+y? ?e?ss+[uo]+(?= |$)")};
        for (const auto &r : full) if (const auto m = r.match(t); m.hasMatch()) return m.capturedLength();
        // Weaker spellings only count when they are all that was said
        static const QRegularExpression weak("^(?:hey+|hei|he|hay|ay|hi|hang|heang|heing|hein|hin|hing|heany|hangy|hein't|het|hen)(?:(?: (?:n|m|me|mi|miss|niss|nis|needs|know|knows|knowiss|nel|nin|than|met|neat))* ?(?:neu|niu|nu|noo|neeu|new|knew|meu|miu|mu|sue|su|soo|nsu|nzu|nzzu|mzu|natu|netu|nessa|nacy|zoo|meru|neru|nitu|nito|neatew|neheew|nehew|nuses|nessie|messi|nasa|nayu|meiu|nizer|nezer)|(?: (?:n|m|me|mi|miss|niss|nis|needs|know|knows|knowiss|nel|nin|than|met|neat))+ (?:you|u|soup|use)| (?:n|m) (?:too|two|to|no))$");
        const auto m = weak.match(t);
        return m.hasMatch() ? m.capturedLength() : 0;
    }
};

class Ears : public QObject {
public:
    Ears(const QJsonObject &o, QObject *parent) : QObject(parent)
    {
        m_wakeOn = o["wake"].toBool(); m_source = o["source"].toString(); m_speed = qBound(.6, o["speed"].toDouble(1), 1.6);
        for (const auto &v : o["own"].toArray()) m_wake.own << v.toString();
        m_giveUp.setSingleShot(true); connect(&m_giveUp, &QTimer::timeout, this, [this] { if (m_state == Listening && !m_speaking) { m_state = Idle; say({{"e", "silence"}, {"dead", m_peak < 3}}); rest(); } });
        // Without "Hey Nesu" there is nothing to wait for: leave after a while and give the memory back
        m_bye.setSingleShot(true); m_bye.setInterval(90000); connect(&m_bye, &QTimer::timeout, qApp, &QCoreApplication::quit);
    }
    static void say(const QJsonObject &o) { const QByteArray b = QJsonDocument(o).toJson(QJsonDocument::Compact) + "\n"; fwrite(b.constData(), 1, b.size(), stdout); fflush(stdout); }
    bool begin()
    {
        const QString d = Voice::dir();
        if (!E.load(d)) { say({{"e", "error"}, {"t", "engine"}, {"d", E.error}}); return false; }
        const auto path = [&](const char *f) { m_keep.push_back((d + "/" + f).toLocal8Bit()); return m_keep.back().constData(); };
        SherpaOnnxOfflineRecognizerConfig r{};
        r.feat_config.sample_rate = RATE; r.feat_config.feature_dim = 80; r.decoding_method = "greedy_search"; r.max_active_paths = 4;
        r.model_config.nemo_ctc.model = path("ears/model.int8.onnx"); r.model_config.tokens = path("ears/tokens.txt"); r.model_config.num_threads = qBound(1, int(sysconf(_SC_NPROCESSORS_ONLN)) - 1, 2); r.model_config.provider = "cpu";
        m_rec = E.CreateOfflineRecognizer(&r);
        SherpaOnnxVadModelConfig v{};
        v.silero_vad.model = path("ears/vad.onnx"); v.silero_vad.threshold = .5f; v.silero_vad.min_silence_duration = .25f; v.silero_vad.min_speech_duration = .1f; v.silero_vad.window_size = 512; v.silero_vad.max_speech_duration = 30; v.sample_rate = RATE; v.num_threads = 1; v.provider = "cpu";
        m_vad = E.CreateVoiceActivityDetector(&v, 40);
        if (!m_rec || !m_vad) { say({{"e", "error"}, {"t", "engine"}}); return false; }
        if (m_wakeOn) openMic(); else m_bye.start();
        say({{"e", "ready"}});
        return true;
    }
    // Writes down what is said in a sound file, piece by piece
    int transcribe(const QString &file)
    {
        const QString d = Voice::dir(); if (!E.load(d)) { say({{"e", "error"}}); return 1; }
        const auto path = [&](const char *f) { m_keep.push_back((d + "/" + f).toLocal8Bit()); return m_keep.back().constData(); };
        SherpaOnnxOfflineRecognizerConfig r{}; r.feat_config.sample_rate = RATE; r.feat_config.feature_dim = 80; r.decoding_method = "greedy_search"; r.max_active_paths = 4; r.model_config.nemo_ctc.model = path("ears/model.int8.onnx"); r.model_config.tokens = path("ears/tokens.txt"); r.model_config.num_threads = qBound(1, int(sysconf(_SC_NPROCESSORS_ONLN)) - 1, 4); r.model_config.provider = "cpu";
        m_rec = E.CreateOfflineRecognizer(&r); if (!m_rec) { say({{"e", "error"}}); return 1; }
        QProcess p; p.setStandardErrorFile(QProcess::nullDevice()); p.start("ffmpeg", {"-v", "error", "-i", file, "-f", "s16le", "-ar", "16000", "-ac", "1", "-"}); p.waitForFinished(-1); const QByteArray b = p.readAllStandardOutput();
        const auto *x = reinterpret_cast<const qint16 *>(b.constData()); const size_t n = b.size() / 2; size_t at = 0;
        while (at < n) { // cut where it's quietest, between 10 and 22 seconds
            size_t end = std::min(n, at + size_t(RATE) * 22); if (end < n) { double best = 1e18; for (size_t i = at + size_t(RATE) * 10; i + 1600 <= at + size_t(RATE) * 22; i += 800) { double s = 0; for (int k = 0; k < 1600; k++) s += std::abs(x[i + k]); if (s < best) { best = s; end = i + 800; } } }
            std::vector<float> f(end - at); for (size_t i = 0; i < f.size(); i++) f[i] = x[at + i] / 32768.f; f.resize(f.size() + RATE / 2, 0.f);
            say({{"e", "text"}, {"t", decode(f, f.size()).trimmed()}, {"at", double(at) / RATE}, {"done", double(end) / n}}); at = end; }
        say({{"e", "end"}}); return 0;
    }
    void command(const QString &c)
    {
        const QString k = c.section(' ', 0, 0), a = c.section(' ', 1);
        m_bye.stop();
        if (k == "listen") { hush(); m_teach = false; listen(); }
        else if (k == "teach") { hush(); m_teach = true; listen(); }
        else if (k == "learned") { m_wake.own = a.split('|', Qt::SkipEmptyParts); m_teach = false; }
        else if (k == "stop") { hush(); m_teach = false; m_state = Idle; drop(); rest(); }
        else if (k == "wake") { m_wakeOn = a == "on"; if (m_wakeOn) openMic(); else if (m_state == Idle) rest(); }
        else if (k == "speed") m_speed = qBound(.6, a.toDouble(), 1.6);
        else if (k == "say") speak(a);
        else if (k == "hush") { hush(); rest(); }
        else if (k == "quit") qApp->quit();
    }
private:
    enum State { Idle, Listening };
    void rest() { if (!m_wakeOn && m_state == Idle && !m_speaking) { closeMic(); m_bye.start(); } }
    void openMic()
    {
        if (m_mic) return;
        // With no microphone the "default source" is the computer's own sound: don't listen to that
        const QString test = qEnvironmentVariable("NEXOS_MIC");
        if (test.isEmpty()) {
            QProcess p; p.start("pactl", {"get-default-source"}); p.waitForFinished(2500);
            const QString s = QString::fromUtf8(p.readAllStandardOutput()).trimmed();
            if (m_source.isEmpty() && (s.isEmpty() || s.endsWith(".monitor") || s == "@DEFAULT_SOURCE@")) { say({{"e", "error"}, {"t", "microphone"}}); QTimer::singleShot(8000, this, [this] { if (m_wakeOn) openMic(); }); return; }
        }
        m_mic = new QProcess(this);
        connect(m_mic, &QProcess::readyReadStandardOutput, this, [this] { hear(m_mic->readAllStandardOutput()); });
        connect(m_mic, &QProcess::finished, this, [this] { if (!m_mic) return; m_mic->deleteLater(); m_mic = nullptr; if (qEnvironmentVariableIsSet("NEXOS_MIC")) { hear(QByteArray(RATE * 4, 0)); say({{"e", "end"}}); return; } if (m_wakeOn || m_state == Listening) QTimer::singleShot(3000, this, [this] { if (m_wakeOn || m_state == Listening) openMic(); }); });
        if (!test.isEmpty()) m_mic->start("sh", {"-c", test});
        else { QStringList a{"--format=s16le", "--rate=16000", "--channels=1", "--latency-msec=40", "--client-name=Nesu", "--stream-name=Listening"}; if (!m_source.isEmpty()) a << "-d" << m_source; m_mic->start("parec", a); }
    }
    void closeMic() { if (auto *p = m_mic) { m_mic = nullptr; p->disconnect(); p->kill(); p->waitForFinished(400); p->deleteLater(); } m_left.clear(); m_ring.clear(); drop(); }
    void drop() { m_talking = false; m_buf.clear(); m_quiet = 0; m_checks = 0; m_ignore = false; m_partialAt = 0; if (m_vad) E.VoiceActivityDetectorReset(m_vad); }
    void listen() { m_peak = 0; drop(); m_ring.clear(); m_state = Listening; m_giveUp.start(m_teach ? 9000 : 7000); say({{"e", "listening"}}); openMic(); }
    QString decode(const std::vector<float> &x, size_t n)
    {
        std::vector<float> y(4800, 0.f); y.insert(y.end(), x.begin(), x.begin() + n); y.insert(y.end(), 6400, 0.f);
        QElapsedTimer clock; clock.start();
        auto *s = E.CreateOfflineStream(m_rec); E.AcceptWaveformOffline(s, RATE, y.data(), int(y.size())); E.DecodeOfflineStream(m_rec, s);
        auto *r = E.GetOfflineStreamResult(s); const QString t = r && r->text ? QString::fromUtf8(r->text).simplified() : QString();
        if (r) E.DestroyOfflineRecognizerResult(r); E.DestroyOfflineStream(s);
        m_cost = clock.elapsed() / 1000.0; // on a slow computer the live preview is left out, so that the answer comes sooner
        return t;
    }
    void hear(const QByteArray &in)
    {
        m_left += in;
        while (m_left.size() >= 1024) {
            float w[512]; const auto *p = reinterpret_cast<const qint16 *>(m_left.constData()); double e = 0;
            for (int i = 0; i < 512; i++) { m_peak = qMax(m_peak, qAbs(int(p[i]))); w[i] = p[i] / 32768.f; e += w[i] * w[i]; }
            m_left.remove(0, 1024);
            if (m_speaking) { m_ring.clear(); continue; } // its own voice doesn't count
            window(w, std::sqrt(e / 512));
        }
    }
    void window(const float *w, double rms)
    {
        E.VoiceActivityDetectorAcceptWaveform(m_vad, w, 512);
        while (!E.VoiceActivityDetectorEmpty(m_vad)) E.VoiceActivityDetectorPop(m_vad); // the pieces are kept here, not there
        const bool voice = E.VoiceActivityDetectorDetected(m_vad);
        if (m_state == Listening && ++m_tick % 3 == 0) say({{"e", "level"}, {"v", std::round(qBound(0.0, 1 + std::log10(rms + 1e-5) / 2.4, 1.0) * 100) / 100}});
        if (!m_talking) {
            m_ring.insert(m_ring.end(), w, w + 512);
            while (m_ring.size() > RATE * .55) m_ring.erase(m_ring.begin(), m_ring.begin() + 512);
            if (!voice) return;
            m_talking = true; m_buf.assign(m_ring.begin(), m_ring.end()); m_ring.clear(); m_quiet = 0; m_checks = 0; m_ignore = false; m_partialAt = m_buf.size(); m_giveUp.stop();
            return;
        }
        if (!m_ignore) m_buf.insert(m_buf.end(), w, w + 512);
        m_quiet = voice ? 0 : m_quiet + 512;
        const bool over = m_quiet > (m_ignore || m_state == Idle ? RATE * .3 : RATE * .55) || m_buf.size() > size_t(RATE * 16);
        if (m_state == Idle) {
            // Asleep: look at the first moments of what somebody says, and forget the rest unless it's the name
            if (!m_ignore && !m_teach && (over || (m_checks == 0 && m_buf.size() > RATE * 1.45) || (m_checks == 1 && m_buf.size() > RATE * 2.1))) {
                m_checks++;
                const QString t = Wake::plain(decode(m_buf, m_buf.size()));
                if (m_wake.match(t)) { m_state = Listening; m_named = true; say({{"e", "wake"}, {"t", t}}); if (!over) return; }
                else if (m_checks >= 2) { m_ignore = true; m_buf.clear(); m_buf.shrink_to_fit(); }
            }
            if (over && m_state == Idle) { drop(); return; }
            if (m_state == Idle) return;
        }
        if (!over) {
            if (!m_teach && m_buf.size() - m_partialAt > RATE * qMax(.7, m_cost * 5) && m_cost < .6) { m_partialAt = m_buf.size(); const QString t = strip(decode(m_buf, m_buf.size())); if (!t.isEmpty()) say({{"e", "partial"}, {"t", t}}); }
            return;
        }
        const QString raw = decode(m_buf, m_buf.size());
        drop();
        if (m_teach) { m_state = Idle; say({{"e", "taught"}, {"t", Wake::plain(raw)}}); rest(); return; }
        const QString t = strip(raw);
        const bool named = std::exchange(m_named, false);
        if (t.isEmpty()) { if (named || m_giveUp.isActive()) { m_giveUp.start(7000); say({{"e", "listening"}}); return; } m_state = Idle; say({{"e", "silence"}}); rest(); return; }
        m_state = Idle; say({{"e", "heard"}, {"t", t}}); rest();
    }
    // Takes "Hey Nesu" off the front
    QString strip(const QString &raw)
    {
        const QString t = Wake::plain(raw); const int n = m_wake.match(t);
        if (!n) return raw;
        // drop as many words from the original as the name took
        int words = t.left(n).count(' ') + 1; QStringList l = raw.split(' ', Qt::SkipEmptyParts);
        while (words-- > 0 && !l.isEmpty()) l.removeFirst();
        return l.join(' ');
    }
    void hush() { m_say.clear(); if (auto *p = m_out) { m_out = nullptr; p->disconnect(); p->kill(); p->waitForFinished(300); p->deleteLater(); } if (m_speaking) { m_speaking = false; say({{"e", "spoken"}}); } }
    void speak(const QString &t)
    {
        hush();
        if (!m_tts) {
            const QString d = Voice::dir();
            const auto path = [&](const char *f) { m_keep.push_back((d + "/" + f).toLocal8Bit()); return m_keep.back().constData(); };
            SherpaOnnxOfflineTtsConfig c{};
            c.model.vits.model = path("mouth/voice.onnx"); c.model.vits.tokens = path("mouth/tokens.txt"); c.model.vits.data_dir = path("mouth/espeak-ng-data"); c.model.vits.noise_scale = .667f; c.model.vits.noise_scale_w = .8f; c.model.vits.length_scale = 1;
            c.model.num_threads = 2; c.model.provider = "cpu"; c.max_num_sentences = 1; c.silence_scale = .2f;
            m_tts = E.CreateOfflineTts(&c);
        }
        if (!m_tts) { say({{"e", "spoken"}}); return; }
        // Sentence by sentence, so that long answers start right away
        static const QRegularExpression end("(?<=[.!?:])\\s+");
        m_say = t.simplified().split(end, Qt::SkipEmptyParts); m_speaking = true;
        next();
    }
    void next()
    {
        if (m_say.isEmpty()) { m_speaking = false; say({{"e", "spoken"}}); QTimer::singleShot(120, this, [this] { rest(); }); return; }
        const auto *a = E.OfflineTtsGenerate(m_tts, m_say.takeFirst().toUtf8().constData(), 0, float(m_speed));
        if (!a || a->n < 1) { if (a) E.DestroyOfflineTtsGeneratedAudio(a); QTimer::singleShot(0, this, &Ears::nextLater); return; }
        const QByteArray pcm(reinterpret_cast<const char *>(a->samples), a->n * int(sizeof(float))); const int rate = a->sample_rate; const double secs = double(a->n) / rate;
        E.DestroyOfflineTtsGeneratedAudio(a);
        say({{"e", "speaking"}, {"s", secs}});
        m_out = new QProcess(this);
        connect(m_out, &QProcess::finished, this, [this] { if (m_out) { m_out->deleteLater(); m_out = nullptr; } next(); });
        connect(m_out, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) { if (m_out) { m_out->deleteLater(); m_out = nullptr; } m_say.clear(); next(); } });
        const QString test = qEnvironmentVariable("NEXOS_SPEAKER");
        if (!test.isEmpty()) m_out->start("sh", {"-c", test, "sh", QString::number(rate)});
        else m_out->start("pacat", {"--playback", "--format=float32le", "--rate=" + QString::number(rate), "--channels=1", "--latency-msec=80", "--client-name=Nesu", "--stream-name=Nesu"});
        m_out->write(pcm); m_out->closeWriteChannel();
    }
    void nextLater() { next(); }
    const SherpaOnnxOfflineRecognizer *m_rec = nullptr; const SherpaOnnxVoiceActivityDetector *m_vad = nullptr; const SherpaOnnxOfflineTts *m_tts = nullptr;
    std::deque<QByteArray> m_keep;
    QProcess *m_mic = nullptr, *m_out = nullptr;
    QByteArray m_left; std::vector<float> m_buf; std::deque<float> m_ring;
    State m_state = Idle; Wake m_wake; QString m_source; QStringList m_say; QTimer m_giveUp, m_bye;
    bool m_wakeOn = false, m_teach = false, m_talking = false, m_ignore = false, m_named = false, m_speaking = false;
    int m_peak = 0, m_quiet = 0, m_checks = 0, m_tick = 0; size_t m_partialAt = 0; double m_speed = 1, m_cost = 0;
};
}

int runVoice(int argc, char **argv)
{
    QCoreApplication g(argc, argv);
    if (nice(5) == -1) {} // never in the way of what you're doing
    if (argc > 3 && !qstrcmp(argv[2], "read")) { Ears e({}, &g); return e.transcribe(QString::fromLocal8Bit(argv[3])); }
    Ears ears(QJsonDocument::fromJson(argc > 2 ? QByteArray(argv[2]) : QByteArray("{}")).object(), &g);
    if (!ears.begin()) return 1;
    QSocketNotifier in(0, QSocketNotifier::Read);
    QByteArray buf;
    QObject::connect(&in, &QSocketNotifier::activated, &g, [&] {
        char b[4096]; const ssize_t n = read(0, b, sizeof b);
        if (n <= 0) { in.setEnabled(false); if (!qEnvironmentVariableIsSet("NEXOS_MIC")) g.quit(); return; }
        buf.append(b, n);
        for (int i; (i = buf.indexOf('\n')) >= 0;) { const QString l = QString::fromUtf8(buf.left(i)); buf.remove(0, i + 1); ears.command(l); }
    });
    return g.exec();
}

// ------------------------------------------------------------------ the desktop's side
Voice::Voice(QObject *parent) : QObject(parent) {}
Voice::~Voice() { if (m_p) { m_p->disconnect(); m_p->closeWriteChannel(); if (!m_p->waitForFinished(500)) m_p->kill(); } }
bool Voice::installed() const { return QFile::exists(dir() + "/done"); }
void Voice::start(const QVariantMap &o)
{
    if (m_p || !installed()) return;
    m_p = new QProcess(this); m_ready = false;
    m_p->setProcessEnvironment(cleanEnv());
    m_p->setStandardErrorFile(QProcess::nullDevice());
    connect(m_p, &QProcess::readyReadStandardOutput, this, [this] {
        while (m_p && m_p->canReadLine()) {
            const QVariantMap e = QJsonDocument::fromJson(m_p->readLine()).toVariant().toMap();
            if (e["e"] == "ready") { m_ready = true; for (const auto &c : std::exchange(m_wait, {})) m_p->write(c.toUtf8() + "\n"); emit changed(); }
            emit event(e);
        }
    });
    const auto gone = [this] { if (!m_p) return; m_p->disconnect(); m_p->deleteLater(); m_p = nullptr; m_ready = false; emit changed(); emit event({{"e", "gone"}}); };
    connect(m_p, &QProcess::finished, this, gone);
    connect(m_p, &QProcess::errorOccurred, this, [gone](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) gone(); });
    m_p->start(QCoreApplication::applicationFilePath(), {"voice", QString::fromUtf8(QJsonDocument::fromVariant(o).toJson(QJsonDocument::Compact))});
    emit changed();
}
void Voice::stop() { m_wait.clear(); if (m_p) m_p->write("quit\n"); }
void Voice::send(const QString &c) { QString l = c; l.replace('\n', ' '); if (m_p && m_ready) m_p->write(l.toUtf8() + "\n"); else m_wait << l; }
