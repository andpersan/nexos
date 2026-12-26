#pragma once
#include <QDir>
#include <QFile>
#include <QIcon>
#include <QImageReader>
#include <QPainter>
#include <QQuickImageProvider>
#include <QSvgRenderer>
#include <QTime>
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
inline QImage scaledPicture(const QString &file, int w, int h)
{
    QImageReader rd(file);
    rd.setAutoTransform(true);
    if (const QSize s = rd.size(); s.isValid()) rd.setScaledSize(s.scaled(w, h, Qt::KeepAspectRatioByExpanding));
    return rd.read();
}
// "living:Lake" is a folder of pictures, each named after the time of day it belongs to. Neighbours blend into each other.
// "living:Lake@1430" asks for a certain time instead of now.
inline QImage livingImage(QString n, int w, int h)
{
    const auto mins = [](const QString &t) { return t.left(2).toInt() * 60 + t.mid(2, 2).toInt(); };
    const QTime now = QTime::currentTime(); int at = now.hour() * 60 + now.minute();
    if (const int i = n.indexOf('@'); i >= 0) { if (n.size() >= i + 5) at = mins(n.mid(i + 1)); n = n.left(i); }
    const QString dir = "/usr/share/backgrounds/nexos/living/" + n.remove('/') + "/"; const QStringList l = QDir(dir).entryList({"*.jpg"}, QDir::Files, QDir::Name);
    if (l.isEmpty()) return {};
    int i = l.size() - 1; for (int k = 0; k < l.size(); k++) if (mins(l[k]) <= at) i = k; else break;
    if (at < mins(l[0])) i = l.size() - 1;
    const int j = (i + 1) % l.size(); const double span = (mins(l[j]) - mins(l[i]) + 1440) % 1440, f = qBound(0., ((at - mins(l[i]) + 1440) % 1440 / qMax(1., span) - .4) / .6, 1.);
    QImage a = scaledPicture(dir + l[i], w, h).convertToFormat(QImage::Format_RGB32);
    if (f > .01 && !a.isNull()) { QPainter p(&a); p.setOpacity(f); p.drawImage(0, 0, scaledPicture(dir + l[j], w, h)); }
    return a;
}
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
    if (spec.startsWith("living:")) return livingImage(spec.mid(7), w, h);
    return scaledPicture(spec, w, h);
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
