#include "reader.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QImage>
#include <QImageReader>
#include <cmath>
#include <cstdio>

Reader::Reader(QObject *p) : QObject(p) { findLangs(); }
Reader::~Reader() { if (m_p) { m_p->disconnect(this); m_p->kill(); m_p->waitForFinished(500); delete m_p; } if (!m_tmp.isEmpty()) QFile::remove(m_tmp); }
void Reader::findLangs() { m_langs.clear(); for (const auto &f : QDir("/usr/share/tesseract-ocr/5/tessdata").entryList({"*.traineddata"})) if (f != "osd.traineddata") m_langs << f.section('.', 0, 0); emit changed(); }
void Reader::setFile(const QString &f) { if (f == m_file) return; m_file = f; again(); }
void Reader::setLang(const QString &l) { if (l == m_lang || l.isEmpty()) return; m_lang = l; again(); }

// Letters on a screen are small, and dark mode is white on black. Tesseract reads best when they're big, and black on white.
QString Reader::prepare(const QString &file, const QString &to, double *scale, QSizeF *size)
{
    QImageReader r(file); r.setAutoTransform(true); r.setAllocationLimit(1024); QImage i = r.read(); if (i.isNull()) return {}; *size = i.size();
    if (i.hasAlphaChannel()) { QImage o(i.size(), QImage::Format_RGB32); o.fill(Qt::white); const QRgb *p; for (int y = 0; y < i.height(); y++) { const QImage l = i.copy(0, y, i.width(), 1).convertToFormat(QImage::Format_ARGB32); p = reinterpret_cast<const QRgb *>(l.constScanLine(0)); auto *q = reinterpret_cast<QRgb *>(o.scanLine(y)); for (int x = 0; x < i.width(); x++) { const int a = qAlpha(p[x]); q[x] = qRgb((qRed(p[x]) * a + 255 * (255 - a)) / 255, (qGreen(p[x]) * a + 255 * (255 - a)) / 255, (qBlue(p[x]) * a + 255 * (255 - a)) / 255); } } i = o; }
    i = i.convertToFormat(QImage::Format_Grayscale8); const int big = std::max(i.width(), i.height()); double s = big < 1500 ? 3 : big < 2800 ? 2 : big > 5200 ? 5200. / big : 1;
    if (s != 1) i = i.scaled(int(i.width() * s), int(i.height() * s), Qt::IgnoreAspectRatio, Qt::SmoothTransformation).convertToFormat(QImage::Format_Grayscale8);
    double sum = 0; qint64 n = 0; for (int y = 0; y < i.height(); y += 7) { const uchar *l = i.constScanLine(y); for (int x = 0; x < i.width(); x += 7) { sum += l[x]; n++; } } if (n && sum / n < 105) i.invertPixels();
    *scale = s; return i.save(to, "PGM") ? to : QString();
}
std::vector<Reader::Word> Reader::parse(const QByteArray &tsv, double s)
{
    std::vector<Word> out; QByteArray was, block; int line = -1;
    for (const auto &l : tsv.split('\n')) {
        const auto c = l.split('\t'); if (c.size() < 12 || c[0] != "5" || c[10].toDouble() < 28) continue; const QString t = QString::fromUtf8(c[11]).trimmed(); if (t.isEmpty()) continue;
        const QByteArray at = c[2] + "." + c[3] + "." + c[4], par = c[2] + "." + c[3]; const bool nw = at != was; if (nw) line++; const QRectF r(c[6].toDouble() / s, c[7].toDouble() / s, c[8].toDouble() / s, c[9].toDouble() / s);
        out.push_back({t, r, line, nw && par != block && line > 0}); was = at; block = par;
    }
    return out;
}
QString Reader::join(const std::vector<Word> &w, int a, int b)
{
    const auto cjk = [](const QString &s, bool end) { if (s.isEmpty()) return false; const char32_t c = end ? s.toUcs4().last() : s.toUcs4().first(); return (c >= 0x3000 && c < 0xA000) || (c >= 0xF900 && c < 0xFB00) || (c >= 0xFF00 && c < 0xFFF0) || c >= 0x20000; };
    QString o; for (int i = std::max(0, a); i <= b && i < int(w.size()); i++) { if (i > a) o += w[i].line != w[i - 1].line ? (w[i].par ? "\n\n" : "\n") : cjk(w[i - 1].t, true) && cjk(w[i].t, false) ? "" : " "; o += w[i].t; } return o;
}
static QStringList args(const QString &pic, const QString &lang) { return {pic, "stdout", "-l", lang, "--psm", "3", "-c", "tessedit_do_invert=1", "tsv"}; }
void Reader::again()
{
    if (m_p) { m_p->disconnect(this); m_p->kill(); m_p->deleteLater(); m_p = nullptr; }
    m_words.clear(); m_a = m_b = -1; m_problem.clear(); if (m_file.isEmpty()) { emit changed(); emit picked(); return; }
    if (m_tmp.isEmpty()) m_tmp = qEnvironmentVariable("XDG_RUNTIME_DIR", "/tmp") + QString("/nexos-read-%1.pgm").arg(QCoreApplication::applicationPid());
    if (prepare(m_file, m_tmp, &m_scale, &m_size).isEmpty()) { m_problem = "This picture can't be opened."; emit changed(); emit picked(); return; }
    m_p = new QProcess(this); auto *p = m_p; auto e = QProcessEnvironment::systemEnvironment(); e.insert("OMP_THREAD_LIMIT", "4"); p->setProcessEnvironment(e);
    connect(p, &QProcess::errorOccurred, this, [=, this](QProcess::ProcessError x) { if (x == QProcess::FailedToStart && p == m_p) { m_p = nullptr; m_problem = "missing"; p->deleteLater(); emit changed(); } });
    connect(p, &QProcess::finished, this, [=, this](int c) { if (p != m_p) return; m_words = parse(p->readAllStandardOutput(), m_scale); m_p = nullptr; if (c && m_words.empty()) m_problem = "That didn't work."; p->deleteLater(); QFile::remove(m_tmp); emit changed(); emit picked(); });
    p->start("tesseract", args(m_tmp, m_lang)); emit changed(); emit picked();
}
QVariantList Reader::lines() const { QVariantList o; QRectF r; int at = -1; for (const auto &w : m_words) { if (w.line != at) { if (at >= 0) o << r; r = w.r; at = w.line; } else r |= w.r; } if (at >= 0) o << r; return o; }
QVariantList Reader::marked() const { QVariantList o; if (m_a < 0) return o; QRectF r; int at = -1; for (int i = std::min(m_a, m_b); i <= std::max(m_a, m_b); i++) { const auto &w = m_words[i]; if (w.line != at) { if (at >= 0) o << r; r = w.r; at = w.line; } else r |= w.r; } o << r; return o; }
int Reader::near(QPointF p) const
{
    int best = -1; double d = 1e18; for (int i = 0; i < int(m_words.size()); i++) { const auto &r = m_words[i].r; const double dy = p.y() < r.top() ? r.top() - p.y() : p.y() > r.bottom() ? p.y() - r.bottom() : 0, dx = p.x() < r.left() ? r.left() - p.x() : p.x() > r.right() ? p.x() - r.right() : 0, x = dy * 4 + dx; if (x < d) { d = x; best = i; } } return best;
}
bool Reader::over(QPointF p) const { for (const auto &w : m_words) if (w.r.adjusted(-3, -3, 3, 3).contains(p)) return true; return false; }
void Reader::press(QPointF p, int n)
{
    if (n == 1 && !over(p)) { none(); return; } m_a = m_b = near(p); if (m_a < 0) return; if (n > 2) { while (m_a > 0 && m_words[m_a - 1].line == m_words[m_b].line) m_a--; while (m_b + 1 < int(m_words.size()) && m_words[m_b + 1].line == m_words[m_a].line) m_b++; } emit picked();
}
void Reader::drag(QPointF p) { const int n = near(p); if (n < 0) return; if (m_a < 0) m_a = n; if (n != m_b) { m_b = n; emit picked(); } }
void Reader::all() { if (m_words.empty()) return; m_a = 0; m_b = int(m_words.size()) - 1; emit picked(); }
void Reader::none() { if (m_a < 0) return; m_a = m_b = -1; emit picked(); }
int Reader::print(const QString &file, const QString &lang)
{
    const QString tmp = qEnvironmentVariable("XDG_RUNTIME_DIR", "/tmp") + QString("/nexos-read-%1.pgm").arg(QCoreApplication::applicationPid()); double s = 1; QSizeF z; if (prepare(file, tmp, &s, &z).isEmpty()) return 1;
    QProcess p; p.setProcessChannelMode(QProcess::SeparateChannels); p.start("tesseract", args(tmp, lang)); if (!p.waitForStarted(5000)) { QFile::remove(tmp); return 3; } p.waitForFinished(120000); QFile::remove(tmp);
    const auto w = parse(p.readAllStandardOutput(), s); if (w.empty()) return 2; const QByteArray t = join(w, 0, int(w.size()) - 1).toUtf8(); fwrite(t.data(), 1, t.size(), stdout); return 0;
}
