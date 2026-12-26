#pragma once
#include <QObject>
#include <QProcess>
#include <QTimer>
#include <QVariant>
// "nexos voice": the ears and the voice of Nesu. Runs by itself, only while it is needed, and nothing it hears leaves the computer.
int runVoice(int argc, char **argv);
// The desktop's side of it: starts that process and talks to it
class Voice : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool installed READ installed NOTIFY changed)
    Q_PROPERTY(bool running READ running NOTIFY changed)
    Q_PROPERTY(bool ready READ ready NOTIFY changed)
public:
    explicit Voice(QObject *parent = nullptr);
    ~Voice() override;
    static QString dir();
    bool installed() const;
    bool running() const { return m_p != nullptr; }
    bool ready() const { return m_ready; }
    Q_INVOKABLE void start(const QVariantMap &options);
    Q_INVOKABLE void stop();
    Q_INVOKABLE void send(const QString &command);
    Q_INVOKABLE void check() { emit changed(); }
signals:
    void changed();
    void event(const QVariantMap &e);
private:
    QProcess *m_p = nullptr;
    bool m_ready = false;
    QStringList m_wait;
};
