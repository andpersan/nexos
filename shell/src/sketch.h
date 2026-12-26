#pragma once
#include <QImage>
#include <QQuickPaintedItem>
#include <QVariant>
// A picture you can draw on: for marking up screenshots. Everything is kept as shapes until it's saved, so it can be undone.
class Sketch : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QString tool MEMBER m_tool NOTIFY toolChanged)      // pen, marker, line, arrow, square, circle, letter, hide, crop
    Q_PROPERTY(QColor color MEMBER m_color NOTIFY toolChanged)
    Q_PROPERTY(qreal thick MEMBER m_thick NOTIFY toolChanged)      // 1..3
    Q_PROPERTY(bool canUndo READ canUndo NOTIFY drawn)
    Q_PROPERTY(bool canRedo READ canRedo NOTIFY drawn)
    Q_PROPERTY(QSize size READ picture NOTIFY drawn)
    Q_PROPERTY(qreal zoom READ zoom NOTIFY drawn)
public:
    explicit Sketch(QQuickItem *p = nullptr);
    QString source() const { return m_source; }
    void setSource(const QString &s);
    bool canUndo() const { return !m_done.isEmpty(); }
    bool canRedo() const { return !m_undone.isEmpty(); }
    QSize picture() const { return crop().size(); }
    qreal zoom() const { return m_scale; }
    void paint(QPainter *g) override;
    Q_INVOKABLE void undo();
    Q_INVOKABLE void redo();
    Q_INVOKABLE void write(qreal x, qreal y, const QString &text);   // where the letter tool was clicked
    Q_INVOKABLE bool save(const QString &path);
signals:
    void sourceChanged();
    void toolChanged();
    void drawn();
    void wantText(qreal x, qreal y);
protected:
    void mousePressEvent(QMouseEvent *e) override;
    void mouseMoveEvent(QMouseEvent *e) override;
    void mouseReleaseEvent(QMouseEvent *e) override;
    void geometryChange(const QRectF &n, const QRectF &o) override;
private:
    struct Shape { QString tool; QColor color; qreal w = 3; QList<QPointF> pts; QString text; };
    QRect crop() const;
    qreal unit() const { return qMax(1.0, qMax(m_img.width(), m_img.height()) / 1000.0); }
    QPointF toImage(const QPointF &p) const;
    void fit();
    void draw(QPainter *g, const Shape &s) const;
    void changed() { m_dirty = true; fit(); emit drawn(); update(); }
    QString m_source, m_tool = "pen";
    QColor m_color = QColor("#EB4D4B");
    qreal m_thick = 2, m_scale = 1;
    QPointF m_off;
    QImage m_img, m_cache;
    bool m_dirty = true, m_busy = false;
    QList<Shape> m_done, m_undone;
    Shape m_now;
};
