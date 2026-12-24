#include "sys.h"
#include <QClipboard>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QLocale>
#include <QRegion>
#include <QRegularExpression>
#include <QtEndian>
static QString slurp(const QString &p) { QFile f(p); return f.open(QFile::ReadOnly) ? QString::fromUtf8(f.readAll()) : QString(); }
static QString backlight() { auto l = QDir("/sys/class/backlight").entryList(QDir::Dirs | QDir::NoDotAndDotDot); return l.isEmpty() ? QString() : "/sys/class/backlight/" + l.first(); }

Sys::Sys(bool status, QObject *parent) : QObject(parent)
{
    connect(&m_clock, &QTimer::timeout, this, [this] { emit tick(); m_clock.start(1000 - QTime::currentTime().msec() + 5); });
    m_clock.start(1000 - QTime::currentTime().msec() + 5);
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
    follow("nmcli", {"monitor"}, &m_netLater, nullptr);
}
bool Sys::live() const { return QFile::exists("/run/live/medium") || QFile::exists("/lib/live/mount/medium"); }
QString Sys::home() const { return QDir::homePath(); }
bool Sys::hasBrightness() const { return !backlight().isEmpty(); }
void Sys::run(const QStringList &cmd, const QJSValue &done, const QString &input)
{
    if (cmd.isEmpty()) return;
    auto *p = new QProcess(this);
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
void Sys::spawn(const QStringList &cmd) { if (!cmd.isEmpty()) QProcess::startDetached(cmd.first(), cmd.mid(1), QDir::homePath()); }
QString Sys::read(const QString &p) const { return slurp(p); }
bool Sys::write(const QString &p, const QString &t) const { QDir().mkpath(QFileInfo(p).path()); QFile f(p); return f.open(QFile::WriteOnly) && f.write(t.toUtf8()) >= 0; }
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
void Sys::wm(const QString &method, const QVariantMap &data) const
{
    const QString path = qEnvironmentVariable("WAYFIRE_SOCKET");
    if (path.isEmpty()) return;
    auto *s = new QLocalSocket(const_cast<Sys *>(this));
    connect(s, &QLocalSocket::connected, s, [=] {
        QByteArray j = QJsonDocument(QJsonObject{{"method", method}, {"data", QJsonObject::fromVariantMap(data)}}).toJson(QJsonDocument::Compact);
        quint32 n = qToLittleEndian<quint32>(j.size());
        s->write(reinterpret_cast<const char *>(&n), 4); s->write(j); s->flush();
    });
    connect(s, &QLocalSocket::readyRead, s, &QObject::deleteLater);
    connect(s, &QLocalSocket::errorOccurred, s, &QObject::deleteLater);
    s->connectToServer(path);
}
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
