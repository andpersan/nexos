#include "memo.h"
#include <QDir>
#include <QFileInfo>
#include <cmath>
Memo::Memo(QObject *p) : QObject(p) { m_tick.setInterval(50); connect(&m_tick, &QTimer::timeout, this, &Memo::moved); }
Memo::~Memo() { stop(); if (m_mic) { m_mic->disconnect(); m_mic->kill(); m_mic->waitForFinished(500); } if (m_save) { m_save->disconnect(); m_save->waitForFinished(20000); } if (m_raw.isOpen()) m_raw.remove(); }
void Memo::openMic()
{
    QProcess q; q.start("pactl", {"get-default-source"}); q.waitForFinished(2500); const QString s = QString::fromUtf8(q.readAllStandardOutput()).trimmed();
    if (qEnvironmentVariable("NEXOS_MIC").isEmpty() && (s.isEmpty() || s.endsWith(".monitor") || s == "@DEFAULT_SOURCE@")) { emit trouble("microphone"); return; } // that would be the computer's own sound
    m_mic = new QProcess(this);
    connect(m_mic, &QProcess::readyReadStandardOutput, this, [this] {
        QByteArray d = m_left + m_mic->readAllStandardOutput(); if (d.size() % 2) { m_left = d.right(1); d.chop(1); } else m_left.clear();
        m_raw.write(d); m_bytes += d.size(); const auto *x = reinterpret_cast<const qint16 *>(d.constData()); const int n = d.size() / 2;
        for (int i = 0; i < n; i += 2205) { double e = 0; const int k = qMin(2205, n - i); for (int j = 0; j < k; j++) e += double(x[i + j]) * x[i + j]; e = std::sqrt(e / k) / 32768; emit level(e <= 0 ? 0 : qBound(0., (20 * std::log10(e) + 52) / 46, 1.)); }
        emit moved();
    });
    connect(m_mic, &QProcess::finished, this, [this] { if (!m_mic) return; m_mic->deleteLater(); m_mic = nullptr; m_paused = m_bytes > 0; emit changed(); emit trouble("microphone"); });
    if (const QString t = qEnvironmentVariable("NEXOS_MIC"); !t.isEmpty()) m_mic->start("sh", {"-c", t}); else m_mic->start("parec", {"--format=s16le", "--rate=44100", "--channels=1", "--latency-msec=50", "--client-name=Voice Memos", "--stream-name=Recording"});
}
void Memo::record()
{
    if (recording() || m_save) return; stop();
    const QString d = QDir::homePath() + "/.cache/nexos"; QDir().mkpath(d); m_raw.setFileName(d + "/memo.pcm"); if (!m_raw.open(QFile::WriteOnly | QFile::Truncate)) { emit trouble("disk"); return; }
    m_bytes = 0; m_left.clear(); openMic(); if (!m_mic) { m_raw.close(); m_raw.remove(); } emit changed();
}
void Memo::pause(bool on)
{
    if (on && m_mic) { auto *p = m_mic; m_mic = nullptr; p->disconnect(); p->kill(); p->waitForFinished(500); p->deleteLater(); m_paused = true; } else if (!on && m_paused) { m_paused = false; openMic(); if (!m_mic) m_paused = true; }
    emit changed();
}
void Memo::finish(const QString &path)
{
    if (!recording()) return; pause(true); m_paused = false; m_raw.close();
    if (path.isEmpty() || m_bytes < 8000) { m_raw.remove(); emit changed(); return; }
    QDir().mkpath(QFileInfo(path).path()); m_save = new QProcess(this);
    connect(m_save, &QProcess::finished, this, [this, path](int c) { m_save->deleteLater(); m_save = nullptr; if (!c) m_raw.remove(); emit changed(); emit saved(path, c == 0); });
    m_save->start("ffmpeg", {"-v", "error", "-y", "-f", "s16le", "-ar", "44100", "-ac", "1", "-i", m_raw.fileName(), "-c:a", "libmp3lame", "-b:a", "128k", path}); emit changed();
}
void Memo::play(const QString &path, double from)
{
    stop(); m_from = from; m_src = new QProcess(this); m_out = new QProcess(this); m_src->setStandardOutputProcess(m_out);
    connect(m_out, &QProcess::finished, this, [this] { m_out->deleteLater(); m_out = nullptr; if (m_src) { m_src->disconnect(); m_src->kill(); m_src->deleteLater(); m_src = nullptr; } m_from = 0; m_tick.stop(); emit moved(); emit changed(); });
    m_src->start("ffmpeg", {"-v", "error", "-ss", QString::number(from, 'f', 2), "-i", path, "-f", "s16le", "-ar", "44100", "-ac", "2", "-"});
    m_out->start("pacat", {"--playback", "--format=s16le", "--rate=44100", "--channels=2", "--latency-msec=80", "--client-name=Voice Memos"}); m_clock.start(); m_tick.start(); emit changed();
}
void Memo::stop()
{
    if (!m_out) return; m_from = at(); m_tick.stop();
    for (auto *p : {m_src, m_out}) if (p) { p->disconnect(); p->kill(); p->waitForFinished(300); p->deleteLater(); }
    m_src = m_out = nullptr; emit moved(); emit changed();
}
void Memo::look(const QString &path, int bars)
{
    auto *p = new QProcess(this); auto *lv = new QList<float>; auto *rest = new QByteArray; // one value per 50 ms
    const auto eat = [p, lv, rest] { *rest += p->readAllStandardOutput(); const int step = 800; int i = 0; for (; i + step <= rest->size(); i += step) { const auto *x = reinterpret_cast<const qint16 *>(rest->constData() + i); int m = 0; for (int j = 0; j < step / 2; j++) m = qMax(m, std::abs(int(x[j]))); *lv << m / 32768.f; } rest->remove(0, i); };
    connect(p, &QProcess::readyReadStandardOutput, this, eat);
    connect(p, &QProcess::finished, this, [=, this] { eat(); const int n = lv->size(); QVariantList o; if (n) for (int b = 0; b < bars; b++) { float m = 0; const int a = int(qint64(b) * n / bars), z = qMax(a + 1, int(qint64(b + 1) * n / bars)); for (int i = a; i < z && i < n; i++) m = qMax(m, (*lv)[i]); o << double(std::sqrt(m)); } emit looked(path, n / 20., o); delete lv; delete rest; p->deleteLater(); });
    p->start("ffmpeg", {"-v", "error", "-i", path, "-f", "s16le", "-ar", "8000", "-ac", "1", "-"});
}
void Memo::cut(const QString &path, double from, double to, const QString &out)
{
    const QString tmp = out + ".part.mp3"; auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [=, this](int c) { p->deleteLater(); if (!c) { QFile::remove(out); QFile::rename(tmp, out); } else QFile::remove(tmp); emit saved(out, c == 0); });
    p->start("ffmpeg", {"-v", "error", "-y", "-ss", QString::number(from, 'f', 2), "-to", QString::number(to, 'f', 2), "-i", path, "-c:a", "libmp3lame", "-b:a", "128k", tmp});
}
