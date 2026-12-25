#pragma once
#include <QFileSystemWatcher>
#include <QHash>
#include <QObject>
#include <QTimer>
#include <QVariant>
// Installed applications, read from the standard .desktop files (Linux, Flatpak, Android and Wine apps all use them).
class Apps : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList list READ list NOTIFY changed)
public:
    explicit Apps(QObject *parent = nullptr);
    QVariantList list() const { return m_list; }
    Q_INVOKABLE QVariantMap get(const QString &id) const { return m_byId.value(id); }
    Q_INVOKABLE QString idForWindow(const QString &appId) const;
    Q_INVOKABLE bool launch(const QString &id, const QStringList &files = {});
    // Apps that open by themselves after signing in (~/.config/autostart, the standard place)
    Q_INVOKABLE QVariantList startup() const;
    Q_INVOKABLE void setStartup(const QString &file, bool on) const;
    Q_INVOKABLE bool addStartup(const QString &id) const;
    Q_INVOKABLE void removeStartup(const QString &file) const;
    void runStartup() const;
    Q_INVOKABLE void refresh() { scan(); }   // look for new apps right now
    Q_INVOKABLE QVariantList search(const QString &q, int limit = 8) const;
signals:
    void changed();
    void launched(const QString &id);
private:
    void scan();
    static bool start(const QVariantMap &app, const QString &id, const QStringList &files);
    QVariantList m_list;
    QHash<QString, QVariantMap> m_byId;
    QHash<QString, QString> m_byClass;
    QFileSystemWatcher m_watch;
    QTimer m_later;
};
