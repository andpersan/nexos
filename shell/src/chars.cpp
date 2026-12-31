#include "chars.h"
#include <QFile>
#include <QRegularExpression>
#include <algorithm>

static std::vector<std::pair<char32_t, char32_t>> s_marks;
static bool isMark(char32_t c) { const auto i = std::upper_bound(s_marks.begin(), s_marks.end(), c, [](char32_t x, const auto &m) { return x < m.first; }); return i != s_marks.begin() && c <= std::prev(i)->second; }
Chars::Chars(QObject *p) : QAbstractListModel(p)
{
    QFile f(":/chars.txt"); if (!f.open(QFile::ReadOnly)) return; m_all = f.readAll(); m_lines.reserve(66000);
    for (int i = 0; i < m_all.size();) {
        int e = int(m_all.indexOf('\n', i)); if (e < 0) e = int(m_all.size()); const char k = m_all[i];
        if (k == 'm') { if (s_marks.empty()) for (const auto &r : m_all.mid(i + 2, e - i - 2).split(',')) { const auto x = r.split('-'); s_marks.push_back({x[0].toUInt(nullptr, 16), x.last().toUInt(nullptr, 16)}); } }
        else if (k == 'g' || k == 'b') {
            const auto c = m_all.mid(i, e - i).split('\t');
            if (k == 'b') { const auto r = c[1].split('-'); m_blocks.push_back({r[0].toUInt(nullptr, 16), r[1].toUInt(nullptr, 16), QString::fromUtf8(c[2])}); }
            else { const QString id = c[1]; m_groups[id] = c[4]; int n = 0; for (const auto &r : c[4].split(',')) { const auto x = r.split('-'); m_have.push_back({x[0].toUInt(nullptr, 16), x.last().toUInt(nullptr, 16)}); n += x.size() > 1 ? int(x[1].toUInt(nullptr, 16) - x[0].toUInt(nullptr, 16)) + 1 : 1; } m_groupList << QVariantMap{{"id", id}, {"section", QString(c[2])}, {"name", QString::fromUtf8(c[3])}, {"n", n}, {"look", QString::fromUtf8(c[5])}, {"also", c.size() > 6 ? QString(c[6]) : QString()}}; }
        } else if (e > i) { const int a = int(m_all.indexOf('\t', i)), b = int(m_all.indexOf('\t', a + 1)); m_lines.push_back({char32_t(m_all.mid(i, a - i).toUInt(nullptr, 16)), i, a + 1, b < 0 || b > e ? e : b + 1, e}); }
        i = e + 1;
    }
    for (const auto c : open(m_groups.value("emoji"))) m_emoji << c;
    std::sort(m_lines.begin(), m_lines.end(), [](const Line &a, const Line &b) { return a.code < b.code; });
}
const Chars::Line *Chars::line(char32_t c) const { const auto i = std::lower_bound(m_lines.begin(), m_lines.end(), c, [](const Line &l, char32_t x) { return l.code < x; }); return i != m_lines.end() && i->code == c ? &*i : nullptr; }
std::vector<char32_t> Chars::open(const QByteArray &r) const { std::vector<char32_t> l; for (const auto &x : r.split(',')) { const auto p = x.split('-'); const char32_t a = p[0].toUInt(nullptr, 16), b = p.size() > 1 ? p[1].toUInt(nullptr, 16) : a; for (char32_t c = a; c && c <= b; c++) l.push_back(c); } return l; }
void Chars::setGroup(const QString &g) { m_group = g; if (m_query.isEmpty()) show(m_groups.contains(g) ? open(m_groups[g]) : std::vector<char32_t>()); else emit shown(); }
void Chars::setQuery(const QString &q) { const QString s = q.trimmed(); if (s == m_query) return; m_query = s; if (s.isEmpty()) setGroup(m_group); else show(search(s)); }

// What can't be seen gets its short name, and what sits on a letter gets a ring to sit on
QString Chars::tag(char32_t c)
{
    static const QHash<uint, QString> known{{0x20, "SPACE"}, {0xA0, "NBSP"}, {0xAD, "SHY"}, {0x200B, "ZWSP"}, {0x200C, "ZWNJ"}, {0x200D, "ZWJ"}, {0x200E, "LRM"}, {0x200F, "RLM"}, {0x2002, "EN"}, {0x2003, "EM"}, {0x2009, "THIN"}, {0x200A, "HAIR"}, {0x202F, "NNBSP"}, {0x2060, "WJ"}, {0xFEFF, "BOM"}, {0x3000, "IDSP"}, {0x2028, "LINE"}, {0x2029, "PARA"}, {0x9, "TAB"}, {0xA, "LF"}, {0xD, "CR"}, {0x1B, "ESC"}, {0x7F, "DEL"}, {0x34F, "CGJ"}, {0x115F, "FILL"}, {0x1160, "FILL"}, {0x3164, "FILL"}, {0xFFA0, "FILL"}, {0x2800, "BLANK"}, {0x17B4, "AQ"}, {0x17B5, "AA"}, {0x180B, "FVS1"}, {0x180C, "FVS2"}, {0x180D, "FVS3"}, {0x180F, "FVS4"}, {0x1D159, "NULL"}, {0x16FE4, "FILL"}, {0x13441, "BLANK"}, {0x13442, "BLANK"}};
    if (const auto i = known.constFind(c); i != known.constEnd()) return *i;
    if (c >= 0xFE00 && c <= 0xFE0F) return "VS" + QString::number(c - 0xFE00 + 1); if (c >= 0xE0100 && c <= 0xE01EF) return "VS" + QString::number(c - 0xE0100 + 17);
    switch (QChar::category(c)) { case QChar::Other_Control: case QChar::Other_Format: case QChar::Separator_Space: case QChar::Separator_Line: case QChar::Separator_Paragraph: return QString::number(c, 16).toUpper(); default: return {}; }
}
QString Chars::look(char32_t c) { if (!tag(c).isEmpty()) return {}; const QString s = QString::fromUcs4(&c, 1); return isMark(c) ? QChar(0x25CC) + s : s; }
char32_t Chars::base(char32_t c)
{
    static const QHash<uint, uint> own{{0xF8, 'o'}, {0xD8, 'O'}, {0x142, 'l'}, {0x141, 'L'}, {0x111, 'd'}, {0x110, 'D'}, {0x127, 'h'}, {0x126, 'H'}, {0x167, 't'}, {0x166, 'T'}, {0xDF, 's'}, {0x1E9E, 'S'}, {0xE6, 'a'}, {0xC6, 'A'}, {0x153, 'o'}, {0x152, 'O'}, {0x131, 'i'}, {0x130, 'I'}, {0xF0, 'd'}, {0xD0, 'D'}, {0xFE, 't'}, {0xDE, 'T'}, {0x14B, 'n'}, {0x14A, 'N'}, {0x259, 'e'}, {0x18F, 'E'}, {0x17F, 's'}};
    for (int i = 0; i < 6; i++) { if (const auto o = own.constFind(c); o != own.constEnd()) return *o; const QString d = QChar::decompositionTag(c) == QChar::Canonical ? QChar::decomposition(c) : QString(); if (d.isEmpty()) break; c = d.toUcs4().first(); }
    return c;
}
QVariant Chars::data(const QModelIndex &i, int role) const { if (i.row() < 0 || i.row() >= count()) return {}; const char32_t c = m_list[i.row()]; return role == Qt::UserRole ? QVariant(int(c)) : role == Qt::UserRole + 1 ? QVariant(look(c)) : role == Qt::UserRole + 2 ? QVariant(tag(c)) : role == Qt::UserRole + 3 ? QVariant(m_emoji.contains(c)) : QVariant(); }
int Chars::rowOf(int c) const { const auto i = std::find(m_list.begin(), m_list.end(), char32_t(c)); return i == m_list.end() ? -1 : int(i - m_list.begin()); }

QVariantMap Chars::info(int code) const
{
    if (code < 0) return {}; const char32_t c = char32_t(code); QString block, name, meaning, reading; for (const auto &b : m_blocks) if (c >= b.a && c <= b.b) block = b.name;
    if (const Line *l = line(c)) {
        name = QString::fromUtf8(m_all.mid(l->name, (l->more < l->end ? l->more - 1 : l->end) - l->name));
        if (name.startsWith('*')) { meaning = name.mid(1); reading = QString::fromUtf8(m_all.mid(l->more, l->end - l->more)).section(' ', 0, 0); name = "Chinese character"; }
    } else if (c >= 0xAC00 && c <= 0xD7A3) { // Korean syllables have a rule for their names
        static const char *L[] = {"g", "gg", "n", "d", "dd", "r", "m", "b", "bb", "s", "ss", "", "j", "jj", "c", "k", "t", "p", "h"}, *V[] = {"a", "ae", "ya", "yae", "eo", "e", "yeo", "ye", "o", "wa", "wae", "oe", "yo", "u", "weo", "we", "wi", "yu", "eu", "yi", "i"}, *T[] = {"", "g", "gg", "gs", "n", "nj", "nh", "d", "l", "lg", "lm", "lb", "ls", "lt", "lp", "lh", "m", "b", "bs", "s", "ss", "ng", "j", "c", "k", "t", "p", "h"};
        const int s = int(c - 0xAC00); reading = QString(L[s / 588]) + V[s % 588 / 28] + T[s % 28]; name = "Korean syllable";
    } else name = block.startsWith("CJK") ? QString("Chinese character") : block;
    if (!name.isEmpty()) name[0] = name[0].toUpper(); name.replace("Cjk ", "CJK ");
    static const QRegularExpression big("capital (?:letter |ligature )?([a-z]{1,2})\\b"); if (const auto m = big.match(name); m.hasMatch()) name.replace(m.capturedStart(1), m.capturedLength(1), m.captured(1).toUpper());
    return {{"code", code}, {"emoji", m_emoji.contains(c)}, {"text", text(code)}, {"look", look(c)}, {"tag", tag(c)}, {"name", name}, {"number", "U+" + QString::number(c, 16).toUpper().rightJustified(4, '0')}, {"block", block}, {"meaning", meaning}, {"reading", reading}, {"html", "&#" + QString::number(c) + ";"}};
}
QVariantList Chars::like(int code) const
{
    if (code < 0) return {}; const char32_t b = base(char32_t(code)), other = QChar::isUpper(b) ? QChar::toLower(b) : QChar::toUpper(b); const auto s = QChar::script(b); if (!QChar::isLetter(b) || (s != QChar::Script_Latin && s != QChar::Script_Greek && s != QChar::Script_Cyrillic)) return {};
    QVariantList l{int(b)}; for (const auto &x : m_lines) { if (x.code > 0x1FFF) break; if (x.code != b && x.code > 0x7F && base(x.code) == b) l << int(x.code); } if (other != b) l << int(other); return l;
}
std::vector<char32_t> Chars::search(const QString &q) const
{
    const QString m_query = q.trimmed(); if (m_query.isEmpty()) return {};
    std::vector<char32_t> out; const auto u = m_query.toUcs4(); static const QRegularExpression num("^(u\\+|\\\\u\\{?|0x|&#x)?([0-9a-f]{2,6})[;}]?$", QRegularExpression::CaseInsensitiveOption); bool letter = false;
    // one character: itself, and the same letter with accents
    if (u.size() == 1) { out.push_back(u[0]); for (const auto &v : like(int(u[0]))) if (char32_t(v.toInt()) != u[0]) out.push_back(char32_t(v.toInt())); letter = out.size() > 1; }
    else if (u.size() <= 4 && std::all_of(u.begin(), u.end(), [](uint c) { return c > 0x7F; })) for (const auto c : u) out.push_back(c);
    if (const auto m = num.match(m_query); m.hasMatch() && (!m.captured(1).isEmpty() || m.captured(2).size() >= 4)) { const char32_t c = m.captured(2).toUInt(nullptr, 16); if (have(c)) out.push_back(c); }
    if (!letter && m_query.size() > 1) {
        const QByteArray whole = m_query.toLower().toUtf8(); QList<QByteArray> words; for (const auto &w : m_query.toLower().split(' ', Qt::SkipEmptyParts)) if (w != "sign" && w != "symbol" && w != "with" && w != "letter" && w != "the" && w != "character") words << w.toUtf8(); if (words.isEmpty()) words << whole;
        const QByteArrayView all(m_all); const auto part = [](char c) { return (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || uchar(c) > 127; }; std::vector<std::pair<int, char32_t>> hit;
        for (const auto &l : m_lines) {
            const auto t = all.sliced(l.name, l.end - l.name); const int own = l.more - l.name, head = t.startsWith('*'); int score = 0;
            for (const auto &w : words) { int best = 12; for (qsizetype i = t.indexOf(w); i >= 0; i = t.indexOf(w, i + 1)) { const bool a = i == 0 || !part(t[i - 1]), b = i + w.size() >= t.size() || !part(t[i + w.size()]); best = std::min(best, (a && b ? 0 : a ? 4 : 7) + (i == head ? 0 : i < own ? 1 : 3)); if (!best) break; } if (best == 12) { score = -1; break; } score += best; }
            if (score < 0) continue; const auto n = all.sliced(l.name, (l.more < l.end ? l.more - 1 : l.end) - l.name); const bool han = head;
            if (n == whole || n == whole + " sign") score -= 6; score += std::min<int>(4, int(n.size()) / 14); if (l.code > 0x2BFF && l.code < 0x1F000) score += !han ? 5 : l.code >= 0x4E00 && l.code <= 0x9FFF ? 4 : 9; if (l.code > 0x1FAFF) score += 4; hit.push_back({score, l.code});
        }
        std::stable_sort(hit.begin(), hit.end(), [](auto &a, auto &b) { return a.first < b.first; }); for (const auto &h : hit) { if (out.size() >= 1500) break; if (std::find(out.begin(), out.begin() + std::min<size_t>(out.size(), 40), h.second) == out.begin() + std::min<size_t>(out.size(), 40)) out.push_back(h.second); }
    }
    return out;
}
