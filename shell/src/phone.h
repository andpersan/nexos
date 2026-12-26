#pragma once
#include <QLocalSocket>
#include <QObject>
#include <QTimer>
#include <QVariant>
// "nexos phone-link": keeps the link to your phone, so calls and texts go through your own number. It has no windows of its own.
int runPhoneLink(int argc, char **argv);
// What the desktop, the Phone app and Settings see of it
class Phone : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool on READ on WRITE setOn NOTIFY onChanged)             // keep the helper running
    Q_PROPERTY(QVariantMap state READ state NOTIFY changed)              // see Link::state()
    Q_PROPERTY(bool linked READ linked NOTIFY changed)
    Q_PROPERTY(QString calls READ calls NOTIFY changed)                  // "" none, "dial" the phone does the talking, "bt" right here
    Q_PROPERTY(bool texts READ texts NOTIFY changed)
    Q_PROPERTY(QVariantMap call READ call NOTIFY changed)                // { state: ringing|dialing|active|held, name, n, since, here }
    Q_PROPERTY(QVariantList threads READ threads NOTIFY threadsChanged)
    Q_PROPERTY(QVariantList contacts READ contacts NOTIFY contactsChanged)
    Q_PROPERTY(QVariantList recent READ recent NOTIFY recentChanged)
    Q_PROPERTY(int unread READ unread NOTIFY threadsChanged)
public:
    explicit Phone(QObject *parent = nullptr);
    bool on() const { return m_on; }
    void setOn(bool v);
    QVariantMap state() const { return m_state; }
    bool linked() const { return m_state["linked"].toBool(); }
    QString calls() const { return m_state["calls"].toString(); }
    bool texts() const { return m_state["texts"].toBool(); }
    QVariantMap call() const { return m_state["call"].toMap(); }
    QVariantList threads() const { return m_threads; }
    QVariantList contacts() const { return m_contacts; }
    QVariantList recent() const { return m_recent; }
    int unread() const { int n = 0; for (const auto &t : m_threads) n += t.toMap()["unread"].toInt(); return n; }
    Q_INVOKABLE void send(const QVariantMap &command);
    Q_INVOKABLE void dial(const QString &n, const QString &name = {}) { send({{"c", "dial"}, {"n", n}, {"name", name}}); }
    Q_INVOKABLE void text(const QString &n, const QString &body) { send({{"c", "text"}, {"n", n}, {"b", body}}); }
    Q_INVOKABLE void answer() { send({{"c", "answer"}}); }
    Q_INVOKABLE void hangup() { send({{"c", "hangup"}}); }
    Q_INVOKABLE void seen(const QString &id) { send({{"c", "seen"}, {"id", id}}); }
    Q_INVOKABLE void open(const QString &id) { send({{"c", "open"}, {"id", id}}); }
signals:
    void onChanged();
    void changed();
    void threadsChanged();
    void contactsChanged();
    void recentChanged();
    void event(const QVariantMap &e);   // thread, text, note
private:
    void attach();
    bool m_on = false;
    QLocalSocket m_s;
    QTimer m_again;
    int m_tries = 0;
    QByteArray m_buf;
    QList<QByteArray> m_wait;
    QVariantMap m_state;
    QVariantList m_threads, m_contacts, m_recent;
};
