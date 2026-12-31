#include "config.h"
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJSValue>
#include <QSaveFile>
#include <QStandardPaths>

QString Config::path() { return QDir::homePath() + "/.config/nexos/settings.json"; }

QVariantMap Config::defaults()
{
    return {
        {"dark", false}, {"accent", "#2F7DF6"}, {"wallpaper", "/usr/share/backgrounds/nexos/Flow Light.jpg"}, {"wallpaperDark", "/usr/share/backgrounds/nexos/Flow Dark.jpg"},
        {"wallpaperAuto", true}, {"wallpaperFit", "fill"}, {"wallpaperShuffle", 0}, {"accentAuto", false}, {"darkAuto", false}, {"darkFrom", 19}, {"darkTo", 7}, {"font", "Inter"}, {"looks", QVariantList{}}, {"glass", true}, {"lite", false}, {"liteAuto", true}, {"reduceMotion", false},
        {"dockSize", 54}, {"dockMagnify", true}, {"dockZoom", 1.7}, {"dockAutohide", false}, {"dockSide", "bottom"}, {"dockStyle", "float"}, {"dockGap", 12}, {"dockMark", "dot"}, {"dockTrash", true}, {"clickMinimize", true},
        {"dockApps", QStringList{"nexos-launcher", "thunar", "firefox-esr", "nexos-store", "nexos-android", "org.nexos.text", "ristretto", "foot", "nexos-settings"}},
        {"animOpen", "pop"}, {"animClose", "pop"}, {"animMinimize", "genie"}, {"animSpeed", 1.0}, {"wobbly", false}, {"startupAnimation", true}, {"startupSound", true}, {"uiSounds", true},
        {"clock24", false}, {"clockSeconds", false}, {"clockDate", true}, {"dnd", false}, {"nightLight", false}, {"batteryPercent", true}, {"barStyle", "glass"}, {"barMenus", true}, {"barClock", "right"}, {"barNetwork", true}, {"barSearch", true}, {"barLoad", false},
        {"buttonsSide", "left"}, {"buttonsStyle", "color"}, {"corners", 12}, {"shadow", "soft"}, {"slimTitles", false}, {"cursorSize", 24},
        {"cornerTL", "overview"}, {"cornerTR", "none"}, {"cornerBL", "none"}, {"cornerBR", "none"}, {"cornerWait", 320}, {"pill", true}, {"pillMusic", true}, {"usage", true}, {"makerSound", true},
        {"gameMode", true}, {"gameSpeed", true}, {"gameQuiet", true}, {"gameFps", false}, {"gameFpsAt", "TL"}, {"gamesAdd", QStringList{}}, {"gamesHide", QStringList{}},
        {"widgets", QVariantList{}}, {"widgetNote", ""}, {"widgetGlass", true},
        {"kbLayout", ""}, {"composeKey", ""}, {"charsFav", QVariantList()}, {"naturalScroll", true}, {"mouseNatural", false}, {"tapToClick", true}, {"pointerSpeed", 0.0},
        {"lockAfter", 10}, {"screenOffAfter", 15}, {"displays", QVariantMap{}}, {"updateAlerts", true}, {"nesu", true}, {"nesuHey", false}, {"nesuSpeak", true}, {"nesuSpeed", 1.0}, {"nesuMic", ""}, {"nesuOwn", QVariantList{}}, {"nesuCity", ""}, {"nesuUnits", "auto"}, {"barNesu", true}, {"nesuMet", false}, {"phone", false}, {"clipHistory", true}, {"emojiRecent", QVariantList{}}, {"shotMode", "full"}, {"readLang", "eng"}, {"shotDelay", 0}, {"shotSound", ""}, {"wallpaperFx", ""}, {"nearby", false}, {"mirrorDark", true}, {"mirrorSound", true}, {"mirrorSize", "m"}, {"mirrorKind", "android"}, {"reviewName", ""}, {"nearbyName", ""}, {"calView", "month"}, {"camTimer", true}, {"camMirror", true}, {"camSound", true}, {"saver", "flow"}, {"saverAfter", 5}, {"dockFolders", QVariantList{QVariantMap{{"p", "Downloads"}, {"v", "auto"}}}}, {"phoneAlerts", true}, {"welcomeDone", false},
    };
}

Config::Config(QObject *parent) : QQmlPropertyMap(this, parent)
{
    load();
    m_applyTimer.setSingleShot(true);
    m_applyTimer.setInterval(120);
    connect(&m_applyTimer, &QTimer::timeout, this, [this] { applySettings(all()); });
    connect(this, &QQmlPropertyMap::valueChanged, this, [this](const QString &k, const QVariant &) { save(); emit changed(k); });
    connect(&m_watch, &QFileSystemWatcher::fileChanged, this, [this] {
        QTimer::singleShot(40, this, [this] { load(); if (QFile::exists(path())) m_watch.addPath(path()); });
    });
    if (!QFile::exists(path())) save();
    m_watch.addPath(path());
}

QVariantMap Config::all() const
{
    QVariantMap m;
    for (const auto &k : keys()) m[k] = value(k);
    return m;
}

void Config::load()
{
    QVariantMap m = defaults();
    QFile sys("/etc/nexos/defaults.json"), f(path());
    if (sys.open(QFile::ReadOnly)) m.insert(QJsonDocument::fromJson(sys.readAll()).object().toVariantMap());
    if (f.open(QFile::ReadOnly)) {
        QByteArray raw = f.readAll();
        if (!raw.isEmpty() && raw == m_lastWritten) return;
        const auto own = QJsonDocument::fromJson(raw).object().toVariantMap();
        m.insert(own);
        if (own.contains("hotCorner") && !own.contains("cornerTL")) m["cornerTL"] = own["hotCorner"].toBool() ? "overview" : "none"; // from before 1.3
    }
    m.remove("hotCorner");
    for (auto it = m.begin(); it != m.end(); ++it)
        if (value(it.key()) != it.value()) { insert(it.key(), it.value()); emit changed(it.key()); }
}

void Config::save()
{
    QDir().mkpath(QFileInfo(path()).path());
    m_lastWritten = QJsonDocument(QJsonObject::fromVariantMap(all())).toJson();
    QSaveFile f(path());
    if (f.open(QFile::WriteOnly)) { f.write(m_lastWritten); f.commit(); }
    if (!m_watch.files().contains(path())) m_watch.addPath(path());
}

void Config::set(const QString &key, const QVariant &v)
{
    QVariant n = v.metaType() == QMetaType::fromType<QJSValue>() ? v.value<QJSValue>().toVariant() : v;
    load(); // another Nexos program may have changed something a moment ago
    if (value(key) == n) return;
    insert(key, n);
    save();
    emit changed(key);
    m_applyTimer.start();
}

void Config::merge(const QVariantMap &values)
{
    load();
    QStringList was;
    for (auto it = values.begin(); it != values.end(); ++it) if (value(it.key()) != it.value()) { insert(it.key(), it.value()); was << it.key(); }
    if (was.isEmpty()) return;
    save();
    for (const auto &k : was) emit changed(k);
    m_applyTimer.start();
}
void Config::apply() { m_applyTimer.start(); }
void Config::reset()
{
    auto d = defaults();
    d["welcomeDone"] = true;
    for (auto it = d.begin(); it != d.end(); ++it) insert(it.key(), it.value());
    save();
    m_applyTimer.start();
}
