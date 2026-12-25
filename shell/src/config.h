#pragma once
#include <QFileSystemWatcher>
#include <QQmlPropertyMap>
#include <QTimer>
// Every Nexos setting, bindable from QML as Config.<key>, stored in ~/.config/nexos/settings.json
class Config : public QQmlPropertyMap {
    Q_OBJECT
public:
    explicit Config(QObject *parent = nullptr);
    static QString path();
    static QVariantMap defaults();
    Q_INVOKABLE void set(const QString &key, const QVariant &value);
    Q_INVOKABLE void merge(const QVariantMap &values); // several at once
    Q_INVOKABLE void apply();     // push settings into the window manager, GTK and the terminal
    Q_INVOKABLE void reset();
    QVariantMap all() const;
signals:
    void changed(const QString &key);
private:
    void load();
    void save();
    QFileSystemWatcher m_watch;
    QTimer m_applyTimer;
    QByteArray m_lastWritten;
};
int applySettings(const QVariantMap &c); // apply.cpp
