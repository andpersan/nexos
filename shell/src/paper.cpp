// nexos to-pdf <out.pdf> <paper> <text size> <file>: a picture or a text as pages, for printing
#include "paper.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <QPageSize>
#include <QPainter>
#include <QPdfWriter>
#include <QStringDecoder>
#include <QAbstractTextDocumentLayout>
#include <QTextDocument>
#include <QTextBlock>
#include <QTextCursor>

static QPageSize paper(const QString &n)
{
    static const QHash<QString, QPageSize::PageSizeId> m{{"Letter", QPageSize::Letter}, {"Legal", QPageSize::Legal}, {"A4", QPageSize::A4}, {"A5", QPageSize::A5}, {"A3", QPageSize::A3}, {"A6", QPageSize::A6}, {"B5", QPageSize::B5}, {"Tabloid", QPageSize::Tabloid}, {"Executive", QPageSize::Executive}, {"Env10", QPageSize::Comm10E}, {"EnvDL", QPageSize::DLE}};
    const QString b = QString(n).remove(".Borderless").remove("na_"); if (m.contains(b)) return QPageSize(m[b]);
    const auto p = b.split('x'); if (p.size() == 2 && p[0].toDouble() > 1 && p[1].toDouble() > 1) return QPageSize(QSizeF(p[0].toDouble(), p[1].toDouble()), QPageSize::Inch); return QPageSize(QPageSize::Letter);
}
int toPdf(int argc, char **argv)
{
    if (argc < 6) return 2; qputenv("QT_QPA_PLATFORM", "offscreen"); QGuiApplication g(argc, argv);
    const QString out = QString::fromLocal8Bit(argv[2]), file = QString::fromLocal8Bit(argv[5]); const QPageSize size = paper(argv[3]); const int px = qBound(6, atoi(argv[4]), 30); const QString ext = QFileInfo(file).suffix().toLower();
    QImageReader r(file); r.setAutoTransform(true); r.setDecideFormatFromContent(true); r.setAllocationLimit(2048);
    QPdfWriter w(out); w.setCreator("Nexos"); w.setTitle(QFileInfo(file).fileName()); w.setPageSize(size); w.setResolution(300);
    if (r.canRead() && ext != "txt") {
        if (ext == "svg" && r.size().width() > 0) r.setScaledSize(r.size().scaled(2400, 2400, Qt::KeepAspectRatio));
        const QImage i = r.read(); if (i.isNull()) return 1; const bool tiny = QString(argv[3]).contains("Borderless");
        w.setPageOrientation(i.width() > i.height() ? QPageLayout::Landscape : QPageLayout::Portrait); w.setPageMargins(tiny ? QMarginsF() : QMarginsF(10, 10, 10, 10), QPageLayout::Millimeter);
        QPainter p; if (!p.begin(&w)) return 1; p.setRenderHint(QPainter::SmoothPixmapTransform); const QRectF full(0, 0, w.width(), w.height());
        // photo paper is filled to the edge, other paper shows all of the picture, but small ones aren't blown up beyond 4 times
        QSizeF s = QSizeF(i.size()).scaled(full.size(), tiny ? Qt::KeepAspectRatioByExpanding : Qt::KeepAspectRatio); if (!tiny && s.width() > i.width() * 300. / 96 * 4) s = QSizeF(i.size()) * (300. / 96 * 4);
        p.setClipRect(full); p.drawImage(QRectF(QPointF((full.width() - s.width()) / 2, tiny ? (full.height() - s.height()) / 2 : 0), s), i); return p.end() ? 0 : 1;
    }
    QFile f(file); if (!f.open(QFile::ReadOnly)) return 1; const QByteArray raw = f.read(24 << 20); if (raw.left(4096).contains('\0') && !raw.startsWith("\xff\xfe") && !raw.startsWith("\xfe\xff")) return 3;   // not a text
    QStringDecoder d(QStringConverter::encodingForData(raw).value_or(QStringConverter::Utf8)); QString t = d(raw); if (d.hasError()) t = QString::fromLatin1(raw);
    w.setPageMargins(QMarginsF(18, 16, 18, 16), QPageLayout::Millimeter); const double k = 300. / 72; const bool code = ext != "txt" && ext != "md" && ext != "html" && !ext.isEmpty();
    QTextDocument doc; doc.documentLayout()->setPaintDevice(&w); QFont fn(code ? "JetBrains Mono" : "Inter"); fn.setPointSizeF(px); doc.setDefaultFont(fn); doc.setDocumentMargin(0);
    const bool rich = ext == "md" || ext == "html"; if (ext == "md") doc.setMarkdown(t); else if (rich) doc.setHtml(t); else doc.setPlainText(t.replace('\f', '\n'));
    QTextOption o; o.setWrapMode(QTextOption::WrapAtWordBoundaryOrAnywhere); o.setTabStopDistance(px * k * 2.4); if (!rich) doc.setDefaultTextOption(o);
    if (!rich) { QTextCursor c(&doc); c.select(QTextCursor::Document); QTextBlockFormat bf; bf.setLineHeight(code ? 118 : 128, QTextBlockFormat::ProportionalHeight); c.mergeBlockFormat(bf); }
    const double foot = 26 * k; doc.setPageSize(QSizeF(w.width(), w.height() - foot)); const int n = doc.pageCount(); QPainter p; if (!p.begin(&w)) return 1; QFont small("Inter"); small.setPointSizeF(8);
    for (int i = 0; i < n; i++) {
        if (i) w.newPage(); p.save(); p.translate(0, -i * doc.pageSize().height()); const QRectF c(0, i * doc.pageSize().height(), doc.pageSize().width(), doc.pageSize().height()); p.setClipRect(c); QAbstractTextDocumentLayout::PaintContext pc; pc.clip = c; pc.palette.setColor(QPalette::Text, Qt::black); doc.documentLayout()->draw(&p, pc); p.restore();
        if (n > 1) { p.setFont(small); p.setPen(QColor("#666666")); p.drawText(QRectF(0, w.height() - 14 * k, w.width(), 14 * k), Qt::AlignCenter, QString("%1 / %2").arg(i + 1).arg(n)); }
    }
    return p.end() ? 0 : 1;
}
