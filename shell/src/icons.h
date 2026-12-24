#pragma once
#include <QFile>
#include <QIcon>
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
