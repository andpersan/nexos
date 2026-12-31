#pragma once
#include <QObject>
#include <QPointF>
#include <QProcess>
#include <QRectF>
#include <QSizeF>
#include <QUrl>
#include <QVariant>
#include <vector>
// Finds the text in a picture, with Tesseract (github.com/tesseract-ocr/tesseract)
class Reader : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString file READ file WRITE setFile NOTIFY changed)
    Q_PROPERTY(QString lang READ lang WRITE setLang NOTIFY changed)       // like eng or eng+deu
    Q_PROPERTY(QStringList langs READ langs NOTIFY changed)               // the ones that are installed
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QString problem READ problem NOTIFY changed)
    Q_PROPERTY(QString text READ text NOTIFY changed)
    Q_PROPERTY(QSizeF size READ size NOTIFY changed)
    Q_PROPERTY(QVariantList lines READ lines NOTIFY changed)              // where the lines are, in the picture
    Q_PROPERTY(QVariantList marked READ marked NOTIFY picked)             // what's selected
    Q_PROPERTY(QString selection READ selection NOTIFY picked)
public:
    explicit Reader(QObject *p = nullptr);
    ~Reader() override;
    QString file() const { return m_file; } void setFile(const QString &f); QString lang() const { return m_lang; } void setLang(const QString &l); QStringList langs() const { return m_langs; }
    bool busy() const { return m_p != nullptr; } QString problem() const { return m_problem; } QString text() const { return join(0, int(m_words.size()) - 1); } QSizeF size() const { return m_size; }
    QVariantList lines() const; QVariantList marked() const; QString selection() const { return m_a < 0 ? QString() : join(std::min(m_a, m_b), std::max(m_a, m_b)); }
    Q_INVOKABLE void again(); Q_INVOKABLE void findLangs();
    Q_INVOKABLE void press(QPointF p, int clicks);                        // 1 starts a selection, 2 takes the word, 3 the line
    Q_INVOKABLE void drag(QPointF p); Q_INVOKABLE void all(); Q_INVOKABLE void none(); Q_INVOKABLE bool over(QPointF p) const;
    static QString prepare(const QString &file, const QString &to, double *scale, QSizeF *size);   // makes the picture easy to read
    static int print(const QString &file, const QString &lang);          // nexos read-out
signals:
    void changed(); void picked();
private:
    struct Word { QString t; QRectF r; int line; bool par; };
    static std::vector<Word> parse(const QByteArray &tsv, double scale); static QString join(const std::vector<Word> &w, int a, int b);
    QString join(int a, int b) const { return join(m_words, a, b); } int near(QPointF p) const;
    QString m_file, m_lang = "eng", m_problem, m_tmp; QStringList m_langs; QProcess *m_p = nullptr; std::vector<Word> m_words; QSizeF m_size; double m_scale = 1; int m_a = -1, m_b = -1;
};
