#pragma once
#include <QAbstractListModel>
#include <QHash>
#include <QSet>
#include <QVariant>
#include <vector>
// Every character of Unicode: in groups, by name, by meaning, or by number. The list itself is assets/chars.txt.
class Chars : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(QString group READ group WRITE setGroup NOTIFY shown)
    Q_PROPERTY(QString query READ query WRITE setQuery NOTIFY shown)
    Q_PROPERTY(int count READ count NOTIFY shown)
    Q_PROPERTY(QVariantList groups READ groups CONSTANT)          // { id, section, name, n, look }
public:
    explicit Chars(QObject *p = nullptr);
    QString group() const { return m_group; }
    void setGroup(const QString &g);
    QString query() const { return m_query; }
    void setQuery(const QString &q);
    int count() const { return int(m_list.size()); }
    QVariantList groups() const { return m_groupList; }
    int rowCount(const QModelIndex & = {}) const override { return count(); }
    QVariant data(const QModelIndex &i, int role) const override;
    QHash<int, QByteArray> roleNames() const override { return {{Qt::UserRole, "code"}, {Qt::UserRole + 1, "look"}, {Qt::UserRole + 2, "tag"}, {Qt::UserRole + 3, "emoji"}}; }
    Q_INVOKABLE int at(int row) const { return row >= 0 && row < count() ? int(m_list[row]) : -1; }
    Q_INVOKABLE int rowOf(int code) const;
    Q_INVOKABLE QVariantMap info(int code) const;                  // { text, look, tag, name, number, block, meaning, reading, html }
    Q_INVOKABLE QVariantList like(int code) const;                 // the same letter with other accents
    Q_INVOKABLE QVariantList find(const QString &q, int max) const { return few(search(q), max); }   // [[text, "", look, tag], ...]
    Q_INVOKABLE QVariantList take(const QString &group, int max) const { return few(open(m_groups.value(group)), max); }
    Q_INVOKABLE static QVariantList entry(const QString &s) { const char32_t c = s.isEmpty() ? U' ' : char32_t(s.toUcs4().first()); return {s, "", look(c), tag(c)}; }
    Q_INVOKABLE static QString text(int code) { const char32_t c = char32_t(code); return QString::fromUcs4(&c, 1); }
    Q_INVOKABLE static int code(const QString &s) { return s.isEmpty() ? -1 : int(s.toUcs4().first()); }
signals:
    void shown();
private:
    struct Line { char32_t code; int from, name, more, end; };
    void show(std::vector<char32_t> l) { beginResetModel(); m_list = std::move(l); endResetModel(); emit shown(); }
    const Line *line(char32_t c) const;
    std::vector<char32_t> open(const QByteArray &ranges) const;
    std::vector<char32_t> search(const QString &query) const;
    static QVariantList few(const std::vector<char32_t> &l, int max) { QVariantList o; for (size_t i = 0; i < l.size() && int(i) < max; i++) o << QVariant(entry(text(int(l[i])))); return o; }
    static QString look(char32_t c); static QString tag(char32_t c);
    static char32_t base(char32_t c);
    QByteArray m_all; std::vector<Line> m_lines; struct Block { char32_t a, b; QString name; }; std::vector<Block> m_blocks;
    QHash<QString, QByteArray> m_groups; QVariantList m_groupList; QString m_group, m_query; std::vector<char32_t> m_list; QSet<char32_t> m_emoji; std::vector<std::pair<char32_t, char32_t>> m_have;
    bool have(char32_t c) const { for (const auto &r : m_have) if (c >= r.first && c <= r.second) return true; return false; }   // Qt only knows the characters from its own year
};
