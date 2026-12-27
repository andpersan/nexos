#pragma once
#include <QHash>
#include <QMutex>
#include <QObject>
#include <QProcess>
#include <QTimer>
#include <map>
// Sound effects and little tunes for App Maker games, made from plain waves. One stream for all of them.
class Beep : public QObject {
    Q_OBJECT
public:
    explicit Beep(QObject *p = nullptr); ~Beep() override;
    static QStringList names(), tunes();
    void play(const QString &name); void tune(const QString &name); void hush(); bool on = true;
private:
    struct Hit { const QVector<float> *s; int at; };
    void start(); void feed(); static QVector<float> make(const QString &n); static QVector<float> song(const QString &n);
    QProcess *m_out = nullptr; QTimer m_t; std::map<QString, QVector<float>> m_s; QList<Hit> m_now; const QVector<float> *m_song = nullptr; int m_at = 0; qint64 m_sent = 0; class QElapsedTimer *m_clock; int m_idle = 0;
};
