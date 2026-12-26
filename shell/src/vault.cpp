#include "vault.h"
#include "sys.h"
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QFileInfo>
#include <QMessageAuthenticationCode>
#include <QProcess>
#include <QSaveFile>
#include <QtEndian>
#include <QThread>
#include <QUrl>
#include <QUrlQuery>
#include <QUuid>
#include <cmath>
#include <dlfcn.h>
#include <functional>
// The few parts of libsodium that are needed. It's loaded when the app is used, so nothing else in Nexos carries it around.
static struct Sodium {
    int (*init)() = nullptr; void (*random)(void *, size_t) = nullptr; uint32_t (*uniform)(uint32_t) = nullptr; void (*wipe)(void *, size_t) = nullptr;
    int (*pwhash)(unsigned char *, unsigned long long, const char *, unsigned long long, const unsigned char *, unsigned long long, size_t, int) = nullptr;
    int (*seal)(unsigned char *, const unsigned char *, unsigned long long, const unsigned char *, const unsigned char *) = nullptr;
    int (*unseal)(unsigned char *, const unsigned char *, unsigned long long, const unsigned char *, const unsigned char *) = nullptr;
    bool ok = false;
    void load()
    {
        if (ok) return; void *h = dlopen("libsodium.so.23", RTLD_NOW); if (!h) return;
#define GET(f, n) f = reinterpret_cast<decltype(f)>(dlsym(h, n)); if (!f) return;
        GET(init, "sodium_init") GET(random, "randombytes_buf") GET(uniform, "randombytes_uniform") GET(wipe, "sodium_memzero") GET(pwhash, "crypto_pwhash") GET(seal, "crypto_secretbox_easy") GET(unseal, "crypto_secretbox_open_easy")
#undef GET
        ok = init() >= 0;
    }
} S;
constexpr int SALT = 16, KEY = 32, NONCE = 24, MAC = 16, ARGON2ID13 = 2; static const QByteArray MAGIC("NEXOSVAULT1\n");   // file: magic, ops, memory, salt, nonce, locked contents
Vault::Vault(QObject *p) : QObject(p)
{
    S.load(); m_wipe.setSingleShot(true); m_wipe.setInterval(40000);
    connect(&m_wipe, &QTimer::timeout, this, [this] { // only if it's still the password that's on the clipboard
        QProcess q; q.start("wl-paste", {"-n", "--type", "text"}); q.waitForFinished(1500); if (QCryptographicHash::hash(q.readAllStandardOutput(), QCryptographicHash::Sha256) == m_copied) { QProcess::startDetached("wl-copy", {"--clear"}); emit cleared(); } });
}
Vault::~Vault() { if (m_wipe.isActive()) { m_wipe.stop(); QProcess::startDetached("sh", {"-c", "sleep 30; [ \"$(wl-paste -n --type text 2>/dev/null | sha256sum | cut -d' ' -f1)\" = " + QString::fromLatin1(m_copied.toHex()) + " ] && wl-copy --clear"}); } lock(); }
QString Vault::path() { const QString o = qEnvironmentVariable("NEXOS_VAULT"); return o.isEmpty() ? QDir::homePath() + "/.local/share/nexos/passwords.vault" : o; }
bool Vault::exists() const { return QFile::exists(path()); }
void Vault::derive(const QString &master, const QByteArray &salt, quint64 ops, quint64 mem, std::function<void(QByteArray)> then)
{
    m_busy = true; emit changed(); const QByteArray m = master.normalized(QString::NormalizationForm_C).toUtf8(); auto *out = new QByteArray(KEY, 0);
    auto *t = QThread::create([=] { if (!S.ok || S.pwhash(reinterpret_cast<unsigned char *>(out->data()), KEY, m.constData(), m.size(), reinterpret_cast<const unsigned char *>(salt.constData()), ops, mem, ARGON2ID13) != 0) out->clear(); });
    connect(t, &QThread::finished, this, [=, this] { t->deleteLater(); m_busy = false; const QByteArray k = *out; delete out; then(k); emit changed(); }); t->start();
}
void Vault::unlock(const QString &master)
{
    if (m_busy) return; QFile f(path()); const QByteArray d = f.open(QFile::ReadOnly) ? f.readAll() : QByteArray(); const int head = MAGIC.size() + 16 + SALT + NONCE;
    if (!d.startsWith(MAGIC) || d.size() < head + MAC) { emit opened(false); return; }
    const char *p = d.constData() + MAGIC.size(); const quint64 ops = qFromLittleEndian<quint64>(p), mem = qFromLittleEndian<quint64>(p + 8); const QByteArray salt = d.mid(MAGIC.size() + 16, SALT);
    if (ops > 20 || mem > (1ull << 30)) { emit opened(false); return; }
    derive(master, salt, ops, mem, [=, this](const QByteArray &k) {
        QByteArray out(d.size() - head - MAC, 0); const auto *u = reinterpret_cast<const unsigned char *>(d.constData());
        if (k.isEmpty() || S.unseal(reinterpret_cast<unsigned char *>(out.data()), u + head, d.size() - head, u + head - NONCE, reinterpret_cast<const unsigned char *>(k.constData())) != 0) { emit opened(false); return; }
        m_items = QJsonDocument::fromJson(out).object()["items"].toArray().toVariantList(); S.wipe(out.data(), out.size()); m_key = k; m_salt = salt; m_ops = ops; m_mem = mem; emit opened(true); });
}
void Vault::create(const QString &master)
{
    if (m_busy || (exists() && !open()) || !S.ok) { emit opened(false); return; }
    QByteArray salt(SALT, 0); S.random(salt.data(), SALT);
    derive(master, salt, 3, 128 << 20, [=, this](const QByteArray &k) { if (k.isEmpty()) { emit opened(false); return; } m_key = k; m_salt = salt; m_ops = 3; m_mem = 128 << 20; const bool ok = save(); if (!ok) m_key.clear(); emit opened(ok); });
}
bool Vault::save()
{
    if (m_key.isEmpty()) return false; QByteArray plain = QJsonDocument(QJsonObject{{"items", QJsonArray::fromVariantList(m_items)}}).toJson(QJsonDocument::Compact), nonce(NONCE, 0), box(plain.size() + MAC, 0), n(16, 0);
    S.random(nonce.data(), NONCE); S.seal(reinterpret_cast<unsigned char *>(box.data()), reinterpret_cast<const unsigned char *>(plain.constData()), plain.size(), reinterpret_cast<const unsigned char *>(nonce.constData()), reinterpret_cast<const unsigned char *>(m_key.constData())); S.wipe(plain.data(), plain.size());
    qToLittleEndian<quint64>(m_ops, n.data()); qToLittleEndian<quint64>(m_mem, n.data() + 8);
    QDir().mkpath(QFileInfo(path()).path()); if (QFile::exists(path())) { QFile::remove(path() + ".old"); QFile::copy(path(), path() + ".old"); }
    QSaveFile f(path()); if (!f.open(QFile::WriteOnly)) return false; f.setPermissions(QFile::ReadOwner | QFile::WriteOwner); f.write(MAGIC + n + m_salt + nonce + box); return f.commit();
}
void Vault::lock() { if (!m_key.isEmpty()) S.wipe(m_key.data(), m_key.size()); m_key.clear(); m_items.clear(); emit changed(); }
bool Vault::put(const QVariantMap &i)
{
    if (!open()) return false; const auto was = m_items; QVariantMap n = i; if (n["id"].toString().isEmpty()) n["id"] = QUuid::createUuid().toString(QUuid::Id128); n["t"] = double(QDateTime::currentMSecsSinceEpoch());
    bool there = false; for (auto &x : m_items) if (x.toMap()["id"] == n["id"]) { x = n; there = true; } if (!there) m_items << n; const bool ok = save(); if (!ok) m_items = was; emit changed(); return ok;
}
bool Vault::remove(const QString &id) { if (!open()) return false; const auto was = m_items; m_items.removeIf([&](const QVariant &x) { return x.toMap()["id"] == id; }); const bool ok = save(); if (!ok) m_items = was; emit changed(); return ok; }
QString Vault::make(int n, bool digits, bool signs) const
{
    if (!S.ok) return {}; const QStringList sets = [&] { QStringList l{"abcdefghijkmnopqrstuvwxyz", "ABCDEFGHJKLMNPQRSTUVWXYZ"}; if (digits) l << "23456789"; if (signs) l << "!#$%&*+-=?@_"; return l; }(); const QString all = sets.join("");
    n = qBound(6, n, 64); QString o; for (const auto &s : sets) o += s[int(S.uniform(s.size()))]; while (o.size() < n) o += all[int(S.uniform(all.size()))];
    for (int i = o.size() - 1; i > 0; i--) { const int j = int(S.uniform(i + 1)); const QChar c = o[i]; o[i] = o[j]; o[j] = c; } return o;
}
QString Vault::phrase(int n) const // easy to say and to type: made-up words of two or three syllables
{
    if (!S.ok) return {}; static const QStringList A{"b", "br", "d", "dr", "f", "fl", "g", "gr", "h", "j", "k", "kl", "l", "m", "n", "p", "pl", "r", "s", "sk", "st", "t", "tr", "v", "w", "z"}, B{"a", "e", "i", "o", "u", "ai", "oo", "ea"}, C{"", "", "n", "r", "l", "m", "k", "s", "t"};
    QStringList w; for (int i = 0; i < n; i++) { QString s; for (int k = 0, m = 2 + int(S.uniform(2)); k < m; k++) s += A[int(S.uniform(A.size()))] + B[int(S.uniform(B.size()))] + (k == m - 1 ? C[int(S.uniform(C.size()))] : QString()); w << s; } return w.join("-") + "-" + QString::number(10 + S.uniform(90));
}
int Vault::strength(const QString &p) const
{
    if (p.isEmpty()) return 0; int pool = 0; bool a = false, b = false, c = false, d = false; for (const QChar x : p) { a |= x.isLower(); b |= x.isUpper(); c |= x.isDigit(); d |= !x.isLetterOrNumber(); } pool = a * 26 + b * 26 + c * 10 + d * 20;
    double len = 0; QChar last, before; for (const QChar x : p) { const int s = x.unicode() - last.unicode(); len += x == last ? .25 : (qAbs(s) == 1 && last.unicode() - before.unicode() == s) ? .4 : 1; before = last; last = x; }
    static const QStringList bad{"password", "passwort", "qwerty", "123456", "letmein", "welcome", "iloveyou", "admin", "dragon", "monkey", "football", "abc123", "minecraft", "roblox"}; for (const auto &w : bad) if (p.contains(w, Qt::CaseInsensitive)) len -= w.size() - 1.5;
    const double bits = qMax(0., len) * std::log2(qMax(2, pool)); return bits < 28 ? 0 : bits < 42 ? 1 : bits < 58 ? 2 : bits < 78 ? 3 : 4;
}
QVariantMap Vault::code(const QString &secret) const
{
    QString s = secret; int digits = 6, period = 30; if (s.startsWith("otpauth://")) { const QUrl u(s); const QUrlQuery q(u); s = q.queryItemValue("secret"); if (q.hasQueryItem("digits")) digits = qBound(6, q.queryItemValue("digits").toInt(), 8); if (q.hasQueryItem("period")) period = qMax(10, q.queryItemValue("period").toInt()); }
    QByteArray k; quint32 v = 0; int bits = 0; for (QChar c : s.toUpper()) { if (c == ' ' || c == '-' || c == '=') continue; const int i = c >= 'A' && c <= 'Z' ? c.unicode() - 'A' : c >= '2' && c <= '7' ? c.unicode() - '2' + 26 : -1; if (i < 0) return {}; v = (v << 5) | quint32(i); bits += 5; if (bits >= 8) { bits -= 8; k += char((v >> bits) & 0xFF); } } if (k.size() < 5) return {};
    const qint64 now = QDateTime::currentSecsSinceEpoch(); QByteArray t(8, 0); qToBigEndian<quint64>(quint64(now / period), t.data()); const QByteArray h = QMessageAuthenticationCode::hash(t, k, QCryptographicHash::Sha1); const int o = h[19] & 15; const quint32 n = qFromBigEndian<quint32>(h.constData() + o) & 0x7FFFFFFF; quint32 m = 1; for (int i = 0; i < digits; i++) m *= 10;
    return {{"code", QString::number(n % m).rightJustified(digits, '0')}, {"left", int(period - now % period)}, {"period", period}};
}
void Vault::copy(const QString &t)
{
    m_copied = QCryptographicHash::hash(t.toUtf8(), QCryptographicHash::Sha256); QSaveFile f(qEnvironmentVariable("XDG_RUNTIME_DIR") + "/nexos-secret"); if (f.open(QFile::WriteOnly)) { f.setPermissions(QFile::ReadOwner | QFile::WriteOwner); f.write(m_copied.toHex()); f.commit(); }
    QProcess p; p.setProcessEnvironment(cleanEnv()); p.start("wl-copy", {"--type", "text/plain;charset=utf-8"}); p.write(t.toUtf8()); p.closeWriteChannel(); p.waitForFinished(1500); m_wipe.start();
}
static QList<QStringList> rows(const QString &t)
{
    QList<QStringList> out; QStringList r; QString c; bool q = false; for (int i = 0; i < t.size(); i++) { const QChar x = t[i]; if (q) { if (x == '"') { if (i + 1 < t.size() && t[i + 1] == '"') { c += '"'; i++; } else q = false; } else c += x; } else if (x == '"') q = true; else if (x == ',') { r << c; c.clear(); } else if (x == '\n') { r << c; c.clear(); if (r.size() > 1 || !r[0].isEmpty()) out << r; r.clear(); } else if (x != '\r') c += x; } if (!c.isEmpty() || !r.isEmpty()) { r << c; out << r; } return out;
}
QVariantMap Vault::bring(const QString &file)
{
    QFile f(file); if (!open() || !f.open(QFile::ReadOnly)) return {{"added", -1}}; QString t = QString::fromUtf8(f.readAll()); if (t.startsWith(QChar(0xFEFF))) t.remove(0, 1); const auto l = rows(t); if (l.size() < 2) return {{"added", -1}};
    const auto col = [&](std::initializer_list<const char *> names) { for (const char *n : names) for (int i = 0; i < l[0].size(); i++) if (l[0][i].trimmed().compare(QLatin1String(n), Qt::CaseInsensitive) == 0) return i; return -1; };
    const int name = col({"name", "title", "account"}), url = col({"url", "login_uri", "website", "web site", "urls"}), user = col({"username", "login_username", "user name", "login name", "user", "email"}), pass = col({"password", "login_password"}), note = col({"notes", "note", "extra", "comments"}), otp = col({"otpauth", "login_totp", "totp", "otp"}); if (pass < 0) return {{"added", -1}};
    int added = 0, same = 0; const auto was = m_items; for (int i = 1; i < l.size(); i++) { const auto at = [&](int c) { return c >= 0 && c < l[i].size() ? l[i][c] : QString(); }; if (at(pass).isEmpty() && at(note).isEmpty()) continue; const QString host = QUrl::fromUserInput(at(url).section(',', 0, 0)).host(); QString n = at(name).trimmed(); if (n.isEmpty()) n = host.startsWith("www.") ? host.mid(4) : host;
        const bool have = std::any_of(m_items.cbegin(), m_items.cend(), [&](const QVariant &x) { const auto m = x.toMap(); return m["user"] == at(user) && m["pass"] == at(pass) && QUrl::fromUserInput(m["url"].toString()).host() == host; }); if (have) { same++; continue; }
        m_items << QVariantMap{{"id", QUuid::createUuid().toString(QUuid::Id128)}, {"name", n.isEmpty() ? "Login" : n}, {"url", at(url).section(',', 0, 0)}, {"user", at(user)}, {"pass", at(pass)}, {"note", at(note)}, {"totp", at(otp)}, {"t", double(QDateTime::currentMSecsSinceEpoch())}}; added++; }
    if (added && !save()) { m_items = was; added = -1; } emit changed(); return {{"added", added}, {"same", same}};
}
bool Vault::take(const QString &file) const
{
    if (!open()) return false; const auto q = [](QString s) { return "\"" + s.replace("\"", "\"\"") + "\""; }; QString o = "name,url,username,password,notes,totp\n"; for (const auto &x : m_items) { const auto m = x.toMap(); o += q(m["name"].toString()) + "," + q(m["url"].toString()) + "," + q(m["user"].toString()) + "," + q(m["pass"].toString()) + "," + q(m["note"].toString()) + "," + q(m["totp"].toString()) + "\n"; }
    QSaveFile f(file); if (!f.open(QFile::WriteOnly)) return false; f.setPermissions(QFile::ReadOwner | QFile::WriteOwner); f.write(o.toUtf8()); return f.commit();
}
