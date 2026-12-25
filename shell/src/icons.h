#pragma once
#include <QFile>
#include <QIcon>
#include <QImageReader>
#include <QPainter>
#include <QQuickImageProvider>
#include <QSvgRenderer>
// image://icon/<name or /path>   app icons from the icon theme
class IconProvider : public QQuickImageProvider {
public:
    IconProvider() : QQuickImageProvider(QQuickImageProvider::Pixmap) {}
    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &req) override
    {
        QSize s = req.width() > 0 ? req : QSize(96, 96);
        QString n = QUrl::fromPercentEncoding(id.toUtf8());
        QIcon ic = n.startsWith('/') ? QIcon(n) : QIcon::fromTheme(n);
        if (ic.isNull() || ic.availableSizes().isEmpty() && ic.pixmap(s).isNull()) {
            for (const auto &p : {"/usr/share/pixmaps/" + n + ".png", "/usr/share/pixmaps/" + n + ".svg", "/usr/share/pixmaps/" + n}) if (QFile::exists(p)) { ic = QIcon(p); break; }
        }
        if (ic.isNull()) ic = QIcon::fromTheme("application-x-executable");
        QPixmap p = ic.pixmap(s);
        if (!p.isNull() && p.width() < s.width() && p.height() < s.height()) p = p.scaled(s, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        if (size) *size = p.size();
        return p;
    }
};
// image://sym/<name>/<rrggbb[aa]>   one-colour symbols, tinted
class SymProvider : public QQuickImageProvider {
public:
    SymProvider() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &req) override
    {
        QSize s = req.width() > 0 ? req : QSize(48, 48);
        QImage img(s, QImage::Format_ARGB32_Premultiplied);
        img.fill(Qt::transparent);
        QFile f(":/sym/" + id.section('/', 0, 0) + ".svg");
        if (f.open(QFile::ReadOnly)) {
            QByteArray d = f.readAll();
            QColor c("#" + id.section('/', 1, 1));
            d.replace("#000", c.name().toUtf8());
            QSvgRenderer r(d);
            QPainter p(&img);
            r.render(&p);
        }
        if (size) *size = s;
        return img;
    }
};
// A wallpaper is a picture file, or "#rrggbb" for a plain color, or "#rrggbb#rrggbb" for one that fades into another
inline QImage wallpaperImage(const QString &spec, int w, int h)
{
    if (spec.startsWith('#')) {
        QImage out(w, h, QImage::Format_RGB32);
        QLinearGradient g(0, 0, w * .35, h);
        g.setColorAt(0, QColor(spec.left(7))); g.setColorAt(1, QColor(spec.size() > 7 ? spec.mid(7, 7) : spec.left(7)));
        QPainter p(&out); p.fillRect(out.rect(), g); p.end();
        return out;
    }
    QImageReader rd(spec);
    rd.setAutoTransform(true);
    if (const QSize s = rd.size(); s.isValid()) rd.setScaledSize(s.scaled(w, h, Qt::KeepAspectRatioByExpanding));
    return rd.read();
}
// image://pic/<corner radius>/<width>/<height>/<path>   a picture cropped to fit, with round corners
class PicProvider : public QQuickImageProvider {
public:
    PicProvider() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &) override
    {
        const int r = id.section('/', 0, 0).toInt(), w = qBound(1, id.section('/', 1, 1).toInt(), 4096), h = qBound(1, id.section('/', 2, 2).toInt(), 4096);
        QImage in = wallpaperImage(QUrl::fromPercentEncoding(id.section('/', 3).toUtf8()), w, h), out(w, h, QImage::Format_ARGB32_Premultiplied);
        out.fill(Qt::transparent);
        if (in.isNull()) return out;
        if (in.width() < w || in.height() < h) in = in.scaled(w, h, Qt::KeepAspectRatioByExpanding, Qt::SmoothTransformation);
        QPainter p(&out);
        p.setRenderHint(QPainter::Antialiasing);
        QBrush b(in);
        b.setTransform(QTransform::fromTranslate((w - in.width()) / 2, (h - in.height()) / 2));
        p.setBrush(b); p.setPen(Qt::NoPen);
        p.drawRoundedRect(0, 0, w, h, r, r);
        if (size) *size = out.size();
        return out;
    }
};
