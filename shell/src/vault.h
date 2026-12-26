#pragma once
#include <QByteArray>
#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <functional>
// Keeps passwords in one file that only opens with your master password: Argon2id makes the key, XSalsa20-Poly1305 locks the contents (libsodium).
class Vault : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool exists READ exists NOTIFY changed)
    Q_PROPERTY(bool open READ open NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QVariantList items READ items NOTIFY changed)
public:
    explicit Vault(QObject *p = nullptr);
    ~Vault() override;
    static QString path();
    bool exists() const;
    bool open() const { return !m_key.isEmpty(); }
    bool busy() const { return m_busy; }
    QVariantList items() const { return m_items; }
    Q_INVOKABLE void unlock(const QString &master);            // answers with opened()
    Q_INVOKABLE void create(const QString &master);            // also changes the master password while it's open
    Q_INVOKABLE void lock();
    Q_INVOKABLE bool put(const QVariantMap &item);
    Q_INVOKABLE bool remove(const QString &id);
    Q_INVOKABLE QString make(int length, bool digits, bool signs) const;
    Q_INVOKABLE QString phrase(int words) const;
    Q_INVOKABLE int strength(const QString &pass) const;       // 0 (terrible) to 4 (great)
    Q_INVOKABLE QVariantMap code(const QString &secret) const; // { code, left } of a two-step login
    Q_INVOKABLE void copy(const QString &text);                // not remembered by the clipboard history, and gone after a while
    Q_INVOKABLE QVariantMap bring(const QString &csv);         // { added, same } from a file made by a browser or another password app
    Q_INVOKABLE bool take(const QString &csv) const;           // writes everything into a readable file
signals:
    void changed();
    void opened(bool ok);
    void cleared();
private:
    void derive(const QString &master, const QByteArray &salt, quint64 ops, quint64 mem, std::function<void(QByteArray)> then);
    bool save();
    QByteArray m_key, m_salt, m_copied; quint64 m_ops = 0, m_mem = 0; QVariantList m_items; bool m_busy = false; QTimer m_wipe;
};
