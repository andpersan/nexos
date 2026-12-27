#include "sys.h"
#include <QTimeZone>
#include "icons.h"
#include <QClipboard>
#include <QDBusConnection>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QLocale>
#include <QRegion>
#include <QSaveFile>
#include <QRegularExpression>
#include <QtEndian>
#include <QJSEngine>
#include <QtQml>
static QString slurp(const QString &p) { QFile f(p); return f.open(QFile::ReadOnly) ? QString::fromUtf8(f.readAll()) : QString(); }
static QString backlight() { auto l = QDir("/sys/class/backlight").entryList(QDir::Dirs | QDir::NoDotAndDotDot); return l.isEmpty() ? QString() : "/sys/class/backlight/" + l.first(); }

Sys::Sys(bool status, QObject *parent) : QObject(parent)
{
    m_clock.setSingleShot(true);
    connect(&m_clock, &QTimer::timeout, this, &Sys::clock);
    clock();
    if (!status) return;
    m_audioLater.setSingleShot(true); m_audioLater.setInterval(60);
    m_netLater.setSingleShot(true); m_netLater.setInterval(300);
    connect(&m_audioLater, &QTimer::timeout, this, &Sys::pollAudio);
    connect(&m_netLater, &QTimer::timeout, this, &Sys::refreshNet);
    connect(&m_slow, &QTimer::timeout, this, [this] { pollPower(); });
    m_slow.start(15000);
    pollPower(); pollAudio(); pollLight(); refreshNet();
    auto follow = [this](const QString &prog, const QStringList &args, QTimer *t, const char *only) {
        auto *p = new QProcess(this);
        // Only react to real changes: asking for the volume is itself an event, and must not trigger another question.
        connect(p, &QProcess::readyRead, this, [p, t, only] { const QByteArray d = p->readAll(); if ((!only || d.contains(only)) && !t->isActive()) t->start(); });
        auto again = [p, prog, args] { QTimer::singleShot(4000, p, [=] { p->start(prog, args); }); };
        connect(p, &QProcess::finished, p, again);
        connect(p, &QProcess::errorOccurred, p, [again](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) return; });
        p->start(prog, args);
    };
    follow("pactl", {"subscribe"}, &m_audioLater, "on sink #");
    auto bus = QDBusConnection::systemBus();
    for (const char *sig : {"StateChanged", "DeviceAdded", "DeviceRemoved"}) bus.connect("org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager", sig, this, SLOT(netChanged()));
    bus.connect("org.freedesktop.NetworkManager", QString(), "org.freedesktop.NetworkManager.Device", "StateChanged", this, SLOT(netChanged()));
    const QString t = QDir::homePath() + "/.local/share/Trash/files";
    QDir().mkpath(t);
    m_trashWatch.addPath(t);
    connect(&m_trashWatch, &QFileSystemWatcher::directoryChanged, this, &Sys::pollTrash);
    pollTrash();
}
// Wakes up once a minute, or every second while something shows seconds. Never sleeps longer than 20 s, so the time is right after the computer wakes.
void Sys::clock()
{
    static int shown = -1;
    const QTime t = QTime::currentTime();
    if (m_fine || t.minute() != shown) { shown = t.minute(); emit tick(); }
    m_clock.start(m_fine ? 1005 - t.msec() : qMin(20000, (60 - t.second()) * 1000 - t.msec() + 5));
}
void Sys::pollTrash()
{
    const QString t = QDir::homePath() + "/.local/share/Trash/files";
    if (!m_trashWatch.directories().contains(t)) { QDir().mkpath(t); m_trashWatch.addPath(t); }
    const bool full = !QDir(t).isEmpty(QDir::AllEntries | QDir::Hidden | QDir::System | QDir::NoDotAndDotDot);
    if (full != m_trash) { m_trash = full; emit trash(); }
}
QProcessEnvironment cleanEnv() { static const QProcessEnvironment e = QProcessEnvironment::systemEnvironment(); return e; }
bool detach(const QStringList &cmd, const QString &dir)
{
    if (cmd.isEmpty()) return false;
    QProcess p;
    p.setProgram(cmd.first()); p.setArguments(cmd.mid(1)); p.setWorkingDirectory(dir.isEmpty() ? QDir::homePath() : dir); p.setProcessEnvironment(cleanEnv());
    return p.startDetached();
}
bool Sys::live() const { return QFile::exists("/run/live/medium") || QFile::exists("/lib/live/mount/medium"); }
QString Sys::home() const { return QDir::homePath(); }
bool Sys::hasBrightness() const { return !backlight().isEmpty(); }
void Sys::run(const QStringList &cmd, const QJSValue &done, const QString &input)
{
    if (cmd.isEmpty()) return;
    auto *p = new QProcess(this);
    p->setProcessEnvironment(cleanEnv());
    auto finish = [p, done](int code) {
        if (done.isCallable()) { QJSValue f = done; f.call({code, QString::fromUtf8(p->readAllStandardOutput()), QString::fromUtf8(p->readAllStandardError())}); }
        p->deleteLater();
    };
    connect(p, &QProcess::finished, this, [finish](int code) { finish(code); });
    connect(p, &QProcess::errorOccurred, this, [finish](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) finish(127); });
    p->start(cmd.first(), cmd.mid(1));
    if (!input.isEmpty()) p->write(input.toUtf8());
    p->closeWriteChannel();
}
QObject *Sys::stream(const QStringList &cmd, const QJSValue &chunk, const QJSValue &done)
{
    auto *p = new QProcess(this);
    p->setProcessChannelMode(QProcess::MergedChannels);
    connect(p, &QProcess::readyRead, this, [p, chunk] { QJSValue f = chunk; f.call({QString::fromUtf8(p->readAll())}); });
    connect(p, &QProcess::finished, this, [p, done](int code) { if (done.isCallable()) { QJSValue f = done; f.call({code}); } p->deleteLater(); });
    connect(p, &QProcess::errorOccurred, this, [p, done](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) { if (done.isCallable()) { QJSValue f = done; f.call({127}); } p->deleteLater(); } });
    p->start(cmd.first(), cmd.mid(1));
    return p;
}
void Sys::stopStream(QObject *o) { if (auto *p = qobject_cast<QProcess *>(o)) p->terminate(); }
void Sys::spawn(const QStringList &cmd) { detach(cmd); }
void Sys::print(const QString &t) const { printf("%s\n", t.toUtf8().constData()); fflush(stdout); }
QString Sys::read(const QString &p) const { return slurp(p); }
bool Sys::write(const QString &p, const QString &t) const { QDir().mkpath(QFileInfo(p).path()); QSaveFile f(p); f.setDirectWriteFallback(true); return f.open(QFile::WriteOnly) && f.write(t.toUtf8()) >= 0 && f.commit(); }
bool Sys::exists(const QString &p) const { return QFile::exists(p); }
QVariantList Sys::files(const QString &dir, const QStringList &filters) const
{
    QVariantList out;
    for (const auto &fi : QDir(dir).entryInfoList(filters, QDir::Files, QDir::Name)) out << QVariantMap{{"name", fi.completeBaseName()}, {"path", fi.filePath()}};
    return out;
}
void Sys::inputRegion(QQuickWindow *w, const QVariantList &rects) const
{
    if (!w) return;
    QRegion r;
    for (const auto &v : rects) r += v.toRectF().toAlignedRect();
    w->setMask(r.isEmpty() ? QRegion(-10, -10, 1, 1) : r);
}
void Sys::wm(const QString &method, const QVariantMap &data, const QJSValue &answer) const
{
    const QString path = qEnvironmentVariable("WAYFIRE_SOCKET");
    if (path.isEmpty()) return;
    auto *s = new QLocalSocket(const_cast<Sys *>(this));
    connect(s, &QLocalSocket::connected, s, [=] {
        QByteArray j = QJsonDocument(QJsonObject{{"method", method}, {"data", QJsonObject::fromVariantMap(data)}}).toJson(QJsonDocument::Compact);
        quint32 n = qToLittleEndian<quint32>(j.size());
        s->write(reinterpret_cast<const char *>(&n), 4); s->write(j); s->flush();
    });
    connect(s, &QLocalSocket::readyRead, s, [=] {
        if (answer.isCallable()) {
            if (s->bytesAvailable() < 4) return; const QByteArray h = s->peek(4); const quint32 n = qFromLittleEndian<quint32>(h.constData());
            if (n < 1 << 20 && s->bytesAvailable() < 4 + qint64(n)) return; s->read(4); auto f = answer; auto *e = qjsEngine(this); const auto o = QJsonDocument::fromJson(s->read(n)).object(); if (e) f.call({e->toScriptValue(o.toVariantMap())});
        }
        s->disconnect(); s->deleteLater();
    });
    connect(s, &QLocalSocket::errorOccurred, s, &QObject::deleteLater);
    s->connectToServer(path);
}
QString Sys::iconColor(const QString &n) const
{
    static QHash<QString, QString> known; if (const auto k = known.constFind(n); k != known.constEnd()) return *k;
    const QImage in = (n.startsWith('/') ? QIcon(n) : QIcon::fromTheme(n)).pixmap(48, 48).toImage(); double w[24] = {}, hu[24] = {}, sa[24] = {};
    for (int y = 0; y < in.height(); y++) for (int x = 0; x < in.width(); x++) { const QColor c = in.pixelColor(x, y); float h, s, l; c.getHslF(&h, &s, &l); if (c.alpha() < 128 || h < 0 || s < .2f || l < .1f || l > .93f) continue; const int b = qMin(23, int(h * 24)); w[b] += s; hu[b] += h * s; sa[b] += s * s; }
    int k = 0; for (int i = 1; i < 24; i++) if (w[i] > w[k]) k = i;
    return known[n] = w[k] < 12 ? "#59637A" : QColor::fromHslF(hu[k] / w[k], qBound(.35, sa[k] / w[k], .8), .46).name();
}
void Sys::watch(const QString &d) { if (m_dirs.directories().isEmpty()) connect(&m_dirs, &QFileSystemWatcher::directoryChanged, this, &Sys::dirChanged); if (!m_dirs.directories().contains(d)) m_dirs.addPath(d); }
void Sys::pollPower()
{
    bool has = false, chg = false; int lvl = 100;
    for (const auto &n : QDir("/sys/class/power_supply").entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QString b = "/sys/class/power_supply/" + n;
        if (slurp(b + "/type").trimmed() == "Battery" && slurp(b + "/scope").trimmed() != "Device") { has = true; lvl = slurp(b + "/capacity").trimmed().toInt(); QString st = slurp(b + "/status").trimmed(); chg = st == "Charging" || st == "Full" || st == "Not charging"; }
    }
    if (has != m_hasBat || lvl != m_bat || chg != m_chg) { m_hasBat = has; m_bat = lvl; m_chg = chg; emit power(); }
    pollLight();
}
void Sys::pollLight()
{
    const QString b = backlight();
    if (b.isEmpty()) return;
    int v = qRound(100.0 * slurp(b + "/brightness").trimmed().toDouble() / qMax(1.0, slurp(b + "/max_brightness").trimmed().toDouble()));
    if (v != m_light) { m_light = v; emit light(); }
}
void Sys::pollAudio()
{
    auto *p = new QProcess(this);
    connect(p, &QProcess::errorOccurred, p, &QObject::deleteLater);
    connect(p, &QProcess::finished, this, [this, p] {
        const QString o = QString::fromUtf8(p->readAll());
        auto m = QRegularExpression("([0-9.]+)").match(o);
        if (m.hasMatch()) { int v = qRound(m.captured(1).toDouble() * 100); bool mu = o.contains("MUTED"); if (v != m_vol || mu != m_mute) { m_vol = v; m_mute = mu; emit audio(); } }
        p->deleteLater();
    });
    p->start("wpctl", {"get-volume", "@DEFAULT_AUDIO_SINK@"});
}
void Sys::setVolume(int v)
{
    v = qBound(0, v, 100); m_vol = v; m_mute = false; emit audio();
    QProcess::startDetached("sh", {"-c", QString("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ %1%").arg(v)});
}
void Sys::toggleMute() { m_mute = !m_mute; emit audio(); QProcess::startDetached("wpctl", {"set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"}); }
void Sys::setBrightness(int v) { v = qBound(2, v, 100); m_light = v; emit light(); QProcess::startDetached("brightnessctl", {"-q", "set", QString::number(v) + "%"}); }
void Sys::sound(const QString &n) const { QProcess::startDetached("pw-play", {"/usr/share/sounds/nexos/" + n + ".oga"}); }
void Sys::copy(const QString &t) const { QProcess p; p.start("wl-copy", {}); p.write(t.toUtf8()); p.closeWriteChannel(); p.waitForFinished(1500); }
QString Sys::fmt(const QDateTime &d, const QString &f) const { return QLocale().toString(d, f); }
void Sys::refreshNet()
{
    auto *p = new QProcess(this);
    connect(p, &QProcess::errorOccurred, p, &QObject::deleteLater);
    connect(p, &QProcess::finished, this, [this, p] {
        QVariantMap n{{"type", "none"}, {"name", ""}, {"wifi", false}, {"device", ""}};
        for (const auto &l : QString::fromUtf8(p->readAll()).split('\n', Qt::SkipEmptyParts)) {
            auto f = l.split(':');
            if (f.size() < 4) continue;
            if (f[0] == "wifi") n["wifi"] = true;
            if (f[1].startsWith("connected") && !f[1].contains("externally") && (f[0] == "ethernet" || f[0] == "wifi") && (n["type"] == "none" || f[0] == "ethernet")) { n["type"] = f[0]; n["name"] = f[2]; n["device"] = f[3]; }
        }
        if (n != m_net) { m_net = n; emit network(); }
        p->deleteLater();
    });
    p->start("nmcli", {"-t", "-f", "TYPE,STATE,CONNECTION,DEVICE", "device"});
}

static double lum(const QColor &c) { auto f = [](double v) { return v <= .03928 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); }; return .2126 * f(c.redF()) + .7152 * f(c.greenF()) + .0722 * f(c.blueF()); }
QString Sys::fitAccent(const QString &col) const
{
    QColor c(col);
    if (!c.isValid()) return "#2F7DF6";
    for (int i = 0; i < 40 && 1.05 / (lum(c) + .05) < 2.6; i++) { float h, s, l; c.getHslF(&h, &s, &l); c.setHslF(qMax(0.f, h), s, l * .96f); }
    return c.name().toUpper();
}
QString Sys::accentOf(const QString &w) const
{
    const QImage in = wallpaperImage(w, 96, 60).scaled(96, 60, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    if (in.isNull()) return "#2F7DF6";
    double weight[24] = {}, hue[24] = {}, sat[24] = {};
    for (int y = 0; y < in.height(); y++) for (int x = 0; x < in.width(); x++) {
        float h, s, l; in.pixelColor(x, y).getHslF(&h, &s, &l);
        if (h < 0 || s < .18f || l < .12f || l > .92f) continue;
        const double k = s * s * (1 - std::abs(l - .52) * 1.6); if (k <= 0) continue;
        const int b = qMin(23, int(h * 24)); weight[b] += k; hue[b] += h * k; sat[b] += s * k;
    }
    int best = 0; for (int i = 1; i < 24; i++) if (weight[i] > weight[best]) best = i;
    if (weight[best] < 8) return "#667085"; // no color worth mentioning
    return fitAccent(QColor::fromHslF(hue[best] / weight[best], qBound(.45, sat[best] / weight[best], .85), .54).name());
}
double Sys::lightTop(const QString &w) const
{
    const QImage in = wallpaperImage(w, 64, 40).scaled(64, 40, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    if (in.isNull()) return 0;
    double t = 0; for (int x = 0; x < 64; x++) for (int y = 0; y < 2; y++) t += lum(in.pixelColor(x, y));
    return std::sqrt(t / 128);
}
double Sys::zoned(int y, int mo, int d, int h, int mi, const QString &tz) const
{
    QTimeZone z(tz.toUtf8());
    if (!z.isValid()) if (const QByteArray id = QTimeZone::windowsIdToDefaultIanaId(tz.toUtf8()); !id.isEmpty()) z = QTimeZone(id);   // Outlook writes "Central Standard Time"
    return double(QDateTime(QDate(y, mo, d), QTime(h, mi), z.isValid() ? z : QTimeZone::systemTimeZone()).toMSecsSinceEpoch());
}
QStringList Sys::fonts() const
{
    QStringList out;
    for (const auto &f : QFontDatabase::families(QFontDatabase::Latin)) if (!QFontDatabase::isPrivateFamily(f) && QFontDatabase::isSmoothlyScalable(f) && !f.contains("Emoji") && !f.contains("Fallback") && !f.contains("Math") && !f.contains("Condensed") && !f.contains("Cursor")) out << f;
    return out;
}
