#pragma once
#include <QHash>
#include <QObject>
#include <QSet>
#include <QSocketNotifier>
#include <QTimer>
// Game controllers. The left stick and the cross both count as arrows. Buttons have the names of an Xbox controller.
class Pad : public QObject {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY changed)
    Q_PROPERTY(QString name READ name NOTIFY changed)
public:
    explicit Pad(QObject *p = nullptr); ~Pad() override;
    int count() const { return int(m_dev.size()); } QString name() const;
    Q_INVOKABLE bool held(const QString &k) const { return m_held.contains(k); }
signals:
    void changed(); void pressed(const QString &key); void released(const QString &key);
private:
    struct Dev { QSocketNotifier *n = nullptr; QString name; QHash<int, std::pair<int, int>> range; QHash<int, QString> axis; };
    void scan(); void read(int fd); void drop(int fd); void set(const QString &k, bool on); void lean(Dev &d, int code, int value);
    QHash<int, Dev> m_dev; QHash<QString, int> m_path; QSet<QString> m_held; QTimer m_scan, m_again; QString m_last;
};
