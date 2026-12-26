#pragma once
#include <QElapsedTimer>
#include <QImage>
#include <QQuickPaintedItem>
#include <QTimer>
// The drawn screen savers: flow (ribbons), stars (flying through space) and strings (lines that chase each other)
class SaverArt : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QString kind MEMBER m_kind NOTIFY changed)
    Q_PROPERTY(bool running MEMBER m_run NOTIFY changed)
    Q_PROPERTY(int fps MEMBER m_fps NOTIFY changed)
public:
    explicit SaverArt(QQuickItem *p = nullptr);
    void paint(QPainter *p) override;
signals:
    void changed();
private:
    void setup();
    QString m_kind = "flow"; bool m_run = false; int m_fps = 20; double m_t = 0;
    QTimer m_timer; QElapsedTimer m_clock; QImage m_buf;
    struct Star { float x, y, z; int c; }; QList<Star> m_stars;
    struct Pt { float x, y, dx, dy; }; QList<Pt> m_pts; QList<QList<QPointF>> m_trail;
};
