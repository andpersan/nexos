#pragma once
#include <QElapsedTimer>
#include <QFile>
#include <QObject>
#include <QProcess>
#include <QTimer>
#include <QVariantList>
// Records from the microphone, plays recordings from any point, and knows what their waves look like
class Memo : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool recording READ recording NOTIFY changed)
    Q_PROPERTY(bool paused READ paused NOTIFY changed)
    Q_PROPERTY(bool playing READ playing NOTIFY changed)
    Q_PROPERTY(bool saving READ saving NOTIFY changed)
    Q_PROPERTY(double seconds READ seconds NOTIFY moved)       // of what's being recorded
    Q_PROPERTY(double at READ at NOTIFY moved)                 // where playing is
public:
    explicit Memo(QObject *p = nullptr);
    ~Memo() override;
    bool recording() const { return m_mic || m_paused; }
    bool paused() const { return m_paused; }
    bool playing() const { return m_out; }
    bool saving() const { return m_save; }
    double seconds() const { return m_bytes / 88200.0; }
    double at() const { return m_from + (m_out ? m_clock.elapsed() / 1000.0 : 0); }
    Q_INVOKABLE void record();
    Q_INVOKABLE void pause(bool on);
    Q_INVOKABLE void finish(const QString &path);              // "" throws it away
    Q_INVOKABLE void play(const QString &path, double from);
    Q_INVOKABLE void stop();
    Q_INVOKABLE void look(const QString &path, int bars);
    Q_INVOKABLE void cut(const QString &path, double from, double to, const QString &out);
signals:
    void changed();
    void moved();
    void level(double v);                                      // 0..1, about 20 times a second
    void trouble(const QString &why);                          // "microphone"
    void saved(const QString &path, bool ok);
    void looked(const QString &path, double seconds, const QVariantList &bars);
private:
    void openMic();
    QProcess *m_mic = nullptr, *m_out = nullptr, *m_src = nullptr, *m_save = nullptr; QFile m_raw; QTimer m_tick; QElapsedTimer m_clock;
    qint64 m_bytes = 0; double m_from = 0; bool m_paused = false; QByteArray m_left;
};
