#include "keep.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QSaveFile>
#include <QTextBlock>
#include <QTextCursor>
#include <QTextList>
#include <QUrl>
WatchFile::WatchFile(QObject *p) : QObject(p)
{
    m_soon.setSingleShot(true); m_soon.setInterval(60);
    connect(&m_soon, &QTimer::timeout, this, &WatchFile::load);
    connect(&m_watch, &QFileSystemWatcher::fileChanged, &m_soon, qOverload<>(&QTimer::start));
    connect(&m_watch, &QFileSystemWatcher::directoryChanged, &m_soon, qOverload<>(&QTimer::start));
}
void WatchFile::setPath(const QString &p)
{
    if (p == m_path) return;
    if (const auto l = m_watch.files() + m_watch.directories(); !l.isEmpty()) m_watch.removePaths(l);
    m_path = p; m_text.clear(); emit moved(); if (p.isEmpty()) return;
    QDir().mkpath(QFileInfo(p).path()); load();
}
void WatchFile::load()
{
    QFile f(m_path); const bool there = f.open(QFile::ReadOnly); const QString t = there ? QString::fromUtf8(f.readAll()) : m_text;
    // the folder is only watched while the file doesn't exist yet
    const QString dir = QFileInfo(m_path).path();
    if (there) { if (!m_watch.files().contains(m_path)) m_watch.addPath(m_path); if (m_watch.directories().contains(dir)) m_watch.removePath(dir); } else if (!m_watch.directories().contains(dir)) m_watch.addPath(dir);
    if (t != m_text) { m_text = t; emit changed(); }
}
bool WatchFile::write(const QString &t)
{
    if (t == m_text && QFile::exists(m_path)) return true;
    QSaveFile f(m_path); if (!f.open(QFile::WriteOnly)) return false;
    f.write(t.toUtf8()); if (!f.commit()) return false;
    m_text = t; m_soon.start(); emit changed(); return true;
}
void NoteTool::setDocument(QQuickTextDocument *d)
{
    if (d == m_doc) return;
    if (doc()) doc()->disconnect(this);
    m_doc = d; if (doc()) connect(doc(), &QTextDocument::contentsChange, this, &NoteTool::typed); emit changed();
}
void NoteTool::dress(const QTextBlock &b, int lv) // makes a line look like the title or heading it is
{
    QTextCharFormat cf; cf.setFontWeight(lv ? QFont::Bold : QFont::Normal); cf.setProperty(QTextFormat::FontSizeAdjustment, lv == 1 ? 3 : lv == 2 ? 1 : 0);
    QTextCursor q(b); q.movePosition(QTextCursor::EndOfBlock, QTextCursor::KeepAnchor); q.mergeCharFormat(cf); q.mergeBlockCharFormat(cf);
}
void NoteTool::typed(int pos, int, int added)
{
    if (m_quiet || m_busy || added < 1 || added > 400) return;
    QMetaObject::invokeMethod(this, [this, pos, added] {
        auto *d = doc(); if (!d || m_quiet) return; m_busy = true;
        QTextBlock b = d->findBlock(pos); const QTextBlock n = d->findBlock(pos + added); QTextCursor c(d); c.joinPreviousEditBlock();
        if (n.isValid() && n != b && n.length() <= 1 && b.blockFormat().headingLevel() > 0 && n.blockFormat().headingLevel() > 0) { QTextBlockFormat f; f.setHeadingLevel(0); f.setTopMargin(0); QTextCursor(n).mergeBlockFormat(f); dress(n, 0); } // after a title comes ordinary text
        for (; b.isValid() && b.position() <= pos + added; b = b.next()) if (const int lv = b.blockFormat().headingLevel(); lv > 0 && b.length() > 1) for (auto it = b.begin(); !it.atEnd(); ++it) if (it.fragment().charFormat().property(QTextFormat::FontSizeAdjustment).toInt() != (lv == 1 ? 3 : 1)) { dress(b, lv); break; }
        c.endEditBlock(); m_busy = false; emit changed();
    }, Qt::QueuedConnection);
}
void NoteTool::style(const QString &k, int a, int b)
{
    auto *d = doc(); if (!d) return; if (a > b) std::swap(a, b);
    QTextCursor c(d); c.beginEditBlock(); c.setPosition(a); c.setPosition(b, QTextCursor::KeepAnchor);
    const QVariantMap now = at(b); QTextCharFormat f;
    if (k == "bold" || k == "italic" || k == "underline" || k == "strike" || k == "mark") {
        const bool on = !now[k].toBool();
        if (k == "bold") f.setFontWeight(on ? QFont::Bold : QFont::Normal); else if (k == "italic") f.setFontItalic(on); else if (k == "underline") f.setFontUnderline(on); else if (k == "strike") f.setFontStrikeOut(on);
        else if (on) { f.setBackground(QColor("#FFE58A")); f.setForeground(QColor("#2A2410")); } else { f.setProperty(QTextFormat::BackgroundBrush, QVariant()); f.setProperty(QTextFormat::ForegroundBrush, QVariant()); }
        if (a == b) c.select(QTextCursor::WordUnderCursor); c.mergeCharFormat(f);
    } else {
        QTextBlock x = d->findBlock(a); const int end = d->findBlock(b).blockNumber();
        const bool list = k == "bullet" || k == "number" || k == "check", off = list && now[k].toBool(); QTextList *l = nullptr;
        for (; x.isValid() && x.blockNumber() <= end; x = x.next()) {
            QTextCursor p(x);
            if (list) {
                QTextBlockFormat bf = x.blockFormat(); bf.setHeadingLevel(0); bf.setMarker(k == "check" && !off ? QTextBlockFormat::MarkerType::Unchecked : QTextBlockFormat::MarkerType::NoMarker);
                if (QTextList *o = x.textList()) o->remove(x); bf.setObjectIndex(-1); bf.setIndent(0); p.setBlockFormat(bf); if (off) continue;
                if (!l) { QTextListFormat lf; lf.setStyle(k == "number" ? QTextListFormat::ListDecimal : QTextListFormat::ListDisc); lf.setIndent(1); l = p.createList(lf); } else l->add(x);
                if (k == "check") { QTextBlockFormat m = x.blockFormat(); m.setMarker(QTextBlockFormat::MarkerType::Unchecked); p.setBlockFormat(m); }
            } else {
                const int lv = k == "title" ? 1 : k == "head" ? 2 : 0; QTextBlockFormat bf; bf.setHeadingLevel(lv); bf.setTopMargin(lv == 2 ? 10 : 0); p.mergeBlockFormat(bf);
                dress(x, lv);
            }
        }
    }
    c.endEditBlock(); emit changed();
}
bool NoteTool::leave(int pos)
{
    auto *d = doc(); if (!d) return false; QTextBlock b = d->findBlock(pos); if (b.length() > 1 || !b.textList()) return false;
    QTextCursor c(b); c.beginEditBlock(); b.textList()->remove(b); QTextBlockFormat f = b.blockFormat(); f.setObjectIndex(-1); f.setIndent(0); f.setMarker(QTextBlockFormat::MarkerType::NoMarker); c.setBlockFormat(f); c.endEditBlock(); emit changed(); return true;
}
QVariantMap NoteTool::at(int pos) const
{
    auto *d = doc(); if (!d) return {}; QTextCursor c(d); c.setPosition(qBound(0, pos, d->characterCount() - 1));
    const auto f = c.charFormat(); const auto bf = c.blockFormat(); const QTextList *l = c.currentList(); const bool chk = bf.marker() != QTextBlockFormat::MarkerType::NoMarker;
    return {{"bold", f.fontWeight() >= QFont::DemiBold}, {"italic", f.fontItalic()}, {"underline", f.fontUnderline()}, {"strike", f.fontStrikeOut()}, {"mark", f.background().style() != Qt::NoBrush && f.background().color().alpha() > 0}, {"title", bf.headingLevel() == 1}, {"head", bf.headingLevel() == 2}, {"check", l && chk},
            {"bullet", l && !chk && l->format().style() == QTextListFormat::ListDisc}, {"number", l && l->format().style() == QTextListFormat::ListDecimal}};
}
QString NoteTool::html() const { return doc() ? doc()->toHtml() : QString(); }
QString NoteTool::plain() const { return doc() ? doc()->toPlainText() : QString(); }
QVariantMap NoteTool::peek(const QString &path)
{
    QFile f(path); if (!f.open(QFile::ReadOnly)) return {}; QString t = QString::fromUtf8(f.read(400000));
    if (path.endsWith(".html")) { // much quicker than building a document for every note in the list
        static const QRegularExpression head("<head>.*?</head>", QRegularExpression::DotMatchesEverythingOption), brk("</(?:p|li|h[1-6])>|<br ?/?>"), tag("<[^>]*>");
        t.remove(head).remove('\n').replace(brk, "\n").remove(tag); t.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&nbsp;", " ").replace("&#39;", "'").replace("&amp;", "&");
    }
    t = t.trimmed(); const int i = t.indexOf('\n'); return {{"title", (i < 0 ? t : t.left(i)).trimmed()}, {"text", i < 0 ? QString() : t.mid(i + 1).trimmed()}};
}
QString NoteTool::folder() { const QString d = QDir::homePath() + "/Documents/Notes"; QDir().mkpath(d); return d; }
QString NoteTool::nameFor(const QString &title, const QString &old)
{
    static const QRegularExpression bad("[\\\\/:*?\"<>|\\x00-\\x1f]"); QString n = title; n.replace(bad, " "); n = n.simplified().left(60).trimmed(); while (n.startsWith('.')) n.remove(0, 1); if (n.isEmpty()) n = "New note";
    const QString ext = old.isEmpty() ? QString("html") : QFileInfo(old).suffix(); const QString dir = folder() + "/"; if (old == dir + n + "." + ext) return old;
    QString p = dir + n + "." + ext; for (int i = 2; QFile::exists(p) && p != old; i++) p = dir + n + " " + QString::number(i) + "." + ext; return p;
}
