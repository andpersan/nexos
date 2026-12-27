#pragma once
#include <QDateTime>
#include <QFileSystemWatcher>
#include <QJSValue>
#include <QObject>
#include <QProcess>
#include <QQuickWindow>
#include <QTimer>
#include <QVariant>
// The environment as it was before this program changed it, for the programs it starts
QProcessEnvironment cleanEnv();
bool detach(const QStringList &cmd, const QString &dir = {});
// Small helpers QML can't do on its own, plus live system status.
class Sys : public QObject {
    Q_OBJECT
    Q_PROPERTY(QDateTime now READ now NOTIFY tick)
    Q_PROPERTY(bool everySecond MEMBER m_fine WRITE setEverySecond)
    Q_PROPERTY(bool trashFull READ trashFull NOTIFY trash)
    Q_PROPERTY(bool live READ live CONSTANT)
    Q_PROPERTY(QString home READ home CONSTANT)
    Q_PROPERTY(QString user READ user CONSTANT)
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(bool hasBattery READ hasBattery NOTIFY power)
    Q_PROPERTY(int battery READ battery NOTIFY power)
    Q_PROPERTY(bool charging READ charging NOTIFY power)
    Q_PROPERTY(int volume READ volume NOTIFY audio)
    Q_PROPERTY(bool muted READ muted NOTIFY audio)
    Q_PROPERTY(QVariantMap net READ net NOTIFY network)
    Q_PROPERTY(bool hasBrightness READ hasBrightness CONSTANT)
    Q_PROPERTY(int brightness READ brightness NOTIFY light)
public:
    explicit Sys(bool status, QObject *parent = nullptr);
    QDateTime now() const { return QDateTime::currentDateTime(); }
    void setEverySecond(bool on) { if (on != m_fine) { m_fine = on; clock(); } }
    bool trashFull() const { return m_trash; }
    bool live() const;
    QString home() const;
    QString user() const { return qEnvironmentVariable("USER", "user"); }
    QString version() const { return NEXOS_VERSION; }
    bool hasBattery() const { return m_hasBat; }
    int battery() const { return m_bat; }
    bool charging() const { return m_chg; }
    int volume() const { return m_vol; }
    bool muted() const { return m_mute; }
    QVariantMap net() const { return m_net; }
    bool hasBrightness() const;
    int brightness() const { return m_light; }
    Q_INVOKABLE void run(const QStringList &cmd, const QJSValue &done = {}, const QString &input = {});
    Q_INVOKABLE QObject *stream(const QStringList &cmd, const QJSValue &chunk, const QJSValue &done = {});
    Q_INVOKABLE void stopStream(QObject *p);
    Q_INVOKABLE void spawn(const QStringList &cmd);
    Q_INVOKABLE void print(const QString &line) const;
    Q_INVOKABLE QString read(const QString &path) const;
    Q_INVOKABLE bool write(const QString &path, const QString &text) const;
    Q_INVOKABLE bool exists(const QString &path) const;
    Q_INVOKABLE QVariantList files(const QString &dir, const QStringList &filters) const;
    Q_INVOKABLE QString env(const QString &k) const { return qEnvironmentVariable(k.toUtf8()); }
    Q_INVOKABLE void inputRegion(QQuickWindow *w, const QVariantList &rects) const;
    Q_INVOKABLE void wm(const QString &method, const QVariantMap &data = {}, const QJSValue &answer = {}) const;
    Q_INVOKABLE QString iconColor(const QString &icon) const;      // the main color of an app icon
    Q_INVOKABLE void watch(const QString &dir);                    // says dirChanged when something comes or goes there
    Q_INVOKABLE void setVolume(int v);
    Q_INVOKABLE void toggleMute();
    Q_INVOKABLE void setBrightness(int v);
    Q_INVOKABLE void sound(const QString &name) const;
    Q_INVOKABLE void refreshNet();
    Q_INVOKABLE QString accentOf(const QString &wallpaper) const;  // the color a wallpaper is remembered by
    Q_INVOKABLE double lightTop(const QString &wallpaper) const;    // how bright it is behind the menu bar, 0..1
    Q_INVOKABLE QString fitAccent(const QString &color) const;      // dark enough for white text on it
    Q_INVOKABLE double zoned(int y, int mo, int d, int h, int mi, const QString &tz) const;  // that moment in another time zone, in ms
    Q_INVOKABLE QStringList fonts() const;
    Q_INVOKABLE void copy(const QString &text) const;
    Q_INVOKABLE QString fmt(const QDateTime &d, const QString &f) const;
signals:
    void tick();
    void power();
    void audio();
    void network();
    void light();
    void trash();
    void dirChanged(const QString &dir);
    void message(const QString &text);
public:
    void emitMessage(const QString &t) { emit message(t); }
private slots:
    void netChanged() { if (!m_netLater.isActive()) m_netLater.start(); }
private:
    void clock();
    void pollTrash();
    void pollPower();
    void pollAudio();
    void pollLight();
    bool m_fine = false, m_trash = false, m_hasBat = false, m_chg = false, m_mute = false;
    int m_bat = 100, m_vol = 0, m_light = 100;
    QVariantMap m_net;
    QTimer m_clock, m_slow, m_audioLater, m_netLater;
    QFileSystemWatcher m_trashWatch, m_dirs;
};
