#include "saver.h"
#include <QPainter>
#include <QPainterPath>
#include <QRandomGenerator>
#include <cmath>
static double rnd(double a, double b) { return a + (b - a) * QRandomGenerator::global()->generateDouble(); }
SaverArt::SaverArt(QQuickItem *p) : QQuickPaintedItem(p)
{
    m_t = rnd(0, 400);
    connect(&m_timer, &QTimer::timeout, this, [this] { m_t += qMin<qint64>(200, m_clock.restart()) / 1000.0; update(); });
    connect(this, &SaverArt::changed, this, &SaverArt::setup);
}
void SaverArt::setup()
{
    m_stars.clear(); m_pts.clear(); m_trail.clear();
    if (m_run) { m_clock.start(); m_timer.start(1000 / qBound(5, m_fps, 60)); } else m_timer.stop();
    update();
}
void SaverArt::paint(QPainter *p)
{
    const int W = int(width()), H = int(height()); if (W < 2 || H < 2) return;
    if (m_kind == "stars") {
        p->fillRect(0, 0, W, H, QColor("#04060E"));
        if (m_stars.isEmpty()) for (int i = 0; i < 260; i++) m_stars << Star{float(rnd(-1, 1)), float(rnd(-1, 1)), float(rnd(.03, 1)), int(rnd(0, 5))};
        static const QColor C[5] = {QColor("#FFFFFF"), QColor("#CFE0FF"), QColor("#9FD8FF"), QColor("#FFE3C2"), QColor("#D8C8FF")};
        const float step = m_run ? .16f / qMax(5, m_fps) : 0, u = qMin(W, 1400) / 1400.f; p->setRenderHint(QPainter::Antialiasing); p->setPen(Qt::NoPen);
        for (auto &s : m_stars) {
            const float z0 = s.z; s.z -= step; if (s.z < .03f) { s = {float(rnd(-1, 1)), float(rnd(-1, 1)), 1, int(rnd(0, 5))}; continue; }
            const float x = W / 2.f + s.x / s.z * W * .32f, y = H / 2.f + s.y / s.z * W * .32f; if (x < -40 || y < -40 || x > W + 40 || y > H + 40) { s.z = 0; continue; }
            const float a = qBound(0.f, (1 - s.z) * 1.7f, 1.f), r = qMax(.5f, (1.15f - s.z) * 2.6f * u); QColor c = C[s.c]; c.setAlphaF(a);
            if (s.z < .22f && step > 0) { const float x0 = W / 2.f + s.x / z0 * W * .32f, y0 = H / 2.f + s.y / z0 * W * .32f; p->setPen(QPen(c, r * 1.5, Qt::SolidLine, Qt::RoundCap)); p->drawLine(QPointF(x0, y0), QPointF(x, y)); p->setPen(Qt::NoPen); }
            else { p->setBrush(c); p->drawEllipse(QPointF(x, y), r, r); }
        }
        return;
    }
    if (m_kind == "strings") {
        p->fillRect(0, 0, W, H, QColor("#060810"));
        if (m_pts.isEmpty()) for (int i = 0; i < 8; i++) m_pts << Pt{float(rnd(.1, .9)), float(rnd(.1, .9)), float(rnd(.05, .12) * (i % 2 ? 1 : -1)), float(rnd(.05, .12) * (i % 3 ? 1 : -1))};
        if (m_run || m_trail.isEmpty()) for (int k = m_trail.isEmpty() ? 44 : 1; k > 0; k--) {
            QList<QPointF> now; for (auto &a : m_pts) { const float s = 1.4f / qMax(5, m_fps); a.x += a.dx * s; a.y += a.dy * s; if (a.x < 0 || a.x > 1) { a.dx = -a.dx; a.x = qBound(0.f, a.x, 1.f); } if (a.y < 0 || a.y > 1) { a.dy = -a.dy; a.y = qBound(0.f, a.y, 1.f); } now << QPointF(a.x, a.y); }
            m_trail.prepend(now); if (m_trail.size() > 44) m_trail.removeLast();
        }
        p->setRenderHint(QPainter::Antialiasing);
        for (int i = m_trail.size() - 1; i >= 0; i -= 2) for (int g = 0; g < 2; g++) {
            QPainterPath q; const auto &t = m_trail[i]; auto P = [&](int k) { return QPointF(t[g * 4 + k].x() * W, t[g * 4 + k].y() * H); }; q.moveTo(P(0)); q.cubicTo(P(1), P(2), P(3));
            QColor c = QColor::fromHslF(std::fmod(m_t * .012 + g * .33 + i * .0035, 1.0), .85, .66); c.setAlphaF(.95 * std::pow(1 - i / double(m_trail.size()), 1.4)); p->setPen(QPen(c, i < 2 ? 3 : 1.6, Qt::SolidLine, Qt::RoundCap)); p->drawPath(q);
        }
        return;
    }
    // flow: drawn at a part of the size and stretched. The shapes are soft, so nobody can tell, and it's a lot less work.
    const double k = W > 700 ? .5 : 1; const int w = qMax(2, int(W * k)), h = qMax(2, int(H * k));
    if (m_buf.size() != QSize(w, h)) m_buf = QImage(w, h, QImage::Format_RGB32);
    QPainter q(&m_buf); q.setRenderHint(QPainter::Antialiasing); q.setPen(Qt::NoPen);
    QLinearGradient sky(0, 0, w * .3, h); sky.setColorAt(0, QColor("#060A18")); sky.setColorAt(1, QColor("#12305C")); q.fillRect(m_buf.rect(), sky);
    static const char *C[7][3] = {{"#3FC7B4", "#146A7C", "#07182F"}, {"#4B93F2", "#2149A8", "#0B1538"}, {"#F08A86", "#7A3572", "#1A0F36"}, {"#8387FF", "#3B37A0", "#0F0D30"}, {"#46D6C2", "#177C93", "#081C36"}, {"#5AA8FF", "#2A57C4", "#0C1840"}, {"#FFB07C", "#B04A78", "#241040"}};
    for (int i = 0; i < 7; i++) {
        const double b = .24 + .72 * i / 6., t = m_t * (.055 + .008 * i), a1 = .055 + .02 * ((i * 5) % 4), a2 = .022 + .008 * (i % 3); QPolygonF g; double top = 1;
        for (int x = 0; x <= w + 6; x += 6) { const double u = double(x) / w, y = b + a1 * std::sin(u * 3.1 + t * 2.1 + i * 1.7) + a2 * std::sin(u * 7.1 - t * 3.3 + i * 2.9) - .13 * (u - .5) * (i % 2 ? 1 : -1) + .02 * std::sin(t * 1.7 + i); g << QPointF(x, y * h); top = qMin(top, y); }
        g << QPointF(w + 6, h + 2) << QPointF(-2, h + 2);
        QLinearGradient c(0, top * h, w * .06, (top + .42) * h); c.setColorAt(0, QColor(C[i][0])); c.setColorAt(.34, QColor(C[i][1])); c.setColorAt(1, QColor(C[i][2])); q.setBrush(c); q.drawPolygon(g);
    }
    q.end(); p->setRenderHint(QPainter::SmoothPixmapTransform, k < 1); p->drawImage(QRectF(0, 0, W, H), m_buf);
}
