#pragma once
#include <QPainter>
#include <QPainterPath>
#include <QQuickPaintedItem>
#include <cmath>
// The dark sheet with a growing round opening from the startup animation, for computers where the processor draws everything
class Iris : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(qreal hole MEMBER m_hole WRITE setHole NOTIFY changed)
signals:
    void changed();
public:
    explicit Iris(QQuickItem *p = nullptr) : QQuickPaintedItem(p) {}
    void setHole(qreal h) { if (h != m_hole) { m_hole = h; emit changed(); update(); } }
    void paint(QPainter *g) override
    {
        const qreal W = width(), H = height(), diag = std::hypot(W, H), d = m_hole * diag * 1.06;
        const QPointF c(W / 2, H / 2);
        const QColor dark(0x0a, 0x10, 0x20);
        if (m_hole <= 0) { g->fillRect(QRectF(0, 0, W, H), dark); return; }
        g->setRenderHint(QPainter::Antialiasing);
        QPainterPath sheet;
        sheet.addRect(0, 0, W, H); sheet.addEllipse(c, d / 2, d / 2);
        g->fillPath(sheet, dark);
        if (m_hole <= 0.01) return;
        const struct { QColor c; qreal lag, w; } rings[] = {{QColor(0x5c, 0xf2, 0xc8), 0, 5}, {QColor(0x38, 0xa8, 0xff), .06, 4}, {QColor(0x7a, 0x6b, 0xff), .125, 3}};
        g->setOpacity(.85 * (1 - m_hole)); g->setBrush(Qt::NoBrush);
        for (const auto &r : rings) {
            const qreal pen = r.w + 9 * m_hole, rad = (d - r.lag * diag * qMin(1.0, m_hole * 3)) / 2 - pen / 2;
            if (rad > 1) { g->setPen(QPen(r.c, pen)); g->drawEllipse(c, rad, rad); }
        }
    }
private:
    qreal m_hole = 0;
};
// A small live line chart. One or two series share one scale.
class Graph : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QVariantList values MEMBER m_a WRITE setA NOTIFY changed)
    Q_PROPERTY(QVariantList values2 MEMBER m_b WRITE setB NOTIFY changed)
    Q_PROPERTY(qreal max MEMBER m_max WRITE setMax NOTIFY changed)
    Q_PROPERTY(int points MEMBER m_n NOTIFY changed)
    Q_PROPERTY(QColor color MEMBER m_ca WRITE setCa NOTIFY changed)
    Q_PROPERTY(QColor color2 MEMBER m_cb NOTIFY changed)
    Q_PROPERTY(QColor grid MEMBER m_grid NOTIFY changed)
    Q_PROPERTY(int rows MEMBER m_rows NOTIFY changed)
    Q_PROPERTY(qreal line MEMBER m_line NOTIFY changed)
signals:
    void changed();
public:
    explicit Graph(QQuickItem *p = nullptr) : QQuickPaintedItem(p) { setAntialiasing(true); }
    void setA(const QVariantList &v) { m_a = v; emit changed(); update(); }
    void setB(const QVariantList &v) { m_b = v; emit changed(); update(); }
    void setMax(qreal v) { m_max = v; emit changed(); update(); }
    void setCa(const QColor &c) { m_ca = c; emit changed(); update(); }
    void paint(QPainter *g) override
    {
        const qreal W = width(), H = height();
        g->setRenderHint(QPainter::Antialiasing, false);
        if (m_grid.alpha() > 0 && m_rows > 0) { g->setPen(QPen(m_grid, 1)); for (int i = 0; i <= m_rows; i++) { const qreal y = qRound(i * (H - 1) / m_rows) + .5; g->drawLine(QPointF(0, y), QPointF(W, y)); } }
        g->setRenderHint(QPainter::Antialiasing);
        series(g, m_b, m_cb); series(g, m_a, m_ca);
    }
private:
    void series(QPainter *g, const QVariantList &v, const QColor &c)
    {
        if (v.size() < 2 || m_max <= 0) return;
        const qreal W = width(), H = height(), pad = m_line / 2 + .5, step = W / qMax(1, m_n - 1);
        QPainterPath p;
        const int from = qMax(0, int(v.size()) - m_n);
        for (int i = from; i < v.size(); i++) {
            const QPointF q(W - (v.size() - 1 - i) * step, H - pad - qBound(0.0, v[i].toDouble() / m_max, 1.0) * (H - 2 * pad));
            i == from ? p.moveTo(q) : p.lineTo(q);
        }
        QPainterPath f = p;
        f.lineTo(W, H); f.lineTo(p.elementAt(0).x, H); f.closeSubpath();
        QColor wash = c; wash.setAlphaF(.13f);
        g->fillPath(f, wash);
        g->setBrush(Qt::NoBrush);
        g->strokePath(p, QPen(c, m_line, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    }
    QVariantList m_a, m_b;
    qreal m_max = 1, m_line = 2;
    int m_n = 60, m_rows = 0;
    QColor m_ca = Qt::blue, m_cb = Qt::gray, m_grid = Qt::transparent;
};
