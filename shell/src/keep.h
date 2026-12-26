#pragma once
#include <QFileSystemWatcher>
#include <QObject>
#include <QQuickTextDocument>
#include <QTextBlock>
#include <QTextDocument>
#include <QTimer>
// A small text file that several programs share: tells when somebody else changed it
class WatchFile : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY moved)
    Q_PROPERTY(QString text READ text NOTIFY changed)
public:
    explicit WatchFile(QObject *p = nullptr);
    QString path() const { return m_path; }
    QString text() const { return m_text; }
    void setPath(const QString &p);
    Q_INVOKABLE bool write(const QString &text);
signals:
    void moved();
    void changed();
private:
    void load();
    QString m_path, m_text; QFileSystemWatcher m_watch; QTimer m_soon;
};
// Formatting for the Notes editor, and reading what's in a note
class NoteTool : public QObject {
    Q_OBJECT
    Q_PROPERTY(QQuickTextDocument *document READ document WRITE setDocument NOTIFY changed)
    Q_PROPERTY(bool quiet MEMBER m_quiet)          // while a note is being opened
public:
    using QObject::QObject;
    QQuickTextDocument *document() const { return m_doc; }
    void setDocument(QQuickTextDocument *d);
    // what: bold italic underline strike mark | title head body | bullet number check
    Q_INVOKABLE void style(const QString &what, int from, int to);
    Q_INVOKABLE QVariantMap at(int pos) const;                       // which of these is on at the cursor
    Q_INVOKABLE bool leave(int pos);                                 // Return on an empty line of a list ends the list
    Q_INVOKABLE QString html() const;
    Q_INVOKABLE QString plain() const;
    Q_INVOKABLE static QVariantMap peek(const QString &path);        // { title, text } of a note's file
    Q_INVOKABLE static QString folder();
    Q_INVOKABLE static QString nameFor(const QString &title, const QString &old);   // a free file name for this title
signals:
    void changed();
private:
    QTextDocument *doc() const { return m_doc ? m_doc->textDocument() : nullptr; }
    void typed(int pos, int removed, int added);
    static void dress(const QTextBlock &b, int level);
    QQuickTextDocument *m_doc = nullptr; bool m_quiet = false, m_busy = false;
};
