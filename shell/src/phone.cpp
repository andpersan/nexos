#include "phone.h"
#include "sys.h"
#include <QCoreApplication>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QDBusVariant>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QHostInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalServer>
#include <QNetworkDatagram>
#include <QNetworkInterface>
#include <QProcess>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSslCertificate>
#include <QSslConfiguration>
#include <QSslKey>
#include <QSslSocket>
#include <QTcpServer>
#include <QTemporaryFile>
#include <QUdpSocket>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>
using Managed = QMap<QDBusObjectPath, QMap<QString, QVariantMap>>;
using Messages = QMap<QDBusObjectPath, QVariantMap>;
Q_DECLARE_METATYPE(Managed)
Q_DECLARE_METATYPE(Messages)

namespace {
QString dir() { return QDir::homePath() + "/.local/share/nexos/phone"; }
QString sock() { return qEnvironmentVariable("XDG_RUNTIME_DIR", "/tmp") + "/nexos-phone-link.sock"; }
qint64 now() { return QDateTime::currentMSecsSinceEpoch(); }
QJsonDocument load(const QString &f) { QFile i(dir() + "/" + f); return i.open(QFile::ReadOnly) ? QJsonDocument::fromJson(i.readAll()) : QJsonDocument(); }
void store(const QString &f, const QJsonDocument &d) { QSaveFile o(dir() + "/" + f); if (o.open(QFile::WriteOnly)) { o.setPermissions(QFile::ReadOwner | QFile::WriteOwner); o.write(d.toJson(QJsonDocument::Compact)); o.commit(); } }
qint64 num(const QJsonValue &v, qint64 other) { bool ok = false; const qint64 n = v.isDouble() ? (ok = true, qint64(v.toDouble())) : v.toVariant().toLongLong(&ok); return ok ? n : other; } // some versions write numbers as text
QByteArray line(const QJsonObject &o) { return QJsonDocument(o).toJson(QJsonDocument::Compact) + "\n"; }
// Two spellings of the same number give the same key: +1 (555) 123-4567 and 5551234567
QString key(const QString &n) { QString d; for (const QChar c : n) if (c.isDigit()) d += c; return d.isEmpty() ? n.trimmed().toLower() : d.size() > 10 ? d.right(10) : d; }
QString dialable(const QString &n) { QString d; for (const QChar c : n) if (c.isDigit() || (c == '+' && d.isEmpty()) || c == '*' || c == '#') d += c; return d.left(40); }

// ------------------------------------------------------------------ contacts as phones send them
QString qp(const QString &v, bool quoted)
{
    if (!quoted) { QString r = v; return r.replace("\\,", ",").replace("\\;", ";").replace("\\n", " ").replace("\\\\", "\\"); }
    QByteArray o; const QByteArray b = v.toUtf8();
    for (int i = 0; i < b.size(); i++) { if (b[i] == '=' && i + 2 < b.size()) { o += QByteArray::fromHex(b.mid(i + 1, 2)); i += 2; } else o += b[i]; }
    return QString::fromUtf8(o);
}
QJsonArray vcards(const QString &text)
{
    QJsonArray out; QString t = text; t.replace("\r\n", "\n").replace('\r', '\n').replace(QRegularExpression("=\\n"), "").replace(QRegularExpression("\\n[ \\t]"), "");
    QString name, parts; QJsonArray nums;
    for (const QString &l : t.split('\n')) {
        const int c = l.indexOf(':'); if (c < 1) continue;
        QStringList p = l.left(c).toUpper().split(';'); QString k = p.takeFirst(); if (k.contains('.')) k = k.section('.', 1); const QString v = qp(l.mid(c + 1), p.contains("ENCODING=QUOTED-PRINTABLE") || p.contains("QUOTED-PRINTABLE"));
        if (k == "BEGIN") { name.clear(); parts.clear(); nums = {}; }
        else if (k == "FN") name = v.trimmed();
        else if (k == "N") { const QStringList n = v.split(';'); parts = (n.value(1) + " " + n.value(2) + " " + n.value(0)).simplified(); }
        else if (k == "TEL" && !dialable(v).isEmpty()) { const QString a = p.join(';'); nums.append(QJsonObject{{"n", v.trimmed().left(40)}, {"l", a.contains("CELL") ? "mobile" : a.contains("WORK") ? "work" : a.contains("HOME") ? "home" : a.contains("MAIN") ? "main" : ""}}); }
        else if (k == "END") {
            if (name.isEmpty()) name = parts;
            QJsonArray u; QStringList seen; for (const auto &n : nums) if (!seen.contains(key(n.toObject()["n"].toString()))) { seen << key(n.toObject()["n"].toString()); u.append(n); }
            if (!name.isEmpty() && !u.isEmpty()) out.append(QJsonObject{{"name", name.left(80)}, {"nums", u}});
        }
    }
    return out;
}
}

// ------------------------------------------------------------------ everything about you and your friends stays in one private folder
class Book : public QObject {
    Q_OBJECT
public:
    explicit Book(QObject *p) : QObject(p)
    {
        const auto t = load("threads.json").object(); for (auto i = t.begin(); i != t.end(); ++i) m_threads[i.key()] = i.value().toObject();
        const auto c = load("contacts.json").object(); m_own = c["own"].toArray(); m_phone = c["phone"].toArray(); m_recent = load("recent.json").array();
        m_save.setSingleShot(true); m_save.setInterval(1500); connect(&m_save, &QTimer::timeout, this, &Book::flush); m_tell.setSingleShot(true); m_tell.setInterval(120); connect(&m_tell, &QTimer::timeout, this, [this] { emit threads(); });
        index();
    }
    ~Book() override { if (m_save.isActive()) flush(); }
    void flush() { QJsonObject o; for (auto i = m_threads.begin(); i != m_threads.end(); ++i) o[i.key()] = i.value(); store("threads.json", QJsonDocument(o)); }
    void index() { m_names.clear(); for (const auto *l : {&m_phone, &m_own}) for (const auto &c : *l) for (const auto &n : c.toObject()["nums"].toArray()) m_names[key(n.toObject()["n"].toString())] = c.toObject()["name"].toString(); }
    QString name(const QString &n) const { return m_names.value(key(n)); }
    QJsonArray contacts() const { QMap<QString, QJsonObject> m; for (const auto *l : {&m_phone, &m_own}) for (const auto &c : *l) { auto o = c.toObject(); if (l == &m_own) o["own"] = true; m[o["name"].toString().toLower()] = o; } QJsonArray a; for (const auto &o : m) a.append(o); return a; }
    void setPhone(const QJsonArray &c) { if (c == m_phone) return; m_phone = c; keepPeople(); }
    void addOwn(const QString &name, const QString &n) { dropOwn(name); m_own.append(QJsonObject{{"name", name.trimmed().left(80)}, {"nums", QJsonArray{QJsonObject{{"n", n.trimmed().left(40)}, {"l", ""}}}}}); keepPeople(); }
    void dropOwn(const QString &name) { for (int i = m_own.size() - 1; i >= 0; i--) if (m_own[i].toObject()["name"].toString().compare(name.trimmed(), Qt::CaseInsensitive) == 0) m_own.removeAt(i); keepPeople(); }
    void keepPeople() { store("contacts.json", QJsonDocument(QJsonObject{{"own", m_own}, {"phone", m_phone}})); index(); emit people(); m_tell.start(); }
    QJsonArray recent() const { QJsonArray a; for (const auto &r : m_recent) { auto o = r.toObject(); o["name"] = name(o["n"].toString()).isEmpty() ? o["name"] : QJsonValue(name(o["n"].toString())); a.append(o); } return a; }
    void called(const QString &n, const QString &nm, const QString &how, int secs = 0) { m_recent.prepend(QJsonObject{{"n", n}, {"name", nm}, {"dir", how}, {"t", now()}, {"len", secs}}); while (m_recent.size() > 100) m_recent.removeLast(); store("recent.json", QJsonDocument(m_recent)); emit calls(); }
    void amend(const QString &k, const QJsonValue &v) { if (m_recent.isEmpty()) return; auto o = m_recent[0].toObject(); o[k] = v; m_recent[0] = o; store("recent.json", QJsonDocument(m_recent)); emit calls(); }
    static QString idFor(const QStringList &addr, qint64 tid) { return addr.size() == 1 ? "n" + key(addr[0]) : "g" + QString::number(tid); }
    QString title(const QJsonObject &t) const { QStringList l; for (const auto &a : t["addr"].toArray()) { const QString n = name(a.toString()); l << (n.isEmpty() ? a.toString() : t["addr"].toArray().size() > 1 ? n.section(' ', 0, 0) : n); } return l.join(", "); }
    QJsonArray list() const
    {
        QList<QJsonObject> l;
        for (auto i = m_threads.begin(); i != m_threads.end(); ++i) { const auto &t = i.value(); const auto m = t["msgs"].toArray(); if (m.isEmpty()) continue; const auto e = m.last().toObject(); l << QJsonObject{{"id", i.key()}, {"name", title(t)}, {"n", t["addr"].toArray()[0]}, {"group", t["addr"].toArray().size() > 1}, {"text", e["b"].toString().left(160)}, {"me", e["me"]}, {"t", e["t"]}, {"unread", t["unread"].toInt()}}; }
        std::sort(l.begin(), l.end(), [](const QJsonObject &a, const QJsonObject &b) { return a["t"].toDouble() > b["t"].toDouble(); });
        QJsonArray a; for (const auto &o : l.mid(0, 300)) a.append(o); return a;
    }
    QJsonObject thread(const QString &id) const { const auto t = m_threads.value(id); return {{"e", "thread"}, {"id", id}, {"name", title(t)}, {"addr", t["addr"]}, {"msgs", t["msgs"]}}; }
    qint64 tid(const QString &id) const { return qint64(m_threads.value(id)["tid"].toDouble(-1)); }
    QStringList addr(const QString &id) const { QStringList l; for (const auto &a : m_threads.value(id)["addr"].toArray()) l << a.toString(); return l; }
    void seen(const QString &id) { if (!m_threads.contains(id) || !m_threads[id]["unread"].toInt()) return; m_threads[id]["unread"] = 0; m_save.start(); m_tell.start(); }
    // Adds one message. Returns true when it's a new one from somebody else.
    bool put(const QStringList &addr, qint64 tid, qint64 t, bool me, const QString &body, bool read, const QString &mark = {})
    {
        if (addr.isEmpty() || (body.isEmpty())) return false;
        const QString id = idFor(addr, tid); auto &th = m_threads[id];
        if (th.isEmpty()) th["addr"] = QJsonArray::fromStringList(addr); if (tid >= 0) th["tid"] = double(tid);
        auto m = th["msgs"].toArray(); int at = m.size();
        for (int i = m.size() - 1; i >= 0 && i > m.size() - 400; i--) {
            auto o = m[i].toObject(); const qint64 ot = qint64(o["t"].toDouble());
            if (o["me"].toBool() == me && o["b"].toString() == body && (ot == t || (mark.isEmpty() && o.contains("s") && qAbs(ot - t) < 600000))) { // already here, or the one we just sent coming back
                if (ot == t && !o.contains("s")) return false; o.remove("s"); o["t"] = double(t); m[i] = o; th["msgs"] = m; m_save.start(); m_tell.start(); emit touched(id); return false; }
            if (ot > t) at = i;
        }
        const qint64 newest = m.isEmpty() ? 0 : qint64(m.last().toObject()["t"].toDouble());
        QJsonObject o{{"t", double(t)}, {"me", me}, {"b", body.left(8000)}}; if (!mark.isEmpty()) o["s"] = mark; m.insert(at, o); while (m.size() > 400) m.removeFirst(); th["msgs"] = m;
        const bool fresh = !me && !read && t > newest && now() - t < 86400000; if (fresh) th["unread"] = th["unread"].toInt() + 1; if (me && t >= newest) th["unread"] = 0;
        m_save.start(); m_tell.start(); emit touched(id); return fresh;
    }
    void mark(const QString &id, const QString &body, const QString &s) { auto &th = m_threads[id]; auto m = th["msgs"].toArray(); for (int i = m.size() - 1; i >= 0; i--) { auto o = m[i].toObject(); if (o.contains("s") && o["b"].toString() == body) { if (s.isEmpty()) o.remove("s"); else o["s"] = s; m[i] = o; th["msgs"] = m; m_save.start(); emit touched(id); return; } } }
    bool waiting(const QString &id, const QString &body) const { const auto m = m_threads.value(id)["msgs"].toArray(); for (int i = m.size() - 1; i >= 0 && i > m.size() - 30; i--) if (m[i].toObject()["b"].toString() == body && m[i].toObject()["s"].toString() == "sending") return true; return false; }
    void drop(const QString &id) { m_threads.remove(id); m_save.start(); m_tell.start(); }
    void forgetPhone() { m_phone = {}; m_threads.clear(); m_recent = {}; store("recent.json", QJsonDocument(m_recent)); keepPeople(); flush(); emit calls(); }
signals:
    void threads(); void people(); void calls(); void touched(const QString &id);
private:
    QMap<QString, QJsonObject> m_threads; QJsonArray m_own, m_phone, m_recent; QHash<QString, QString> m_names; QTimer m_save, m_tell;
};

// ------------------------------------------------------------------ Android over Wi-Fi: speaks the open protocol of the free KDE Connect app
class Wifi : public QObject {
    Q_OBJECT
public:
    struct Peer { QSslSocket *s = nullptr; QString id, name, type, ip; bool secure = false; int ask = 0; qint64 stamp = 0; QByteArray buf; QSet<QString> can; }; // ask: 1 we asked, 2 they asked
    QString partner, partnerName, partnerIp; QByteArray partnerCert; bool scanning = false; int battery = -1; bool charging = false; QString trouble;
    Wifi(Book *b, QObject *p) : QObject(p), book(b)
    {
        const auto d = load("wifi.json").object(); m_id = d["me"].toString(); partner = d["id"].toString(); partnerName = d["name"].toString(); partnerIp = d["ip"].toString(); m_typed = d["typed"].toString(); partnerCert = QByteArray::fromBase64(d["cert"].toString().toLatin1());
        if (m_id.size() != 32) { m_id.clear(); for (int i = 0; i < 4; i++) m_id += QString("%1").arg(QRandomGenerator::system()->generate(), 8, 16, QChar('0')); save(); }
        m_beat.setInterval(4000); connect(&m_beat, &QTimer::timeout, this, &Wifi::beat);
        connect(&m_udp, &QUdpSocket::readyRead, this, &Wifi::heard);
        connect(&m_tcp, &QTcpServer::newConnection, this, [] {});
    }
    ~Wifi() override { for (auto *p : std::as_const(m_all)) delete p; }
    bool linked() const { return !partner.isEmpty(); }
    Peer *live() const { auto *p = m_peers.value(partner); return p && p->secure && !partner.isEmpty() ? p : nullptr; }
    void wake() // open the doors: only while there is a phone to talk to, or one is being looked for
    {
        const bool want = scanning || linked();
        if (want && !m_open) {
            if (!identity()) { trouble = "Couldn't prepare a safe connection."; return; }
            m_open = true; m_udp.bind(QHostAddress::AnyIPv4, 1716, QUdpSocket::ShareAddress | QUdpSocket::ReuseAddressHint);
            for (quint16 p = 1716; p <= 1764 && !m_tcp.isListening(); p++) m_tcp.listen(QHostAddress::AnyIPv4, p);
            m_tcp.take = [this](qintptr fd) { incoming(fd); }; m_tick = 0; beat(); m_beat.start();
        } else if (!want && m_open) { m_open = false; m_beat.stop(); m_udp.close(); m_tcp.close(); const auto l = m_all; for (auto *p : l) drop(p); }
    }
    void scan(bool on) { scanning = on; trouble.clear(); if (!on) { const auto l = m_all; for (auto *p : l) if (p->id != partner) drop(p); } wake(); if (on && m_open) { m_tick = 0; beat(); } }
    void tryAddress(const QString &ip) { const QHostAddress a(ip.trimmed()); if (a.protocol() != QAbstractSocket::IPv4Protocol) { trouble = "That isn't an address. It looks like 192.168.1.23."; emit changed(); return; } m_typed = a.toString(); trouble.clear(); save(); reach(m_typed, 1716, {}, true); emit changed(); }
    QJsonArray visible() const { QJsonArray a; for (auto *p : m_peers) if (p->secure && p->id != partner) a.append(QJsonObject{{"id", p->id}, {"name", p->name}, {"kind", "wifi"}, {"type", p->type}, {"ask", p->ask}, {"key", p->ask ? code(p) : QString()}}); return a; }
    void pair(const QString &id) { auto *p = m_peers.value(id); if (!p || !p->secure) return; trouble.clear(); if (p->ask == 2) { p->ask = 0; packet(p, "kdeconnect.pair", {{"pair", true}}); joined(p); return; } p->ask = 1; p->stamp = now() / 1000; packet(p, "kdeconnect.pair", {{"pair", true}, {"timestamp", double(p->stamp)}}); QTimer::singleShot(30000, this, [this, id, t = p->stamp] { auto *q = m_peers.value(id); if (q && q->ask == 1 && q->stamp == t) { q->ask = 0; trouble = "Nobody accepted on the phone. Try again, and tap Accept there."; emit changed(); } }); emit changed(); }
    void refuse(const QString &id) { if (auto *p = m_peers.value(id)) { p->ask = 0; packet(p, "kdeconnect.pair", {{"pair", false}}); emit changed(); } }
    void forget() { if (auto *p = live()) { packet(p, "kdeconnect.pair", {{"pair", false}}); p->s->flush(); } partner.clear(); partnerName.clear(); partnerCert.clear(); partnerIp.clear(); battery = -1; save(); wake(); emit changed(); }
    bool send(const QString &type, const QJsonObject &body) { auto *p = live(); if (!p) return false; packet(p, type, body); return true; }
    bool can(const QString &t) const { auto *p = live(); return p && (p->can.isEmpty() || p->can.contains(t)); }
    void refresh() { if (!live()) return; send("kdeconnect.sms.request_conversations", {}); send("kdeconnect.contacts.request_all_uids_timestamps", {}); }
signals:
    void changed(); void text(const QString &id, const QString &body); void call(const QJsonObject &body); void unlinked();
private:
    struct Server : QTcpServer { std::function<void(qintptr)> take; void incomingConnection(qintptr fd) override { if (take) take(fd); else ::close(int(fd)); } };
    void save() { store("wifi.json", QJsonDocument(QJsonObject{{"me", m_id}, {"id", partner}, {"name", partnerName}, {"ip", partnerIp}, {"typed", m_typed}, {"cert", QString::fromLatin1(partnerCert.toBase64())}})); }
    bool identity() // this computer's own certificate, made once
    {
        if (!m_cert.isNull()) return true;
        const QString c = dir() + "/cert.pem", k = dir() + "/key.pem";
        if (!QFile::exists(c) || !QFile::exists(k)) {
            QStringList a{"req", "-x509", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1", "-nodes", "-keyout", k, "-out", c, "-subj", "/O=KDE/OU=KDE Connect/CN=" + m_id};
            QProcess p; p.start("openssl", a + QStringList{"-not_before", "20250101000000Z", "-not_after", "20450101000000Z"}); p.waitForFinished(20000);
            if (p.exitCode() != 0 || !QFile::exists(c)) { p.start("openssl", a + QStringList{"-days", "7300"}); p.waitForFinished(20000); }
        }
        QFile cf(c), kf(k); if (!cf.open(QFile::ReadOnly) || !kf.open(QFile::ReadOnly)) return false; kf.setPermissions(QFile::ReadOwner | QFile::WriteOwner);
        m_cert = QSslCertificate(&cf); m_key = QSslKey(&kf, QSsl::Ec); return !m_cert.isNull() && !m_key.isNull();
    }
    QJsonObject me() const
    {
        QString n = QHostInfo::localHostName(); n.remove(QRegularExpression("[\"',;:.!?()\\[\\]<>]")); if (n.isEmpty() || n == "localhost") n = "Nexos";
        return {{"deviceId", m_id}, {"deviceName", n.left(32)}, {"deviceType", QFile::exists("/sys/class/power_supply/BAT0") ? "laptop" : "desktop"}, {"protocolVersion", 8}, {"tcpPort", int(m_tcp.serverPort())},
            {"incomingCapabilities", QJsonArray{"kdeconnect.sms.messages", "kdeconnect.telephony", "kdeconnect.contacts.response_uids_timestamps", "kdeconnect.contacts.response_vcards", "kdeconnect.battery", "kdeconnect.ping"}},
            {"outgoingCapabilities", QJsonArray{"kdeconnect.sms.request", "kdeconnect.sms.request_conversations", "kdeconnect.sms.request_conversation", "kdeconnect.telephony.request_mute", "kdeconnect.contacts.request_all_uids_timestamps", "kdeconnect.contacts.request_vcards_by_uid", "kdeconnect.share.request", "kdeconnect.ping"}}};
    }
    static QByteArray wrap(const QString &type, const QJsonObject &body) { return line({{"id", double(now())}, {"type", type}, {"body", body}}); }
    static void packet(Peer *p, const QString &type, const QJsonObject &body) { p->s->write(wrap(type, body)); }
    void beat()
    {
        // Every 4 seconds while looking, about every 45 seconds when a known phone is away
        // Phones answer every call with a new connection, so be quiet once somebody is here, and never disturb a pairing
        const int n = m_tick++; bool any = false; for (auto *p : std::as_const(m_peers)) { if (p->ask) return; any = any || p->secure; }
        if (scanning ? any && n % 6 : live() || n % 11) return;
        const QByteArray b = wrap("kdeconnect.identity", me()); QSet<QString> to{"255.255.255.255"};
        for (const auto &i : QNetworkInterface::allInterfaces()) if (i.flags().testFlag(QNetworkInterface::IsRunning) && !i.flags().testFlag(QNetworkInterface::IsLoopBack)) for (const auto &e : i.addressEntries()) if (!e.broadcast().isNull()) to << e.broadcast().toString();
        if (!partnerIp.isEmpty()) to << partnerIp;
        for (const auto &a : std::as_const(to)) m_udp.writeDatagram(b, QHostAddress(a), 1716);
        // Behind a virtual machine's own network nothing can reach us, so knock on the phone's door instead
        for (const QString &a : {m_typed, partnerIp}) if (!a.isEmpty() && (scanning ? n % 3 == 0 : true)) { reach(a, 1716, partner, false); if (a == partnerIp) break; }
    }
    void heard()
    {
        while (m_udp.hasPendingDatagrams()) {
            const auto g = m_udp.receiveDatagram(16384); const auto o = QJsonDocument::fromJson(g.data()).object(), b = o["body"].toObject(); const QString id = b["deviceId"].toString();
            if (o["type"].toString() != "kdeconnect.identity" || !good(b) || id == m_id || (!scanning && id != partner)) continue;
            const int port = b["tcpPort"].toInt(1716); auto *p = m_peers.value(id); if (port < 1716 || port > 1764 || (p && p->s->state() == QAbstractSocket::ConnectedState) || m_busy.contains(id)) continue;
            m_busy << id; QTimer::singleShot(3000, this, [this, id] { m_busy.remove(id); });
            reach(QHostAddress(g.senderAddress().toIPv4Address()).toString(), quint16(port), id, false);
        }
    }
    static bool good(const QJsonObject &b) { static const QRegularExpression r("^[a-zA-Z0-9_-]{32,38}$"); return r.match(b["deviceId"].toString()).hasMatch() && !b["deviceName"].toString().isEmpty() && b["protocolVersion"].toInt() >= 7; }
    void secure(QSslSocket *s)
    {
        s->setSocketOption(QAbstractSocket::KeepAliveOption, 1); s->setSocketOption(QAbstractSocket::LowDelayOption, 1);
        QSslConfiguration c = QSslConfiguration::defaultConfiguration(); c.setLocalCertificate(m_cert); c.setPrivateKey(m_key); c.setPeerVerifyMode(QSslSocket::QueryPeer); c.setProtocol(QSsl::TlsV1_2OrLater); s->setSslConfiguration(c);
        connect(s, &QSslSocket::sslErrors, s, [s](const QList<QSslError> &) { s->ignoreSslErrors(); }); // everybody signs their own: who it is gets checked in greet()
    }
    // We connect to the phone: say who we are, then it leads the encryption
    void reach(const QString &ip, quint16 port, const QString &id, bool loud)
    {
        for (auto *p : std::as_const(m_all)) if (p->ip == ip && (p->secure || now() - p->stamp < 9000)) return;
        auto *p = add(new QSslSocket(this), ip); p->id = id; auto *s = p->s;
        connect(s, &QSslSocket::connected, this, [this, p, s] { auto b = me(); if (!p->id.isEmpty()) { b["targetDeviceId"] = p->id; b["targetProtocolVersion"] = 8; } s->write(wrap("kdeconnect.identity", b)); s->flush(); s->startServerEncryption(); });
        connect(s, &QSslSocket::errorOccurred, this, [this, loud, p, s](QAbstractSocket::SocketError) { if (loud && !p->secure) { trouble = "No phone answered at that address. Check that KDE Connect is open on it and that it's on the same Wi-Fi."; emit changed(); } Q_UNUSED(s) });
        s->connectToHost(ip, port); QTimer::singleShot(8000, s, [this, p, loud] { if (!m_all.contains(p) || p->secure) return; if (loud) trouble = "No phone answered at that address. Check that KDE Connect is open on it and that it's on the same Wi-Fi."; drop(p); emit changed(); });
    }
    // The phone connects to us: it says who it is, then we lead the encryption
    void incoming(qintptr fd)
    {
        auto *s = new QSslSocket(this); if (!s->setSocketDescriptor(fd) || m_all.size() > 12) { delete s; return; }
        auto *p = add(s, QHostAddress(s->peerAddress().toIPv4Address()).toString());
        connect(s, &QSslSocket::readyRead, this, [this, p, s] {
            if (s->isEncrypted() || s->mode() != QSslSocket::UnencryptedMode) return;
            if (!s->canReadLine()) { if (s->bytesAvailable() > 8192) drop(p); return; }
            const auto o = QJsonDocument::fromJson(s->readLine(16384)).object(), b = o["body"].toObject(); const QString id = b["deviceId"].toString(), to = b["targetDeviceId"].toString();
            if (o["type"].toString() != "kdeconnect.identity" || !good(b) || (!to.isEmpty() && to != m_id) || (!scanning && id != partner)) { drop(p); return; }
            p->id = id; s->startClientEncryption(); });
        QTimer::singleShot(8000, s, [this, p] { if (m_all.contains(p) && !p->secure) drop(p); });
        if (s->bytesAvailable()) emit s->readyRead();
    }
    Peer *add(QSslSocket *s, const QString &ip)
    {
        auto *p = new Peer; p->s = s; p->ip = ip; p->stamp = now(); m_all << p; secure(s);
        connect(s, &QSslSocket::encrypted, this, [this, p] { QTimer::singleShot(150, p->s, [this, p] { if (m_all.contains(p)) p->s->write(wrap("kdeconnect.identity", me())); }); }); // a moment later: some versions miss it when it comes at once
        connect(s, &QSslSocket::readyRead, this, [this, p] { if (p->s->isEncrypted()) read(p); });
        connect(s, &QSslSocket::disconnected, this, [this, p] { drop(p); });
        connect(s, &QSslSocket::errorOccurred, this, [this, p] { QTimer::singleShot(0, this, [this, p] { if (m_all.contains(p) && p->s->state() == QAbstractSocket::UnconnectedState) drop(p); }); });
        return p;
    }
    void drop(Peer *p) { if (!m_all.removeOne(p)) return; const bool was = p->secure && m_peers.value(p->id) == p; if (m_peers.value(p->id) == p) m_peers.remove(p->id); p->s->disconnect(this); p->s->abort(); p->s->deleteLater(); delete p; if (was) { m_tick = 0; emit changed(); } }
    void read(Peer *p)
    {
        p->buf += p->s->readAll(); if (p->buf.size() > (p->id == partner && p->secure ? 32 << 20 : 65536)) { drop(p); return; }
        for (int i; (i = p->buf.indexOf('\n')) >= 0;) {
            const auto o = QJsonDocument::fromJson(p->buf.left(i)).object(); p->buf.remove(0, i + 1);
            if (!p->secure) { if (!greet(p, o)) { drop(p); return; } } else got(p, o["type"].toString(), o["body"].toObject());
            if (!m_all.contains(p)) return;
        }
    }
    bool greet(Peer *p, const QJsonObject &o) // the first encrypted words: now it counts who this is
    {
        const auto b = o["body"].toObject(); const QString id = b["deviceId"].toString(); const QSslCertificate c = p->s->peerCertificate();
        if (o["type"].toString() != "kdeconnect.identity" || !good(b) || c.isNull() || (!p->id.isEmpty() && id != p->id)) return false;
        if (id == partner && c.toDer() != partnerCert) { trouble = "Something pretended to be your phone, so it was refused. If you reset the phone, unlink it here and link it again."; emit changed(); return false; }
        if (id != partner && !scanning) return false;
        int ask = 0; qint64 stamp = 0; if (auto *old = m_peers.value(id); old && old != p) { if (old->s->peerCertificate() == c) { ask = old->ask; stamp = old->stamp; } drop(old); } // the same phone on a fresh line: carry on where we were
        p->id = id; p->name = b["deviceName"].toString().left(40); p->type = b["deviceType"].toString(); for (const auto &x : b["incomingCapabilities"].toArray()) p->can << x.toString();
        p->secure = true; p->ask = ask; if (ask) p->stamp = stamp; m_peers[id] = p;
        if (id == partner) { trouble.clear(); if (partnerIp != p->ip || partnerName != p->name) { partnerIp = p->ip; partnerName = p->name; save(); } QTimer::singleShot(700, this, &Wifi::refresh); }
        emit changed(); return true;
    }
    QString code(Peer *p) const // the same eight letters show on the phone
    {
        QByteArray a = m_cert.publicKey().toDer(), b = p->s->peerCertificate().publicKey().toDer(); if (std::lexicographical_compare(a.begin(), a.end(), b.begin(), b.end(), [](char x, char y) { return uchar(x) < uchar(y); })) std::swap(a, b);
        return QString::fromLatin1(QCryptographicHash::hash(a + b + QByteArray::number(p->stamp), QCryptographicHash::Sha256).toHex().left(8)).toUpper();
    }
    void joined(Peer *p) { if (!partner.isEmpty() && partner != p->id) { if (auto *o = live()) packet(o, "kdeconnect.pair", {{"pair", false}}); } partner = p->id; partnerName = p->name; partnerIp = p->ip; partnerCert = p->s->peerCertificate().toDer(); scanning = false; trouble.clear(); save(); QTimer::singleShot(900, this, &Wifi::refresh); emit changed(); }
    void got(Peer *p, const QString &t, const QJsonObject &b)
    {
        if (t == "kdeconnect.pair") {
            if (!b["pair"].toBool()) { const bool mine = p->id == partner; if (p->ask == 1) trouble = "The phone said no."; p->ask = 0; if (mine) { partner.clear(); partnerCert.clear(); save(); trouble = "The phone ended the link."; emit unlinked(); } emit changed(); return; }
            if (p->ask == 1) { p->ask = 0; joined(p); return; }
            if (p->id == partner) { packet(p, "kdeconnect.pair", {{"pair", true}}); return; }
            const qint64 s = num(b["timestamp"], -1); if (qAbs(s - now() / 1000) > 1800) { trouble = "The clocks of the phone and this computer are too far apart."; packet(p, "kdeconnect.pair", {{"pair", false}}); emit changed(); return; }
            p->ask = 2; p->stamp = s; emit changed(); return;
        }
        if (p->id != partner) return; // strangers get nowhere
        if (t == "kdeconnect.sms.messages") {
            for (const auto &x : b["messages"].toArray()) {
                const auto m = x.toObject(); QStringList a; for (const auto &y : m["addresses"].toArray()) if (const QString n = y.toObject()["address"].toString(); !n.isEmpty()) a << n;
                const int k = int(num(m["type"], 1)); QString body = m["body"].toString(); if (body.isEmpty() && !m["attachments"].toArray().isEmpty()) body = "Picture";
                if (book->put(a, num(m["thread_id"], -1), num(m["date"], 0), k != 1, body, num(m["read"], 1) == 1)) emit text(Book::idFor(a, num(m["thread_id"], -1)), body);
            }
        } else if (t == "kdeconnect.contacts.response_uids_timestamps") { QJsonArray u = b["uids"].toArray(); m_cards.clear(); m_left = 0; for (int i = 0; i < u.size(); i += 100) { QJsonArray c; for (int j = i; j < qMin(int(u.size()), i + 100); j++) c.append(u[j]); m_left++; packet(p, "kdeconnect.contacts.request_vcards_by_uid", {{"uids", c}}); } }
        else if (t == "kdeconnect.contacts.response_vcards") { for (const auto &u : b["uids"].toArray()) m_cards += b[u.toString()].toString() + "\n"; if (--m_left <= 0) { book->setPhone(vcards(m_cards)); m_cards.clear(); } }
        else if (t == "kdeconnect.telephony") emit call(b);
        else if (t == "kdeconnect.battery") { battery = int(num(b["currentCharge"], -1)); charging = b["isCharging"].toBool(); emit changed(); }
    }
    Book *book; QString m_id, m_typed, m_cards; int m_left = 0, m_tick = 0; bool m_open = false; QUdpSocket m_udp; Server m_tcp; QTimer m_beat; QList<Peer *> m_all; QHash<QString, Peer *> m_peers; QSet<QString> m_busy; QSslCertificate m_cert; QSslKey m_key;
};

// ------------------------------------------------------------------ any phone over Bluetooth: calls with this computer's microphone and speakers, texts, contacts
class Blue : public QObject {
    Q_OBJECT
public:
    QString partner, partnerName, trouble; bool connected = false, canCall = false, canText = false; QJsonArray phones;
    Blue(Book *b, QObject *p) : QObject(p), book(b), ses(QDBusConnection::sessionBus()), sys(QDBusConnection::systemBus())
    {
        const auto d = load("bluetooth.json").object(); partner = d["addr"].toString(); partnerName = d["name"].toString();
        qDBusRegisterMetaType<QMap<QString, QVariantMap>>(); qDBusRegisterMetaType<Managed>(); qDBusRegisterMetaType<Messages>();
        m_poll.setInterval(20000); connect(&m_poll, &QTimer::timeout, this, &Blue::fetch); m_retry.setInterval(60000); connect(&m_retry, &QTimer::timeout, this, [this] { look(); });
        m_later.setSingleShot(true); m_later.setInterval(400); connect(&m_later, &QTimer::timeout, this, &Blue::look);
    }
    bool linked() const { return !partner.isEmpty(); }
    void wake()
    {
        if (m_open || !(scanning || linked())) return; m_open = true;
        sys.connect("org.bluez", {}, "org.freedesktop.DBus.ObjectManager", "InterfacesAdded", this, SLOT(nudge())); sys.connect("org.bluez", {}, "org.freedesktop.DBus.ObjectManager", "InterfacesRemoved", this, SLOT(nudge())); sys.connect("org.bluez", {}, "org.freedesktop.DBus.Properties", "PropertiesChanged", this, SLOT(nudge()));
        ses.connect("org.pipewire.Telephony", {}, "org.freedesktop.DBus.ObjectManager", "InterfacesAdded", this, SLOT(born(QDBusObjectPath,QMap<QString,QVariantMap>))); ses.connect("org.pipewire.Telephony", {}, "org.freedesktop.DBus.ObjectManager", "InterfacesRemoved", this, SLOT(gone(QDBusObjectPath,QStringList)));
        ses.connect("org.pipewire.Telephony", {}, "org.freedesktop.DBus.Properties", "PropertiesChanged", this, SLOT(props(QString,QVariantMap,QStringList,QDBusMessage)));
        ses.connect("org.bluez.obex", {}, "org.freedesktop.DBus.ObjectManager", "InterfacesAdded", this, SLOT(obexNews(QDBusObjectPath,QMap<QString,QVariantMap>)));
        auto *w = new QDBusServiceWatcher("org.pipewire.Telephony", ses, QDBusServiceWatcher::WatchForOwnerChange, this); connect(w, &QDBusServiceWatcher::serviceOwnerChanged, this, [this](const QString &, const QString &, const QString &o) { m_gates.clear(); m_calls.clear(); if (!o.isEmpty()) gates(); update(); emit callsChanged(); });
        look(); gates(); m_retry.start();
    }
    bool scanning = false;
    void scan(bool on) { scanning = on; wake(); if (m_open) look(); }
    void link(const QString &addr) { for (const auto &p : std::as_const(phones)) if (p.toObject()["id"].toString() == addr) { partner = addr; partnerName = p.toObject()["name"].toString(); save(); m_map.clear(); m_pb = false; trouble.clear(); wake(); look(); emit changed(); } }
    void forget() { if (!m_map.isEmpty()) call(ses, "org.bluez.obex", "/org/bluez/obex", "org.bluez.obex.Client1", "RemoveSession", {QVariant::fromValue(QDBusObjectPath(m_map))}); m_map.clear(); partner.clear(); partnerName.clear(); connected = canText = false; m_poll.stop(); save(); update(); }
    // calls
    void dial(const QString &n, std::function<void(QString)> bad) { if (m_gates.isEmpty()) { bad("The phone isn't connected."); return; } call(ses, "org.pipewire.Telephony", m_gates.first(), "org.pipewire.Telephony.AudioGateway1", "Dial", {n}, [bad](const QDBusMessage &r) { if (r.type() == QDBusMessage::ErrorMessage) bad("The phone couldn't make the call."); }); }
    void answer() { for (auto i = m_calls.begin(); i != m_calls.end(); ++i) if (i.value()["State"] == "incoming" || i.value()["State"] == "waiting") { call(ses, "org.pipewire.Telephony", i.key(), "org.pipewire.Telephony.Call1", "Answer", {}); return; } }
    void hangup() { for (auto i = m_calls.begin(); i != m_calls.end(); ++i) call(ses, "org.pipewire.Telephony", i.key(), "org.pipewire.Telephony.Call1", "Hangup", {}); }
    void tone(const QString &k) { if (!m_gates.isEmpty()) call(ses, "org.pipewire.Telephony", m_gates.first(), "org.pipewire.Telephony.AudioGateway1", "SendTones", {k}); }
    QVariantMap current() const { QVariantMap best; int top = 0; for (const auto &c : m_calls) { const QString s = c["State"].toString(); const int r = s == "incoming" ? 5 : s == "active" ? 4 : s == "waiting" ? 3 : s == "dialing" || s == "alerting" ? 2 : s == "held" ? 1 : 0; if (r > top) { top = r; best = c; } } return best; }
    // texts
    void text(const QString &to, const QString &body, std::function<void(bool)> done)
    {
        if (m_map.isEmpty()) { done(false); return; }
        QByteArray b = body.toUtf8(); b.replace("\r\n", "\n").replace("\n", "\r\n"); const QByteArray m = "BEGIN:MSG\r\n" + b + "\r\nEND:MSG\r\n";
        auto *f = new QTemporaryFile(QDir::tempPath() + "/nexos-text-XXXXXX", this); f->open();
        f->write("BEGIN:BMSG\r\nVERSION:1.0\r\nSTATUS:READ\r\nTYPE:SMS_GSM\r\nFOLDER:telecom/msg/outbox\r\nBEGIN:BENV\r\nBEGIN:VCARD\r\nVERSION:2.1\r\nN:;;;;\r\nTEL:" + dialable(to).toUtf8() + "\r\nEND:VCARD\r\nBEGIN:BBODY\r\nCHARSET:UTF-8\r\nLENGTH:" + QByteArray::number(m.size()) + "\r\n" + m + "END:BBODY\r\nEND:BENV\r\nEND:BMSG\r\n"); f->flush();
        call(ses, "org.bluez.obex", m_map, "org.bluez.obex.MessageAccess1", "PushMessage", {f->fileName(), QString("telecom/msg/outbox"), QVariantMap{{"Charset", "utf8"}}}, [this, f, done](const QDBusMessage &r) {
            if (r.type() == QDBusMessage::ErrorMessage || r.arguments().isEmpty()) { f->deleteLater(); done(false); return; }
            watch(r.arguments()[0].value<QDBusObjectPath>().path(), 60, [f, done](bool ok) { f->deleteLater(); done(ok); }); });
    }
signals:
    void changed(); void callsChanged(); void text_(const QString &id, const QString &body);
public slots:
    void nudge() { if (!m_later.isActive()) m_later.start(); }
    void born(const QDBusObjectPath &p, const QMap<QString, QVariantMap> &i) { if (i.contains("org.pipewire.Telephony.Call1")) { m_calls[p.path()] = i["org.pipewire.Telephony.Call1"]; emit callsChanged(); } else if (i.contains("org.pipewire.Telephony.AudioGateway1")) { m_gates << p.path(); update(); } }
    void gone(const QDBusObjectPath &p, const QStringList &) { m_gates.removeAll(p.path()); if (m_calls.remove(p.path())) emit callsChanged(); update(); }
    void props(const QString &i, const QVariantMap &c, const QStringList &, const QDBusMessage &m) { if (i != "org.pipewire.Telephony.Call1" || !m_calls.contains(m.path())) return; for (auto k = c.begin(); k != c.end(); ++k) m_calls[m.path()][k.key()] = k.value(); if (m_calls[m.path()]["State"] == "disconnected") m_calls.remove(m.path()); emit callsChanged(); }
    void obexNews(const QDBusObjectPath &p, const QMap<QString, QVariantMap> &i) { if (i.contains("org.bluez.obex.Message1") && p.path().startsWith(m_map) && !m_map.isEmpty() && !m_asking) QTimer::singleShot(600, this, &Blue::fetch); }
private:
    static void call(QDBusConnection bus, const QString &svc, const QString &path, const QString &iface, const QString &m, const QVariantList &a, std::function<void(const QDBusMessage &)> done = {}, int ms = 45000)
    { auto q = QDBusMessage::createMethodCall(svc, path, iface, m); q.setArguments(a); auto *w = new QDBusPendingCallWatcher(bus.asyncCall(q, ms)); QObject::connect(w, &QDBusPendingCallWatcher::finished, w, [w, done] { if (done) done(w->reply()); w->deleteLater(); }); }
    void save() { store("bluetooth.json", QJsonDocument(QJsonObject{{"addr", partner}, {"name", partnerName}})); }
    void update() { const bool c = linked() && !m_gates.isEmpty(), t = linked() && !m_map.isEmpty(); if (c != canCall || t != canText) { canCall = c; canText = t; } emit changed(); }
    void gates() { call(ses, "org.pipewire.Telephony", "/org/pipewire/Telephony", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects", {}, [this](const QDBusMessage &r) { if (r.type() != QDBusMessage::ReplyMessage) return; const auto o = qdbus_cast<Managed>(r.arguments().value(0)); for (auto i = o.begin(); i != o.end(); ++i) if (i.value().contains("org.pipewire.Telephony.AudioGateway1") && !m_gates.contains(i.key().path())) { m_gates << i.key().path(); call(ses, "org.pipewire.Telephony", i.key().path(), "org.freedesktop.DBus.ObjectManager", "GetManagedObjects", {}, [this](const QDBusMessage &q) { const auto c = qdbus_cast<Managed>(q.arguments().value(0)); for (auto k = c.begin(); k != c.end(); ++k) born(k.key(), k.value()); }); } update(); }); }
    void look() // which phones are paired with this computer, and is ours here
    {
        if (!m_open) return;
        call(sys, "org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects", {}, [this](const QDBusMessage &r) {
            QJsonArray l; bool here = false; QString path;
            if (r.type() == QDBusMessage::ReplyMessage) { const auto o = qdbus_cast<Managed>(r.arguments().value(0)); for (auto i = o.begin(); i != o.end(); ++i) { const auto d = i.value().value("org.bluez.Device1"); if (d.isEmpty() || !d["Paired"].toBool()) continue; const QStringList u = d["UUIDs"].toStringList(); bool ph = d["Icon"].toString() == "phone"; for (const auto &x : u) ph = ph || x.startsWith("0000111f") || x.startsWith("00001132"); if (!ph) continue; const QString a = d["Address"].toString(); l.append(QJsonObject{{"id", a}, {"name", d["Alias"].toString()}, {"kind", "bt"}, {"here", d["Connected"].toBool()}}); if (a == partner) { here = d["Connected"].toBool(); path = i.key().path(); } } }
            const bool diff = l != phones || here != connected; phones = l; connected = here;
            if (!here) { m_map.clear(); m_poll.stop(); m_pb = false; if (!path.isEmpty() && now() - m_tried > 55000) { m_tried = now(); call(sys, "org.bluez", path, "org.bluez.Device1", "Connect", {}); } }
            else if (m_map.isEmpty() && !m_joining && now() - m_mapAt > 55000) session();
            if (here && m_gates.isEmpty()) gates(); if (diff) update(); }, 8000);
    }
    void session()
    {
        m_joining = true; m_mapAt = now();
        call(ses, "org.bluez.obex", "/org/bluez/obex", "org.bluez.obex.Client1", "CreateSession", {partner, QVariantMap{{"Target", "map"}}}, [this](const QDBusMessage &r) {
            m_joining = false; if (r.type() == QDBusMessage::ReplyMessage && !r.arguments().isEmpty()) { m_map = r.arguments()[0].value<QDBusObjectPath>().path(); trouble.clear(); call(ses, "org.bluez.obex", m_map, "org.bluez.obex.MessageAccess1", "SetFolder", {QString("telecom/msg")}, [this](const QDBusMessage &) { fetch(); m_poll.start(); }); } else trouble = "The phone doesn't share its messages yet. On an iPhone, open Settings › Bluetooth › this computer and turn on “Show Notifications”. On Android, allow message access.";
            update(); if (!m_pb) people(); }, 90000);
    }
    void fetch()
    {
        if (m_map.isEmpty() || m_asking) return; m_asking = true; m_wait = 2;
        for (const QString f : {"inbox", "sent"}) call(ses, "org.bluez.obex", m_map, "org.bluez.obex.MessageAccess1", "ListMessages", {f, QVariantMap{{"MaxCount", QVariant::fromValue(quint16(40))}, {"SubjectLength", QVariant::fromValue(uchar(250))}}}, [this, f](const QDBusMessage &r) {
            if (--m_wait == 0) m_asking = false; if (r.type() != QDBusMessage::ReplyMessage) { if (f == "inbox" && ++m_bad > 2) { m_bad = 0; m_map.clear(); m_poll.stop(); update(); } return; } m_bad = 0;
            const auto l = qdbus_cast<Messages>(r.arguments().value(0));
            for (const auto &m : l) { const bool me = f == "sent"; const QString who = m[me ? "RecipientAddress" : "SenderAddress"].toString(); QDateTime t = QDateTime::fromString(m["Timestamp"].toString().left(15), "yyyyMMdd'T'HHmmss"); const QString b = m["Subject"].toString(); if (who.isEmpty() || !t.isValid()) continue; if (book->put({who}, -1, t.toMSecsSinceEpoch(), me, b, m["Read"].toBool())) emit text_(Book::idFor({who}, -1), b); } });
    }
    void people()
    {
        m_pb = true;
        call(ses, "org.bluez.obex", "/org/bluez/obex", "org.bluez.obex.Client1", "CreateSession", {partner, QVariantMap{{"Target", "pbap"}}}, [this](const QDBusMessage &r) {
            if (r.type() != QDBusMessage::ReplyMessage || r.arguments().isEmpty()) return; const QString s = r.arguments()[0].value<QDBusObjectPath>().path(); const auto end = [this, s] { call(ses, "org.bluez.obex", "/org/bluez/obex", "org.bluez.obex.Client1", "RemoveSession", {QVariant::fromValue(QDBusObjectPath(s))}); };
            call(ses, "org.bluez.obex", s, "org.bluez.obex.PhonebookAccess1", "Select", {QString("int"), QString("pb")}, [this, s, end](const QDBusMessage &q) {
                if (q.type() != QDBusMessage::ReplyMessage) { end(); return; } const QString f = QDir::tempPath() + "/nexos-people-" + QString::number(QRandomGenerator::system()->generate(), 16);
                call(ses, "org.bluez.obex", s, "org.bluez.obex.PhonebookAccess1", "PullAll", {f, QVariantMap{{"Format", "vcard30"}, {"Fields", QStringList{"N", "FN", "TEL"}}}}, [this, f, end](const QDBusMessage &t) {
                    if (t.type() != QDBusMessage::ReplyMessage || t.arguments().isEmpty()) { end(); return; }
                    watch(t.arguments()[0].value<QDBusObjectPath>().path(), 90, [this, f, end](bool) { QFile i(f); if (i.open(QFile::ReadOnly)) { const auto c = vcards(QString::fromUtf8(i.readAll())); if (!c.isEmpty()) book->setPhone(c); } i.remove(); end(); }); }); }); }, 90000);
    }
    void watch(const QString &transfer, int secs, std::function<void(bool)> done)
    {
        call(ses, "org.bluez.obex", transfer, "org.freedesktop.DBus.Properties", "Get", {QString("org.bluez.obex.Transfer1"), QString("Status")}, [this, transfer, secs, done](const QDBusMessage &r) {
            const QString s = r.type() == QDBusMessage::ReplyMessage ? r.arguments().value(0).value<QDBusVariant>().variant().toString() : "complete"; // finished transfers disappear
            if (s == "complete" || s == "error" || secs <= 0) { done(s == "complete"); return; } QTimer::singleShot(500, this, [this, transfer, secs, done] { watch(transfer, secs - 1, done); }); });
    }
    Book *book; QDBusConnection ses, sys; bool m_open = false, m_joining = false, m_asking = false, m_pb = false; int m_wait = 0, m_bad = 0; qint64 m_tried = 0, m_mapAt = 0; QString m_map; QStringList m_gates; QMap<QString, QVariantMap> m_calls; QTimer m_poll, m_retry, m_later;
};

// ------------------------------------------------------------------ the two together, and the door for the desktop
class Link : public QObject {
    Q_OBJECT
public:
    explicit Link(QObject *p = nullptr) : QObject(p), book(this), wifi(&book, this), blue(&book, this)
    {
        m_tell.setSingleShot(true); m_tell.setInterval(40); connect(&m_tell, &QTimer::timeout, this, [this] { all(state()); });
        connect(&wifi, &Wifi::changed, this, &Link::soon); connect(&blue, &Blue::changed, this, &Link::soon); connect(&blue, &Blue::callsChanged, this, &Link::blueCall); connect(&wifi, &Wifi::call, this, &Link::wifiCall);
        const auto news = [this](const QString &id, const QString &b) { const auto t = book.thread(id); all({{"e", "text"}, {"id", id}, {"name", t["name"]}, {"n", t["addr"].toArray()[0]}, {"b", b}}); }; connect(&wifi, &Wifi::text, this, news); connect(&blue, &Blue::text_, this, news);
        connect(&book, &Book::threads, this, [this] { all({{"e", "threads"}, {"l", book.list()}}); }); connect(&book, &Book::people, this, [this] { all({{"e", "contacts"}, {"l", book.contacts()}}); }); connect(&book, &Book::calls, this, [this] { all({{"e", "recent"}, {"l", book.recent()}}); });
        connect(&book, &Book::touched, this, [this](const QString &id) { m_fresh << id; if (!m_show.isActive()) m_show.start(); });
        m_show.setSingleShot(true); m_show.setInterval(60); connect(&m_show, &QTimer::timeout, this, [this] { for (auto *s : std::as_const(m_clients)) if (const QString id = s->property("open").toString(); m_fresh.contains(id)) s->write(line(book.thread(id))); m_fresh.clear(); });
        connect(&m_srv, &QLocalServer::newConnection, this, [this] { while (auto *s = m_srv.nextPendingConnection()) { m_clients << s; connect(s, &QLocalSocket::disconnected, this, [this, s] { m_clients.removeOne(s); s->deleteLater(); if (m_scan.remove(s) && m_scan.isEmpty()) look(false); if (m_clients.isEmpty()) QTimer::singleShot(20000, this, [this] { if (m_clients.isEmpty()) qApp->quit(); }); }); connect(s, &QLocalSocket::readyRead, this, [this, s] { while (s->canReadLine()) command(s, QJsonDocument::fromJson(s->readLine()).object()); }); for (const auto &o : {state(), QJsonObject{{"e", "contacts"}, {"l", book.contacts()}}, QJsonObject{{"e", "threads"}, {"l", book.list()}}, QJsonObject{{"e", "recent"}, {"l", book.recent()}}}) s->write(line(o)); } });
        QLocalServer::removeServer(sock()); m_srv.setSocketOptions(QLocalServer::UserAccessOption); m_srv.listen(sock());
        QTimer::singleShot(0, this, [this] { wifi.wake(); blue.wake(); });
    }
private slots:
    void soon() { if (!m_tell.isActive()) m_tell.start(); }
private:
    QJsonObject state()
    {
        const bool w = wifi.live(), lk = wifi.linked() || blue.linked(); QJsonArray seen = wifi.visible(); for (const auto &p : std::as_const(blue.phones)) if (p.toObject()["id"].toString() != blue.partner) seen.append(p);
        const QString calls = blue.canCall ? "bt" : w && wifi.can("kdeconnect.share.request") ? "dial" : "";
        return {{"e", "state"}, {"linked", lk}, {"here", w || blue.connected}, {"calls", calls}, {"texts", (w && wifi.can("kdeconnect.sms.request")) || blue.canText}, {"call", m_call}, {"scan", !m_scan.isEmpty()}, {"seen", seen}, {"battery", wifi.battery}, {"charging", wifi.charging},
            {"wifi", QJsonObject{{"name", wifi.partnerName}, {"on", wifi.linked()}, {"here", w}, {"ip", wifi.partnerIp}, {"trouble", wifi.trouble}, {"sms", w && wifi.can("kdeconnect.sms.request")}}}, {"bt", QJsonObject{{"name", blue.partnerName}, {"on", blue.linked()}, {"here", blue.connected}, {"calls", blue.canCall}, {"texts", blue.canText}, {"trouble", blue.trouble}}}};
    }
    void all(const QJsonObject &o) { const QByteArray b = line(o); for (auto *s : std::as_const(m_clients)) s->write(b); }
    void look(bool on) { wifi.scan(on); blue.scan(on); soon(); }
    void say(QLocalSocket *s, const QString &t) { s->write(line({{"e", "note"}, {"t", t}})); }
    void command(QLocalSocket *s, const QJsonObject &o)
    {
        const QString c = o["c"].toString(), id = o["id"].toString(), n = o["n"].toString();
        if (c == "scan") { if (o["on"].toBool()) m_scan << s; else m_scan.remove(s); look(!m_scan.isEmpty()); }
        else if (c == "pair") { if (id.contains(':')) blue.link(id); else wifi.pair(id); soon(); }
        else if (c == "refuse") wifi.refuse(id);
        else if (c == "address") wifi.tryAddress(o["ip"].toString());
        else if (c == "unlink") { if (o["kind"] == "bt") blue.forget(); else wifi.forget(); if (!wifi.linked() && !blue.linked()) book.forgetPhone(); soon(); }
        else if (c == "refresh") wifi.refresh();
        else if (c == "open") { s->setProperty("open", id); s->write(line(book.thread(id))); book.seen(id); if (const qint64 t = book.tid(id); t >= 0) wifi.send("kdeconnect.sms.request_conversation", {{"threadID", double(t)}, {"numberToRequest", 80}}); }
        else if (c == "shut") s->setProperty("open", {});
        else if (c == "seen") book.seen(id);
        else if (c == "delete") book.drop(id);
        else if (c == "contact") book.addOwn(o["name"].toString(), n);
        else if (c == "uncontact") book.dropOwn(o["name"].toString());
        else if (c == "text") text(s, id.startsWith('g') ? book.addr(id) : QStringList{n}, id.startsWith('g') ? book.tid(id) : -1, o["b"].toString());
        else if (c == "dial") dial(s, dialable(n), o["name"].toString());
        else if (c == "answer") blue.answer();
        else if (c == "hangup") { if (blue.current().isEmpty()) { if (m_call["state"] == "ringing") wifi.send("kdeconnect.telephony.request_mute", {}); m_call = {}; soon(); } else blue.hangup(); }
        else if (c == "tone") blue.tone(o["k"].toString().left(1));
        else if (c == "mute") wifi.send("kdeconnect.telephony.request_mute", {});
    }
    void text(QLocalSocket *s, const QStringList &to, qint64 tid, const QString &body)
    {
        const QString b = body.trimmed(); if (b.isEmpty() || to.isEmpty() || to[0].isEmpty()) return;
        const bool w = wifi.live() && wifi.can("kdeconnect.sms.request"); if (!w && !blue.canText) { say(s, "Your phone isn't connected, so the message wasn't sent."); return; }
        const QString id = Book::idFor(to, tid); book.put(to, tid, now(), true, b, true, "sending");
        if (w) { QJsonArray a; for (const auto &x : to) a.append(QJsonObject{{"address", x.contains(QRegularExpression("[A-Za-z]")) ? x : dialable(x)}}); wifi.send("kdeconnect.sms.request", {{"version", 2}, {"sendSms", true}, {"addresses", a}, {"messageBody", b}, {"subID", -1}}); QTimer::singleShot(25000, this, [this, id, b] { if (book.waiting(id, b)) book.mark(id, b, "unsure"); }); }
        else blue.text(to[0], b, [this, id, b](bool ok) { book.mark(id, b, ok ? "" : "failed"); if (!ok) all({{"e", "note"}, {"t", "The phone couldn't send that message."}}); });
    }
    void dial(QLocalSocket *s, const QString &n, const QString &name)
    {
        if (n.isEmpty()) return; const QString who = book.name(n).isEmpty() ? name : book.name(n);
        if (blue.canCall) { book.called(n, who, "out"); blue.dial(n, [this](const QString &e) { all({{"e", "note"}, {"t", e}}); }); }
        else if (wifi.live()) { book.called(n, who, "out"); wifi.send("kdeconnect.share.request", {{"url", "tel:" + QString::fromLatin1(QUrl::toPercentEncoding(n, "+*"))}}); }
        else say(s, "Your phone isn't connected right now.");
    }
    void blueCall()
    {
        const auto c = blue.current(); const QString s = c["State"].toString(), was = m_call["state"].toString(); QString st = s == "incoming" || s == "waiting" ? "ringing" : s == "dialing" || s == "alerting" ? "dialing" : s;
        if (c.isEmpty()) { if (!m_call.isEmpty()) { if (was == "ringing") { book.called(m_call["n"].toString(), m_call["name"].toString(), "missed"); all({{"e", "missed"}, {"name", m_call["name"]}, {"n", m_call["n"]}}); } else if (m_call["since"].toDouble() > 0) book.amend("len", int((now() - qint64(m_call["since"].toDouble())) / 1000)); } m_call = {}; soon(); return; }
        const QString n = c["LineIdentification"].toString(), nm = book.name(n); if (was == "ringing" && st == "active") book.called(n, nm, "in");
        m_call = {{"state", st}, {"n", n}, {"name", nm.isEmpty() ? c["Name"].toString() : nm}, {"since", st == "active" ? (m_call["since"].toDouble() > 0 ? m_call["since"] : QJsonValue(double(now()))) : QJsonValue(0)}, {"here", true}}; soon();
    }
    void wifiCall(const QJsonObject &b)
    {
        if (!blue.current().isEmpty()) return; const QString e = b["event"].toString(), n = b["phoneNumber"].toString(); QString nm = book.name(n); if (nm.isEmpty() && b["contactName"].toString() != n) nm = b["contactName"].toString();
        if (e == "missedCall") { book.called(n, nm, "missed"); all({{"e", "missed"}, {"name", nm}, {"n", n}}); m_call = {}; soon(); return; }
        if (b["isCancel"].toVariant().toBool()) { m_call = {}; soon(); return; }
        if (e == "talking" && m_call["state"] == "ringing") book.called(n, nm, "in");
        m_call = {{"state", e == "ringing" ? "ringing" : "active"}, {"n", n}, {"name", nm}, {"since", e == "talking" ? double(now()) : 0.}, {"here", false}}; soon();
        const auto again = m_call; QTimer::singleShot(e == "ringing" ? 90000 : 4 * 3600000, this, [this, again] { if (m_call == again) { m_call = {}; soon(); } }); // in case the end got lost
    }
    Book book; Wifi wifi; Blue blue; QLocalServer m_srv; QList<QLocalSocket *> m_clients; QSet<QLocalSocket *> m_scan; QTimer m_tell, m_show; QSet<QString> m_fresh; QJsonObject m_call;
};

int runPhoneLink(int argc, char **argv)
{
    umask(077); QCoreApplication g(argc, argv); QDir().mkpath(dir()); QFile::setPermissions(dir(), QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
    QFile lock(dir() + "/lock"); if (!lock.open(QFile::WriteOnly) || flock(lock.handle(), LOCK_EX | LOCK_NB) != 0) return 0; // one is enough
    Link l; return g.exec();
}

// ------------------------------------------------------------------ the desktop's side
Phone::Phone(QObject *p) : QObject(p)
{
    m_again.setSingleShot(true); connect(&m_again, &QTimer::timeout, this, &Phone::attach);
    connect(&m_s, &QLocalSocket::connected, this, [this] { m_tries = 0; for (const auto &b : std::exchange(m_wait, {})) m_s.write(b); });
    connect(&m_s, &QLocalSocket::disconnected, this, [this] { m_buf.clear(); m_state = {}; emit changed(); if (m_on) m_again.start(1500); });
    connect(&m_s, &QLocalSocket::errorOccurred, this, [this] { if (!m_on || m_s.state() == QLocalSocket::ConnectedState) return; if (m_tries++ % 8 == 0) detach({QCoreApplication::applicationFilePath(), "phone-link"}); if (m_tries < 60) m_again.start(m_tries < 20 ? 150 : 3000); });
    connect(&m_s, &QLocalSocket::readyRead, this, [this] {
        m_buf += m_s.readAll();
        for (int i; (i = m_buf.indexOf('\n')) >= 0;) {
            const QVariantMap e = QJsonDocument::fromJson(m_buf.left(i)).toVariant().toMap(); m_buf.remove(0, i + 1); const QString k = e["e"].toString();
            if (k == "state") { m_state = e; emit changed(); } else if (k == "threads") { m_threads = e["l"].toList(); emit threadsChanged(); } else if (k == "contacts") { m_contacts = e["l"].toList(); emit contactsChanged(); } else if (k == "recent") { m_recent = e["l"].toList(); emit recentChanged(); } else emit event(e);
        } });
}
void Phone::attach() { if (m_on && m_s.state() == QLocalSocket::UnconnectedState) m_s.connectToServer(sock()); }
void Phone::setOn(bool v) { if (v == m_on) return; m_on = v; m_tries = 0; emit onChanged(); if (v) attach(); else { m_again.stop(); m_s.disconnectFromServer(); m_threads = {}; m_contacts = {}; m_recent = {}; emit threadsChanged(); emit contactsChanged(); emit recentChanged(); } }
void Phone::send(const QVariantMap &c) { const QByteArray b = QJsonDocument::fromVariant(c).toJson(QJsonDocument::Compact) + "\n"; if (m_s.state() == QLocalSocket::ConnectedState) m_s.write(b); else if (m_wait.size() < 50) m_wait << b; }
#include "phone.moc"
