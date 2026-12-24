#include "apps.h"
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QLocale>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <algorithm>
static QStringList dirs()
{
    QStringList d{QDir::homePath() + "/.local/share/applications", QDir::homePath() + "/.local/share/flatpak/exports/share/applications", "/var/lib/flatpak/exports/share/applications"};
    const QString x = qEnvironmentVariable("XDG_DATA_DIRS", "/usr/local/share:/usr/share");
    for (const auto &p : x.split(':', Qt::SkipEmptyParts)) if (!d.contains(p + "/applications")) d << p + "/applications";
    return d;
}
Apps::Apps(QObject *parent) : QObject(parent)
{
    m_later.setSingleShot(true);
    m_later.setInterval(500);
    connect(&m_later, &QTimer::timeout, this, &Apps::scan);
    connect(&m_watch, &QFileSystemWatcher::directoryChanged, this, [this] { m_later.start(); });
    QDir().mkpath(QDir::homePath() + "/.local/share/applications");
    scan();
}
static QVariantMap parse(const QString &path, const QString &id)
{
    QFile f(path);
    if (!f.open(QFile::ReadOnly)) return {};
    QHash<QString, QString> kv;
    bool in = false;
    for (const auto &raw : QString::fromUtf8(f.readAll()).split('\n')) {
        QString l = raw.trimmed();
        if (l.startsWith('[')) { in = l == "[Desktop Entry]"; continue; }
        int e = l.indexOf('=');
        if (in && e > 0 && !l.startsWith('#')) kv[l.left(e).trimmed()] = l.mid(e + 1).trimmed();
    }
    if (kv.value("Type", "Application") != "Application" || kv.value("Hidden") == "true") return {};
    if (kv.contains("TryExec") && QStandardPaths::findExecutable(kv["TryExec"]).isEmpty() && !QFile::exists(kv["TryExec"])) return {};
    const QString loc = QLocale().name(), lang = loc.left(2);
    auto tr = [&](const QString &k) { for (const auto &x : {k + "[" + loc + "]", k + "[" + lang + "]"}) if (kv.contains(x)) return kv[x]; return kv.value(k); };
    QStringList only = kv.value("OnlyShowIn").split(';', Qt::SkipEmptyParts);
    bool hide = kv.value("NoDisplay") == "true" || (!only.isEmpty() && !only.contains("Nexos") && !only.contains("GNOME")) || kv.value("NotShowIn").contains("Nexos");
    QString kind = id.startsWith("waydroid.") ? "Android" : (kv.value("Exec").contains("wine") ? "Windows" : "App");
    return {{"id", id}, {"name", tr("Name")}, {"comment", tr("Comment")}, {"generic", tr("GenericName")}, {"icon", kv.value("Icon")}, {"exec", kv.value("Exec")}, {"dir", kv.value("Path")}, {"terminal", kv.value("Terminal") == "true"},
            {"keywords", tr("Keywords")}, {"categories", kv.value("Categories")}, {"mime", kv.value("MimeType")}, {"wmclass", kv.value("StartupWMClass")}, {"hidden", hide}, {"kind", kind}, {"path", path}};
}
void Apps::scan()
{
    QHash<QString, QVariantMap> by;
    if (!m_watch.directories().isEmpty()) m_watch.removePaths(m_watch.directories());
    for (const auto &d : dirs()) {
        QDir dir(d);
        if (!dir.exists()) continue;
        m_watch.addPath(d);
        QDirIterator walk(d, {"*.desktop"}, QDir::Files | QDir::Dirs | QDir::AllDirs | QDir::NoDotAndDotDot, QDirIterator::Subdirectories); // Wine puts its entries in subfolders
        while (walk.hasNext()) {
            walk.next();
            const QFileInfo fi = walk.fileInfo();
            if (fi.isDir()) { m_watch.addPath(fi.filePath()); continue; }
            QString id = dir.relativeFilePath(fi.filePath()).chopped(8).replace('/', '-');
            if (by.contains(id)) continue;
            auto m = parse(fi.filePath(), id);
            by[id] = m; // remembered even when hidden so a user file can hide a system one
        }
    }
    m_byId.clear(); m_byClass.clear(); m_list.clear();
    for (auto it = by.begin(); it != by.end(); ++it) {
        if (it->isEmpty()) continue;
        m_byId[it.key()] = *it;
        if (!it->value("wmclass").toString().isEmpty() && (!it->value("hidden").toBool() || !m_byClass.contains(it->value("wmclass").toString().toLower()))) m_byClass[it->value("wmclass").toString().toLower()] = it.key();
        if (!it->value("hidden").toBool()) m_list << *it;
    }
    std::sort(m_list.begin(), m_list.end(), [](const QVariant &a, const QVariant &b) { return a.toMap()["name"].toString().compare(b.toMap()["name"].toString(), Qt::CaseInsensitive) < 0; });
    emit changed();
}
QString Apps::idForWindow(const QString &app) const
{
    const QString l = app.toLower();
    if (m_byClass.contains(l)) return m_byClass[l];
    if (m_byId.contains(app)) return app;
    for (auto it = m_byId.begin(); it != m_byId.end(); ++it) if (it.key().toLower() == l || it.key().toLower().endsWith("." + l)) return it.key();
    for (auto it = m_byId.begin(); it != m_byId.end(); ++it) if (!l.isEmpty() && it->value("exec").toString().section(' ', 0, 0).section('/', -1).toLower() == l) return it.key();
    return {};
}
// Undo the two layers of escaping a menu entry's command can have: \\s \\n \\t \\\\ in the file itself, then shell-style quotes.
static QStringList splitExec(const QString &raw)
{
    QString v;
    for (int i = 0; i < raw.size(); i++) {
        if (raw[i] == '\\' && i + 1 < raw.size()) {
            const QChar c = raw[++i];
            if (c == 's') v += ' '; else if (c == 'n') v += '\n'; else if (c == 't') v += '\t'; else if (c == 'r') v += '\r'; else if (c == '\\') v += '\\'; else (v += '\\') += c;
        } else v += raw[i];
    }
    QStringList out;
    QString cur;
    QChar q;
    bool any = false;
    for (int i = 0; i < v.size(); i++) {
        const QChar c = v[i];
        if (c == '\\' && q != '\'' && i + 1 < v.size()) { cur += v[++i]; any = true; }
        else if (!q.isNull()) { if (c == q) q = QChar(); else cur += c; }
        else if (c == '"' || c == '\'') { q = c; any = true; }
        else if (c.isSpace()) { if (any) out << cur; cur.clear(); any = false; }
        else { cur += c; any = true; }
    }
    if (any) out << cur;
    return out;
}
bool Apps::launch(const QString &id, const QStringList &files)
{
    auto a = m_byId.value(id);
    if (a.isEmpty()) return false;
    QStringList args = splitExec(a["exec"].toString()), out;
    for (auto &s : args) {
        if (s == "%f" || s == "%u") { if (!files.isEmpty()) out << files.first(); }
        else if (s == "%F" || s == "%U") out << files;
        else if (s == "%i" || s == "%c" || s == "%k") continue;
        else { s.remove(QRegularExpression("%[a-zA-Z]")); s.replace("%%", "%"); out << s; }
    }
    if (out.isEmpty()) return false;
    if (a["terminal"].toBool()) out = QStringList{"foot"} + out;
    QString dir = a["dir"].toString();
    emit launched(id);
    // Each app gets its own scope so that closing the shell never takes apps down with it.
    QString prog = out.takeFirst();
    if (!QStandardPaths::findExecutable("systemd-run").isEmpty() && QFile::exists(qEnvironmentVariable("XDG_RUNTIME_DIR") + "/systemd/private")) {
        out = QStringList{"--user", "--scope", "--quiet", "--collect", "--slice=app.slice", "--", prog} + out;
        prog = "systemd-run";
    }
    return QProcess::startDetached(prog, out, dir.isEmpty() ? QDir::homePath() : dir);
}
QVariantList Apps::search(const QString &q, int limit) const
{
    const QString s = q.trimmed().toLower();
    if (s.isEmpty()) return {};
    QList<QPair<int, QVariantMap>> hits;
    for (const auto &v : m_list) {
        auto a = v.toMap();
        QString n = a["name"].toString().toLower();
        int score = 0;
        if (n == s) score = 100;
        else if (n.startsWith(s)) score = 80;
        else if (n.contains(" " + s)) score = 60;
        else if (n.contains(s)) score = 40;
        else if (a["generic"].toString().toLower().contains(s) || a["keywords"].toString().toLower().contains(s)) score = 25;
        else if (s.size() > 3 && a["comment"].toString().toLower().contains(s)) score = 10;
        if (score) hits << qMakePair(score, a);
    }
    std::stable_sort(hits.begin(), hits.end(), [](auto &a, auto &b) { return a.first > b.first; });
    QVariantList out;
    for (const auto &h : hits) { if (out.size() >= limit) break; out << h.second; }
    return out;
}
