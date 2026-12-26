#pragma once
#include <QImage>
#include <QMutex>
#include <QProcess>
#include <QQuickPaintedItem>
#include <QThread>
#include <atomic>
// Reads pictures from a webcam (V4L2)
class CamThread : public QThread {
    Q_OBJECT
public:
    CamThread(const QString &dev, QObject *p) : QThread(p), m_dev(dev) {}
    void end() { m_end = true; }
    std::atomic<bool> busy{false};      // the last picture hasn't been used yet: skip decoding
signals:
    void frame(const QImage &i);
    void failed(const QString &why);
protected:
    void run() override;
private:
    QString m_dev; std::atomic<bool> m_end{false};
};
// The live picture, with an effect on it
class Camera : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)
    Q_PROPERTY(QString device READ device WRITE setDevice NOTIFY devicesChanged)
    Q_PROPERTY(QString effect MEMBER m_effect NOTIFY changed)
    Q_PROPERTY(bool mirrored MEMBER m_flip NOTIFY changed)
    Q_PROPERTY(bool wall MEMBER m_wall NOTIFY changed)               // shows all effects at once
    Q_PROPERTY(bool live READ live NOTIFY changed)
    Q_PROPERTY(bool filming READ filming NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)
public:
    explicit Camera(QQuickItem *p = nullptr);
    ~Camera() override;
    void paint(QPainter *p) override;
    QVariantList devices() const { return m_devs; }
    QString device() const { return m_dev; }
    void setDevice(const QString &d);
    bool live() const { return !m_raw.isNull(); }
    bool filming() const { return m_film; }
    QString error() const { return m_error; }
    Q_INVOKABLE void refresh();
    Q_INVOKABLE bool snap(const QString &path);
    Q_INVOKABLE bool film(const QString &path, bool sound);
    Q_INVOKABLE void endFilm();
    Q_INVOKABLE QStringList effects() const;
    static QImage apply(const QImage &in, const QString &fx);
signals:
    void changed();
    void devicesChanged();
    void filmed(const QString &path, bool ok);
private:
    void take(const QImage &i);
    QVariantList m_devs; QString m_dev, m_effect = "none", m_error, m_path; bool m_flip = true, m_wall = false;
    CamThread *m_cam = nullptr; QImage m_raw, m_now; QProcess *m_film = nullptr; QSize m_filmSize;
};
