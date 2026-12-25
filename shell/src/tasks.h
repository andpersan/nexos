#pragma once
#include "apps.h"
#include <QAbstractListModel>
#include <QElapsedTimer>
#include <QHash>
#include <QSet>
#include <QTimer>
// What is running, and how hard the computer is working. Reads /proc directly, so watching costs next to nothing.
// view "apps": apps, background and system things, each with its helper processes folded in.   view "all": every process by itself.
class Tasks : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(bool list MEMBER m_list WRITE setList NOTIFY setup)             // false: only the totals below are needed
    Q_PROPERTY(QString view MEMBER m_view WRITE setView NOTIFY setup)
    Q_PROPERTY(QString sort MEMBER m_sort WRITE setSort NOTIFY setup)
    Q_PROPERTY(bool descending MEMBER m_desc WRITE setDesc NOTIFY setup)
    Q_PROPERTY(QString filter MEMBER m_filter WRITE setFilter NOTIFY setup)
    Q_PROPERTY(QStringList windows MEMBER m_windows WRITE setWindows NOTIFY setup) // app ids that have a window open
    Q_PROPERTY(bool hold MEMBER m_hold NOTIFY setup)                            // keep rows where they are while the pointer is on them
    Q_PROPERTY(int interval READ interval WRITE setInterval NOTIFY setup)
    Q_PROPERTY(QObject *apps MEMBER m_appsObj NOTIFY setup)
    Q_PROPERTY(QVariantMap now READ now NOTIFY sampled)
    Q_PROPERTY(QVariantMap past READ past NOTIFY sampled)
    Q_PROPERTY(QVariantMap facts READ facts CONSTANT)
public:
    enum Role { Key = Qt::UserRole + 1, Pid, Name, Sub, Icon, Kind, Cpu, Mem, Disk, Threads, User, State, Count, Open, Depth, Header, Mine, AppId };
    explicit Tasks(QObject *parent = nullptr);
    int rowCount(const QModelIndex & = {}) const override { return m_rows.size(); }
    QVariant data(const QModelIndex &i, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    void setList(bool v) { m_list = v; emit setup(); if (v) QTimer::singleShot(0, this, [this] { sample(); }); }
    void setView(const QString &v) { m_view = v; emit setup(); rebuild(true); }
    void setSort(const QString &v) { m_sort = v; emit setup(); rebuild(true); }
    void setDesc(bool v) { m_desc = v; emit setup(); rebuild(true); }
    void setFilter(const QString &v) { m_filter = v.trimmed().toLower(); emit setup(); rebuild(true); }
    void setWindows(const QStringList &v) { if (v != m_windows) { m_windows = v; m_open = QSet<QString>(v.begin(), v.end()); emit setup(); rebuild(); } }
    int interval() const { return m_timer.interval(); }
    void setInterval(int ms) { if (ms > 0) m_timer.start(ms); else m_timer.stop(); emit setup(); }
    QVariantMap now() const { return m_now; }
    QVariantMap past() const { return m_past; }
    QVariantMap facts() const { return m_facts; }
    Q_INVOKABLE void toggle(const QString &key);
    Q_INVOKABLE QVariantMap get(const QString &key) const;      // everything about one row
    Q_INVOKABLE int find(const QString &key) const;
    Q_INVOKABLE QVariantList send(const QString &key, const QString &signal); // TERM, KILL, STOP or CONT; returns the ids it wasn't allowed to touch
    Q_INVOKABLE QVariantList sendTo(const QVariantList &pids, const QString &signal);
    Q_INVOKABLE int alive(const QVariantList &pids) const;
    Q_INVOKABLE void refresh() { sample(); }
signals:
    void sampled();
    void setup();
private:
    struct Proc {
        int pid = 0, ppid = 0, uid = -1, threads = 1; char state = 'S'; quint64 start = 0, ticks = 0, io = 0; bool ioOk = false, seen = false, kernel = false;
        double cpu = 0, disk = 0; qint64 mem = 0; QString comm, cmd, exe, user, app;
    };
    struct Row {
        QString key, name, sub, icon, kind, user, state, appId; int pid = 0, threads = 0, count = 1, depth = 0; double cpu = 0, disk = 0; qint64 mem = 0; bool open = false, header = false, mine = false; QList<int> pids;
        bool operator==(const Row &) const = default;
    };
    void sample();
    void system(double secs);
    void rebuild(bool reorder = false);
    void identify(Proc &p);
    QString appOf(int pid) const;
    QVariantMap about(const Proc &p) const;
    QHash<int, Proc> m_procs;
    QList<Row> m_rows;
    QSet<QString> m_expanded, m_open;
    QStringList m_windows;
    QString m_view = "apps", m_sort = "cpu", m_filter;
    bool m_list = true, m_desc = true, m_hold = false;
    QObject *m_appsObj = nullptr;
    QVariantMap m_now, m_past, m_facts;
    QHash<QString, QVariantList> m_hist;
    QList<quint64> m_cpuBusy, m_cpuAll;
    quint64 m_total = 0, m_dTotal = 1, m_rd = 0, m_wr = 0, m_rx = 0, m_tx = 0, m_busyMs = 0;
    QElapsedTimer m_since;
    QTimer m_timer;
};
