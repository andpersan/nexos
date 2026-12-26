#include "sketch.h"
#include <QImageWriter>
#include <QMouseEvent>
#include <QPainter>
#include <QPainterPath>
#include <cmath>
Sketch::Sketch(QQuickItem *p) : QQuickPaintedItem(p) { setAcceptedMouseButtons(Qt::LeftButton); setAntialiasing(true); }
void Sketch::setSource(const QString &s) { m_source = s; m_img = QImage(s).convertToFormat(QImage::Format_ARGB32_Premultiplied); m_done.clear(); m_undone.clear(); emit sourceChanged(); changed(); }
QRect Sketch::crop() const { QRect r = m_img.rect(); for (const auto &s : m_done) if (s.tool == "crop") r = QRectF(s.pts[0], s.pts.last()).normalized().toAlignedRect() & r; return r; }
void Sketch::fit() { const QRect c = crop(); if (c.isEmpty() || width() < 2) return; m_scale = qMin(1.0, qMin(width() / c.width(), height() / c.height())); m_off = QPointF((width() - c.width() * m_scale) / 2, (height() - c.height() * m_scale) / 2); }
QPointF Sketch::toImage(const QPointF &p) const { const QRect c = crop(); const QPointF q = (p - m_off) / m_scale + c.topLeft(); return {qBound(qreal(c.left()), q.x(), qreal(c.right() + 1)), qBound(qreal(c.top()), q.y(), qreal(c.bottom() + 1))}; }
void Sketch::geometryChange(const QRectF &n, const QRectF &o) { QQuickPaintedItem::geometryChange(n, o); m_dirty = true; fit(); emit drawn(); }
void Sketch::draw(QPainter *g, const Shape &s) const
{
    if (s.pts.isEmpty() || s.tool == "crop") return;
    const QPointF a = s.pts.first(), b = s.pts.last(); const QRectF box = QRectF(a, b).normalized();
    g->setBrush(Qt::NoBrush); g->setPen(QPen(s.color, s.w, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    if (s.tool == "pen" || s.tool == "marker") {
        QPainterPath p(a); // through the middle of each pair of points, so the line comes out smooth
        for (int i = 1; i < s.pts.size(); i++) p.quadTo(s.pts[i - 1], (s.pts[i - 1] + s.pts[i]) / 2);
        p.lineTo(b + QPointF(.01, 0));
        if (s.tool == "marker") { QColor c = s.color; c.setAlphaF(.38f); g->setCompositionMode(QPainter::CompositionMode_Multiply); g->setPen(QPen(c, s.w * 5, Qt::SolidLine, Qt::FlatCap, Qt::RoundJoin)); g->drawPath(p); g->setCompositionMode(QPainter::CompositionMode_SourceOver); } else g->drawPath(p);
    } else if (s.tool == "line") g->drawLine(a, b);
    else if (s.tool == "arrow") {
        const qreal ang = std::atan2(b.y() - a.y(), b.x() - a.x()), len = qMin(s.w * 5 + 6 * unit(), std::hypot(b.x() - a.x(), b.y() - a.y()) * .6);
        g->drawLine(a, b - QPointF(std::cos(ang), std::sin(ang)) * len * .6);
        QPainterPath h(b); h.lineTo(b - QPointF(std::cos(ang - .45), std::sin(ang - .45)) * len); h.lineTo(b - QPointF(std::cos(ang), std::sin(ang)) * len * .72); h.lineTo(b - QPointF(std::cos(ang + .45), std::sin(ang + .45)) * len); h.closeSubpath();
        g->setPen(QPen(s.color, s.w * .5, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin)); g->fillPath(h, s.color); g->drawPath(h);
    } else if (s.tool == "square") g->drawRoundedRect(box, 3 * unit(), 3 * unit());
    else if (s.tool == "circle") g->drawEllipse(box);
    else if (s.tool == "hide") { // big blocks, made from so few pixels that nobody can read what was there
        const QRect r = box.toAlignedRect() & m_img.rect(); if (r.width() < 2 || r.height() < 2) return; const int n = qMax(6, int(14 * unit()));
        const QImage t = m_img.copy(r).scaled(qMax(1, r.width() / n), qMax(1, r.height() / n), Qt::IgnoreAspectRatio, Qt::SmoothTransformation); g->setRenderHint(QPainter::SmoothPixmapTransform, false); g->drawImage(r, t); g->setRenderHint(QPainter::SmoothPixmapTransform);
    } else if (s.tool == "letter") { QFont f("Inter"); f.setPixelSize(qMax(8, int(s.w * 6))); f.setWeight(QFont::DemiBold); g->setFont(f); g->setPen(s.color); const QStringList l = s.text.split('\n'); for (int i = 0; i < l.size(); i++) g->drawText(a + QPointF(0, f.pixelSize() * (1 + i * 1.25)), l[i]); }
}
void Sketch::paint(QPainter *g)
{
    if (m_img.isNull()) return; const QRect c = crop(); const QSize v(qMax(1, int(c.width() * m_scale)), qMax(1, int(c.height() * m_scale)));
    const auto view = [&](QPainter &p) { p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform); p.scale(m_scale, m_scale); p.translate(-c.topLeft()); };
    if (m_dirty || m_cache.size() != v) { // the picture and everything finished; only the shape being drawn changes from here
        m_cache = QImage(v, QImage::Format_ARGB32_Premultiplied); m_cache.fill(Qt::transparent); QPainter p(&m_cache); p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
        p.drawImage(QRect(QPoint(), v), m_scale < .99 ? m_img.copy(c).scaled(v, Qt::IgnoreAspectRatio, Qt::SmoothTransformation) : m_img.copy(c)); p.end();
        QPainter q(&m_cache); view(q); for (const auto &s : m_done) draw(&q, s); m_dirty = false;
    }
    g->drawImage(m_off, m_cache);
    if (!m_busy) return;
    g->save(); g->translate(m_off); g->setClipRect(QRect(QPoint(), v));
    if (m_now.tool == "crop") { const QRectF b(m_now.pts[0], m_now.pts.last()); const QRectF r((b.normalized().topLeft() - c.topLeft()) * m_scale, b.normalized().size() * m_scale); QPainterPath o; o.addRect(QRectF(QPointF(), v)); o.addRect(r); g->fillPath(o, QColor(0, 0, 0, 130)); g->setPen(QPen(Qt::white, 1.5)); g->drawRect(r); }
    else { view(*g); draw(g, m_now); }
    g->restore();
}
void Sketch::mousePressEvent(QMouseEvent *e)
{
    if (m_img.isNull()) return; const QPointF p = toImage(e->position());
    if (m_tool == "letter") { emit wantText(e->position().x(), e->position().y()); return; }
    m_now = {m_tool, m_color, m_thick * 1.6 * unit(), {p, p}, {}}; m_busy = true; update();
}
void Sketch::mouseMoveEvent(QMouseEvent *e)
{
    if (!m_busy) return; QPointF p = toImage(e->position());
    if (m_now.tool == "pen" || m_now.tool == "marker") { if (QLineF(m_now.pts.last(), p).length() > 1.5 / m_scale) m_now.pts << p; }
    else { if (e->modifiers() & Qt::ShiftModifier && (m_now.tool == "square" || m_now.tool == "circle")) { const QPointF d = p - m_now.pts[0]; const qreal n = qMax(qAbs(d.x()), qAbs(d.y())); p = m_now.pts[0] + QPointF(d.x() < 0 ? -n : n, d.y() < 0 ? -n : n); } m_now.pts[1] = p; }
    update();
}
void Sketch::mouseReleaseEvent(QMouseEvent *)
{
    if (!m_busy) return; m_busy = false; const QSizeF d = QRectF(m_now.pts[0], m_now.pts.last()).normalized().size();
    const bool free = m_now.tool == "pen" || m_now.tool == "marker"; if (!free && (m_now.tool == "crop" ? d.width() < 12 || d.height() < 12 : d.width() + d.height() < 4)) { update(); return; }
    m_done << m_now; m_undone.clear(); changed();
}
void Sketch::write(qreal x, qreal y, const QString &t) { if (t.trimmed().isEmpty()) return; m_done << Shape{"letter", m_color, m_thick * 1.9 * unit() + 1.5 * unit(), {toImage({x, y})}, t}; m_undone.clear(); changed(); }
void Sketch::undo() { if (!m_done.isEmpty()) { m_undone << m_done.takeLast(); changed(); } }
void Sketch::redo() { if (!m_undone.isEmpty()) { m_done << m_undone.takeLast(); changed(); } }
bool Sketch::save(const QString &path)
{
    if (m_img.isNull()) return false; QImage o = m_img.copy(); { QPainter p(&o); p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform); for (const auto &s : m_done) draw(&p, s); }
    return QImageWriter(path).write(o.copy(crop()));
}
