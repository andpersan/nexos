#pragma once
#include <QDBusContext>
#include <QObject>
#include <QVariant>
class Notifs : public QObject, protected QDBusContext {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.Notifications")
public:
    explicit Notifs(QObject *parent = nullptr);
public slots:
    Q_SCRIPTABLE QStringList GetCapabilities() { return {"body", "actions", "body-markup", "icon-static", "persistence"}; }
    Q_SCRIPTABLE uint Notify(const QString &app, uint replaces, const QString &icon, const QString &summary, const QString &body, const QStringList &actions, const QVariantMap &hints, int timeout);
    Q_SCRIPTABLE void CloseNotification(uint id);
    Q_SCRIPTABLE QString GetServerInformation(QString &vendor, QString &version, QString &spec);
signals:
    Q_SCRIPTABLE void NotificationClosed(uint id, uint reason);
    Q_SCRIPTABLE void ActionInvoked(uint id, const QString &key);
    void posted(const QVariantMap &n);
    void withdrawn(uint id);
    void chosen(uint id, const QString &key);
public:
    Q_INVOKABLE void invoke(uint id, const QString &key) { emit ActionInvoked(id, key); emit chosen(id, key); emit NotificationClosed(id, 2); }
    Q_INVOKABLE void dismiss(uint id) { emit NotificationClosed(id, 2); }
private:
    uint m_next = 1;
};
