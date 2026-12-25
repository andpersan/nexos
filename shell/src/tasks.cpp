#include "tasks.h"
#include <QDir>
#include <QFile>
#include <QRegularExpression>
#include <QStorageInfo>
#include <algorithm>
#include <csignal>
#include <pwd.h>
#include <unistd.h>
static QByteArray slurp(const QString &p) { QFile f(p); return f.open(QFile::ReadOnly) ? f.readAll() : QByteArray(); }
static QString line(const QString &p) { return QString::fromUtf8(slurp(p)).trimmed(); }
static QString userName(int uid)
{
    static QHash<int, QString> c;
    if (!c.contains(uid)) { auto *p = getpwuid(uid); c[uid] = p ? QString::fromLocal8Bit(p->pw_name) : QString::number(uid); }
    return c[uid];
}
// Plain words for the parts of the system people meet in this list
static QPair<QString, QString> known(const QString &n)
{
    static const QHash<QString, QPair<QString, QString>> k{
        {"wayfire", {"Window manager", "nexos"}}, {"labwc", {"Window manager", "nexos"}}, {"nexos shell", {"Nexos desktop", "nexos"}}, {"nexos greeter", {"Login screen", "nexos"}}, {"nexos-session", {"Your session", "nexos"}}, {"nexos-session-start", {"Your session", "nexos"}}, {"nexos-updates", {"Update checker", "nexos"}},
        {"Xwayland", {"Support for older apps", "nexos"}}, {"pipewire", {"Sound", "nexos-settings"}}, {"pipewire-pulse", {"Sound", "nexos-settings"}}, {"wireplumber", {"Sound devices", "nexos-settings"}}, {"pactl", {"Sound watcher", "nexos-settings"}},
        {"NetworkManager", {"Network", "nexos-settings"}}, {"wpa_supplicant", {"Wi-Fi", "nexos-settings"}}, {"bluetoothd", {"Bluetooth", "nexos-settings"}}, {"upowerd", {"Battery and power", ""}}, {"power-profiles-daemon", {"Power modes", ""}},
        {"systemd", {"System and services", ""}}, {"systemd-journald", {"System log", ""}}, {"systemd-udevd", {"Device manager", ""}}, {"systemd-logind", {"Sign-in service", ""}}, {"systemd-timesyncd", {"Clock sync", ""}}, {"dbus-daemon", {"Message service", ""}}, {"dbus-broker", {"Message service", ""}},
        {"polkitd", {"Permissions", ""}}, {"polkit-mate-authentication-agent-1", {"Password prompts", ""}}, {"udisksd", {"Drives", ""}}, {"rtkit-daemon", {"Sound priority", ""}}, {"greetd", {"Login service", ""}}, {"swayidle", {"Screen lock timer", ""}}, {"wlsunset", {"Night light", ""}},
        {"xdg-desktop-portal", {"App permissions", ""}}, {"xdg-desktop-portal-gtk", {"App permissions", ""}}, {"xdg-desktop-portal-wlr", {"Screen sharing", ""}}, {"xdg-document-portal", {"App permissions", ""}}, {"xdg-permission-store", {"App permissions", ""}}, {"flatpak-session-helper", {"Flatpak apps", ""}},
        {"gvfsd", {"File access", ""}}, {"gvfsd-fuse", {"File access", ""}}, {"gvfsd-trash", {"Trash", ""}}, {"gvfsd-metadata", {"File access", ""}}, {"gvfs-udisks2-volume-monitor", {"Drives", ""}}, {"gvfs-afc-volume-monitor", {"Phones and cameras", ""}}, {"gvfs-goa-volume-monitor", {"Phones and cameras", ""}}, {"gvfs-gphoto2-volume-monitor", {"Phones and cameras", ""}}, {"gvfs-mtp-volume-monitor", {"Phones and cameras", ""}}, {"(sd-pam)", {"Sign-in service", ""}}, {"fusermount3", {"File access", ""}}, {"systemd-userdbd", {"User accounts", ""}}, {"at-spi-bus-launcher", {"Accessibility", ""}}, {"at-spi2-registryd", {"Accessibility", ""}}, {"wpctl", {"Sound", ""}}, {"dconf-service", {"App settings", ""}}, {"tumblerd", {"File previews", ""}}, {"wineserver", {"Windows app support", ""}}, {"dnsmasq", {"Android network", ""}},
    };
    return k.value(n);
}
Tasks::Tasks(QObject *parent) : QAbstractListModel(parent)
{
    QString cpu; int cores = 0;
    for (const auto &l : QString::fromUtf8(slurp("/proc/cpuinfo")).split('\n')) { if (l.startsWith("processor")) cores++; if (cpu.isEmpty() && l.startsWith("model name")) cpu = l.section(':', 1).simplified(); }
    cpu.remove(QRegularExpression("\\((R|TM)\\)|\\bCPU\\b|@.*$")); cpu = cpu.simplified();
    m_facts = {{"cpu", cpu.isEmpty() ? "Processor" : cpu}, {"cores", qMax(1, cores)}, {"uid", int(getuid())}, {"ticks", int(sysconf(_SC_CLK_TCK))}};
    connect(&m_timer, &QTimer::timeout, this, &Tasks::sample);
    m_timer.start(2000);
    QTimer::singleShot(0, this, &Tasks::sample);
    QTimer::singleShot(600, this, &Tasks::sample);
}
QHash<int, QByteArray> Tasks::roleNames() const
{
    return {{Key, "key"}, {Pid, "pid"}, {Name, "name"}, {Sub, "sub"}, {Icon, "icon"}, {Kind, "kind"}, {Cpu, "cpu"}, {Mem, "mem"}, {Disk, "disk"}, {Threads, "threads"}, {User, "user"}, {State, "state"}, {Count, "count"}, {Open, "open"}, {Depth, "depth"}, {Header, "header"}, {Mine, "mine"}, {AppId, "appId"}};
}
QVariant Tasks::data(const QModelIndex &i, int role) const
{
    if (!i.isValid() || i.row() >= m_rows.size()) return {};
    const Row &r = m_rows[i.row()];
    switch (role) {
    case Key: return r.key; case Pid: return r.pid; case Name: return r.name; case Sub: return r.sub; case Icon: return r.icon; case Kind: return r.kind; case Cpu: return r.cpu; case Mem: return double(r.mem); case Disk: return r.disk;
    case Threads: return r.threads; case User: return r.user; case State: return r.state; case Count: return r.count; case Open: return r.open; case Depth: return r.depth; case Header: return r.header; case Mine: return r.mine; case AppId: return r.appId;
    }
    return {};
}
// Things about a process that never change while it lives. Read once.
void Tasks::identify(Proc &p)
{
    const QString d = "/proc/" + QString::number(p.pid);
    const QByteArray raw = slurp(d + "/cmdline");
    p.kernel = raw.isEmpty() && (p.ppid == 2 || p.pid == 2);
    QStringList a;
    for (const auto &x : raw.split('\0')) if (!x.isEmpty()) a << QString::fromUtf8(x);
    p.cmd = a.join(' ');
    p.exe = QFileInfo(d + "/exe").symLinkTarget();
    p.uid = -1;
    for (const auto &l : slurp(d + "/status").split('\n')) if (l.startsWith("Uid:")) { p.uid = l.mid(4).simplified().split(' ').value(0).toInt(); break; }
    p.user = userName(p.uid);
    // The name a person would recognise: the script rather than the interpreter, "nexos settings" rather than "nexos"
    QString b = a.isEmpty() ? p.comm : a[0].section('/', -1);
    if (b.contains(' ')) b = b.section(' ', 0, 0);
    static const QRegularExpression interp("^(python3?(\\.\\d+)?|perl|bash|sh|dash|node|ruby|gjs)$");
    if (interp.match(b).hasMatch() && a.size() > 1 && !a[1].startsWith('-')) b = a[1].section('/', -1);
    if (b == "nexos" && a.size() > 1) b = "nexos " + a[1];
    if (p.comm.endsWith(".exe", Qt::CaseInsensitive)) b = p.comm;
    if (p.comm.startsWith("Web Content") || p.comm.startsWith("Isolated ") || p.comm == "WebExtensions" || p.comm == "Privileged Cont" || p.comm == "RDD Process" || p.comm == "Socket Process" || p.comm == "Utility Process") b = p.comm;
    if (!b.isEmpty() && !p.kernel) p.comm = b;
    // Which app it belongs to
    const QString cg = QString::fromUtf8(slurp(d + "/cgroup"));
    static const QRegularExpression ours("app-nexos-(.+)-[0-9a-f]+\\.scope"), flat("app-flatpak-(.+)-\\d+\\.scope"), esc("\\\\x([0-9a-f]{2})");
    if (auto m = flat.match(cg); m.hasMatch()) p.app = m.captured(1).replace("\\x2d", "-");
    else if (auto o = ours.match(cg); o.hasMatch()) {
        QByteArray id; const QByteArray s = o.captured(1).toUtf8();
        for (int i = 0; i < s.size(); i++) if (s[i] == '\\' && s.mid(i, 2) == "\\x" && i + 3 < s.size()) { id += char(s.mid(i + 2, 2).toInt(nullptr, 16)); i += 3; } else id += s[i];
        p.app = QString::fromUtf8(id);
    } else if (cg.contains("lxc") && cg.contains("waydroid")) p.app = "nexos-android";
    auto *apps = qobject_cast<Apps *>(m_appsObj);
    if (!apps || p.kernel) return;
    if (p.app.isEmpty() && b.startsWith("nexos ") && !apps->get("nexos-" + b.mid(6)).isEmpty()) p.app = "nexos-" + b.mid(6);
    static const QSet<QString> plain{"sh", "bash", "env", "python3", "flatpak", "nexos", "wine", "systemd", "dbus-daemon", "xdg-open", "labwc", "wayfire", "sudo", "pkexec", "calamares"};
    if (p.app.isEmpty() && p.uid == int(getuid()) && !plain.contains(b)) p.app = apps->idForWindow(b);
}
QString Tasks::appOf(int pid) const
{
    for (int i = 0; i < 24 && pid > 1; i++) {
        auto it = m_procs.find(pid);
        if (it == m_procs.end()) break;
        if (!it->app.isEmpty()) return it->app;
        pid = it->ppid;
    }
    return {};
}
void Tasks::sample()
{
    const double secs = m_since.isValid() ? qMax(0.05, m_since.restart() / 1000.0) : (m_since.start(), 0.0);
    system(secs);
    if (m_list) {
        for (auto &p : m_procs) p.seen = false;
        const long page = sysconf(_SC_PAGESIZE);
        for (const auto &n : QDir("/proc").entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::NoSort)) {
            bool num; const int pid = n.toInt(&num);
            if (!num) continue;
            const QString d = "/proc/" + n;
            const QByteArray st = slurp(d + "/stat");
            const int e = st.lastIndexOf(')');
            if (e < 0) continue;
            const auto f = st.mid(e + 2).split(' ');
            if (f.size() < 22) continue;
            const quint64 start = f[19].toULongLong(), ticks = f[11].toULongLong() + f[12].toULongLong();
            Proc &p = m_procs[pid];
            const bool fresh = p.pid != pid || p.start != start;
            if (fresh) { p = Proc(); p.pid = pid; p.start = start; p.comm = QString::fromUtf8(st.mid(st.indexOf('(') + 1, e - st.indexOf('(') - 1)); p.ppid = f[1].toInt(); identify(p); p.ticks = secs > 0 ? 0 : ticks; if (secs > 0) p.ticks = ticks; }
            p.seen = true; p.ppid = f[1].toInt(); p.state = f[0].isEmpty() ? 'S' : f[0][0]; p.threads = f[17].toInt();
            p.cpu = secs > 0 ? 100.0 * (ticks - qMin(ticks, p.ticks)) / m_dTotal : 0; p.ticks = ticks;
            const auto sm = slurp(d + "/statm").split(' ');
            p.mem = sm.size() > 2 ? qMax<qint64>(0, sm[1].toLongLong() - sm[2].toLongLong()) * page : 0;
            if (p.uid == int(getuid())) {
                quint64 io = 0; bool ok = false;
                for (const auto &l : slurp(d + "/io").split('\n')) if (l.startsWith("read_bytes:") || l.startsWith("write_bytes:")) { io += l.mid(l.indexOf(':') + 1).trimmed().toULongLong(); ok = true; }
                p.disk = ok && p.ioOk && secs > 0 && io >= p.io ? (io - p.io) / secs : 0; p.io = io; p.ioOk = ok;
            }
        }
        for (auto it = m_procs.begin(); it != m_procs.end();) if (!it->seen) it = m_procs.erase(it); else ++it;
        rebuild();
    }
    int n = 0; // everything but the kernel's own threads, which own no memory
    for (const auto &d : QDir("/proc").entryList({"[0-9]*"}, QDir::Dirs, QDir::NoSort)) if (const auto m = slurp("/proc/" + d + "/statm"); !m.isEmpty() && !m.startsWith("0 ")) n++;
    m_now["processes"] = n;
    emit sampled();
}
void Tasks::system(double secs)
{
    auto keep = [&](const char *k, const QVariant &v) { auto &l = m_hist[k]; l.append(v); while (l.size() > 61) l.removeFirst(); m_past[k] = l; };
    QVariantList cores; int c = 0;
    for (const auto &l : slurp("/proc/stat").split('\n')) {
        if (!l.startsWith("cpu")) break;
        const auto f = l.simplified().split(' ');
        quint64 all = 0; for (int i = 1; i < qMin<int>(9, f.size()); i++) all += f[i].toULongLong();
        const quint64 busy = all - f.value(4).toULongLong() - f.value(5).toULongLong();
        if (m_cpuAll.size() <= c) { m_cpuAll << 0; m_cpuBusy << 0; }
        const quint64 da = all - m_cpuAll[c], db = busy - m_cpuBusy[c];
        const double u = secs > 0 && da > 0 ? qBound(0.0, double(db) / da, 1.0) : 0;
        m_cpuAll[c] = all; m_cpuBusy[c] = busy;
        if (c == 0) { m_dTotal = qMax<quint64>(1, da); m_now["cpu"] = u; if (secs > 0) keep("cpu", u); } else cores << u;
        c++;
    }
    m_now["cores"] = cores;
    QHash<QByteArray, qint64> m;
    for (const auto &l : slurp("/proc/meminfo").split('\n')) m[l.left(l.indexOf(':'))] = l.mid(l.indexOf(':') + 1).simplified().split(' ').value(0).toLongLong() * 1024;
    const double tot = m["MemTotal"], used = tot - m["MemAvailable"], swt = m["SwapTotal"], swu = swt - m["SwapFree"];
    m_now["memTotal"] = tot; m_now["memUsed"] = used; m_now["memCache"] = double(m["Cached"] + m["Buffers"] + m["SReclaimable"] - m["Shmem"]); m_now["swapTotal"] = swt; m_now["swapUsed"] = swu; m_now["mem"] = used / qMax(1.0, tot);
    keep("mem", used / qMax(1.0, tot));
    // Real drives only
    static const QRegularExpression drive("^(sd[a-z]+|vd[a-z]+|hd[a-z]+|xvd[a-z]+|nvme\\d+n\\d+|mmcblk\\d+)$");
    quint64 rd = 0, wr = 0, ms = 0; int drives = 0;
    for (const auto &l : QString::fromUtf8(slurp("/proc/diskstats")).split('\n')) { const auto f = l.simplified().split(' '); if (f.size() > 12 && drive.match(f[2]).hasMatch()) { rd += f[5].toULongLong() * 512; wr += f[9].toULongLong() * 512; ms = qMax(ms, f[12].toULongLong()); drives++; } }
    if (secs > 0 && rd >= m_rd && wr >= m_wr) { const double r = (rd - m_rd) / secs, w = (wr - m_wr) / secs; m_now["read"] = r; m_now["write"] = w; m_now["diskBusy"] = qBound(0.0, (ms - qMin(ms, m_busyMs)) / (secs * 1000), 1.0); keep("read", r); keep("write", w); }
    m_rd = rd; m_wr = wr; m_busyMs = ms; m_now["drives"] = drives;
    quint64 rx = 0, tx = 0;
    for (const auto &l : QString::fromUtf8(slurp("/proc/net/dev")).split('\n').mid(2)) { const QString n = l.section(':', 0, 0).trimmed(); if (n.isEmpty() || !QFile::exists("/sys/class/net/" + n + "/device")) continue; const auto f = l.section(':', 1).simplified().split(' '); rx += f.value(0).toULongLong(); tx += f.value(8).toULongLong(); }
    if (secs > 0 && rx >= m_rx && tx >= m_tx) { const double d = (rx - m_rx) / secs, u = (tx - m_tx) / secs; m_now["down"] = d; m_now["up"] = u; keep("down", d); keep("up", u); }
    m_rx = rx; m_tx = tx; m_now["rxTotal"] = double(rx); m_now["txTotal"] = double(tx);
    m_now["uptime"] = slurp("/proc/uptime").split(' ').value(0).toDouble();
    m_now["threads"] = QString::fromUtf8(slurp("/proc/loadavg")).section(' ', 3, 3).section('/', 1).toInt();
    double mhz = 0; int k = 0;
    for (const auto &n : QDir("/sys/devices/system/cpu").entryList({"cpu[0-9]*"}, QDir::Dirs)) { const double v = line("/sys/devices/system/cpu/" + n + "/cpufreq/scaling_cur_freq").toDouble(); if (v > 0) { mhz += v / 1000; k++; } }
    if (!k) for (const auto &l : slurp("/proc/cpuinfo").split('\n')) if (l.startsWith("cpu MHz")) { mhz += l.mid(l.indexOf(':') + 1).toDouble(); k++; }
    m_now["ghz"] = k ? mhz / k / 1000 : 0;
    double temp = 0;
    for (const auto &n : QDir("/sys/class/hwmon").entryList(QDir::Dirs | QDir::NoDotAndDotDot)) { const QString b = "/sys/class/hwmon/" + n, t = line(b + "/name"); if (t == "coretemp" || t == "k10temp" || t == "zenpower" || t == "cpu_thermal") temp = qMax(temp, line(b + "/temp1_input").toDouble() / 1000); }
    m_now["temp"] = temp;
    m_now["gpuBusy"] = -1;
    for (const auto &n : QDir("/sys/class/drm").entryList({"card[0-9]"}, QDir::Dirs)) if (const QString v = line("/sys/class/drm/" + n + "/device/gpu_busy_percent"); !v.isEmpty()) m_now["gpuBusy"] = v.toDouble() / 100;
    if (m_now["gpuBusy"].toDouble() >= 0) keep("gpu", m_now["gpuBusy"]);
}
static QString stateText(char s) { return s == 'T' || s == 't' ? "Paused" : s == 'Z' ? "Finished" : s == 'D' ? "Waiting for disk" : ""; }
void Tasks::rebuild(bool reorder)
{
    auto *apps = qobject_cast<Apps *>(m_appsObj);
    const int me = getuid();
    QList<Row> top;
    QHash<QString, QList<Row>> kids;
    auto single = [&](const Proc &p) {
        Row r; r.key = "p:" + QString::number(p.pid) + ":" + QString::number(p.start); r.pid = p.pid; r.pids = {p.pid}; r.cpu = p.cpu; r.mem = p.mem; r.disk = p.disk; r.threads = p.threads; r.user = p.user; r.state = stateText(p.state); r.mine = p.uid == me; r.name = p.comm;
        const auto k = known(p.comm); if (!k.first.isEmpty()) { r.sub = p.comm; r.name = k.first; r.icon = k.second; }
        return r;
    };
    if (m_view == "all") {
        for (const auto &p : std::as_const(m_procs)) {
            if (p.kernel) continue;
            Row r = single(p); r.name = p.comm; r.sub = known(p.comm).first;
            r.appId = appOf(p.pid); if (apps && !r.appId.isEmpty()) r.icon = apps->get(r.appId).value("icon").toString();
            if (m_filter.isEmpty() || r.name.toLower().contains(m_filter) || r.sub.toLower().contains(m_filter) || QString::number(r.pid).startsWith(m_filter) || p.cmd.toLower().contains(m_filter)) top << r;
        }
    } else {
        QHash<QString, Row> g;
        for (const auto &p : std::as_const(m_procs)) {
            if (p.kernel) continue;
            const QString id = appOf(p.pid);
            const auto a = apps && !id.isEmpty() ? apps->get(id) : QVariantMap();
            const bool isApp = !a.isEmpty() || !id.isEmpty(), mine = p.uid == me;
            const auto k = known(p.comm);
            const QString key = isApp ? "a:" + id : (mine ? "b:" : "s:") + (k.first.isEmpty() ? p.comm : k.first);
            Row &r = g[key];
            if (r.pids.isEmpty()) {
                r.key = key; r.mine = mine; r.user = p.user; r.count = 0; r.appId = id; r.pid = p.pid;
                if (isApp) { r.name = a.value("name", id.section('.', -1)).toString(); r.icon = a.value("icon", id).toString(); r.sub = a.value("kind").toString() == "App" ? "" : a.value("kind").toString() + " app"; if (id == "nexos-android") { r.name = "Android"; r.sub = ""; } }
                else { r.name = k.first.isEmpty() ? p.comm : k.first; r.icon = k.second; r.sub = k.first.isEmpty() ? "" : p.comm; }
                r.kind = isApp && (m_open.contains(id) || p.comm.endsWith(".exe", Qt::CaseInsensitive)) ? "app" : !mine || p.comm == "wayfire" || p.comm == "labwc" || p.comm.startsWith("nexos-session") || p.comm == "nexos shell" || p.comm == "systemd" || p.comm == "dbus-daemon" ? "system" : "background";
                if (isApp && r.kind != "app") r.kind = "background";
            }
            r.pid = qMin(r.pid, p.pid); r.pids << p.pid; r.count++; r.cpu += p.cpu; r.mem += p.mem; r.disk += p.disk; r.threads += p.threads;
            if (p.state == 'T') r.state = "Paused";
            if (m_expanded.contains(key)) { Row c = single(p); c.depth = 1; kids[key] << c; }
        }
        for (auto &r : g) {
            std::sort(r.pids.begin(), r.pids.end());
            r.open = m_expanded.contains(r.key);
            bool hit = m_filter.isEmpty() || r.name.toLower().contains(m_filter) || r.sub.toLower().contains(m_filter);
            if (!hit) for (int pid : r.pids) if (m_procs[pid].cmd.toLower().contains(m_filter)) { hit = true; break; }
            if (hit) top << r;
        }
    }
    auto rank = [](const Row &r) { return r.kind == "app" ? 0 : r.kind == "background" ? 1 : 2; };
    auto less = [&](const Row &a, const Row &b) {
        if (m_view != "all" && rank(a) != rank(b)) return rank(a) < rank(b);
        int c = 0;
        if (m_sort == "cpu") c = a.cpu < b.cpu ? -1 : a.cpu > b.cpu; else if (m_sort == "mem") c = a.mem < b.mem ? -1 : a.mem > b.mem; else if (m_sort == "disk") c = a.disk < b.disk ? -1 : a.disk > b.disk;
        else if (m_sort == "pid") c = a.pid < b.pid ? -1 : a.pid > b.pid; else if (m_sort == "user") c = a.user.compare(b.user); else if (m_sort == "threads") c = a.threads < b.threads ? -1 : a.threads > b.threads; else c = -QString::localeAwareCompare(a.name.toLower(), b.name.toLower());
        if (c == 0) { c = QString::localeAwareCompare(b.name.toLower(), a.name.toLower()); if (c == 0) c = b.pid - a.pid; return c > 0; }
        return m_desc ? c > 0 : c < 0;
    };
    std::sort(top.begin(), top.end(), less);
    if (m_hold && !reorder) { // the pointer is on the list: nothing jumps away from under it
        QHash<QString, int> at; for (int i = 0; i < m_rows.size(); i++) at[m_rows[i].key] = i;
        std::stable_sort(top.begin(), top.end(), [&](const Row &a, const Row &b) { if (m_view != "all" && rank(a) != rank(b)) return rank(a) < rank(b); return at.value(a.key, 1 << 20) < at.value(b.key, 1 << 20); });
    }
    QList<Row> out;
    QString kind;
    for (const Row &r : std::as_const(top)) {
        if (m_view != "all" && r.kind != kind) {
            kind = r.kind; Row h; h.header = true; h.kind = kind; h.key = "h:" + kind; h.name = kind == "app" ? "Apps" : kind == "background" ? "In the background" : "System"; h.count = std::count_if(top.begin(), top.end(), [&](const Row &x) { return x.kind == kind; }); out << h;
        }
        out << r;
        if (r.open) { auto l = kids.value(r.key); std::sort(l.begin(), l.end(), less); out << l; }
    }
    // Reuse the rows on screen: only what changed is drawn again
    if (out.size() < m_rows.size()) { beginRemoveRows({}, out.size(), m_rows.size() - 1); m_rows.resize(out.size()); endRemoveRows(); }
    const int old = m_rows.size();
    for (int i = 0; i < old; i++) if (!(m_rows[i] == out[i])) { m_rows[i] = out[i]; emit dataChanged(index(i), index(i)); }
    if (out.size() > old) { beginInsertRows({}, old, out.size() - 1); m_rows = out; endInsertRows(); }
}
void Tasks::toggle(const QString &key) { if (!m_expanded.remove(key)) m_expanded << key; rebuild(); }
int Tasks::find(const QString &key) const { for (int i = 0; i < m_rows.size(); i++) if (m_rows[i].key == key) return i; return -1; }
QVariantMap Tasks::about(const Proc &p) const
{
    static const double hz = sysconf(_SC_CLK_TCK);
    return {{"pid", p.pid}, {"cmd", p.cmd}, {"exe", p.exe}, {"comm", p.comm}, {"user", p.user}, {"age", qMax(0.0, m_now.value("uptime").toDouble() - p.start / hz)}, {"cpuTime", p.ticks / hz}};
}
QVariantMap Tasks::get(const QString &key) const
{
    const int i = find(key);
    if (i < 0 || m_rows[i].header) return {};
    const Row &r = m_rows[i];
    QVariantMap m = about(m_procs.value(r.pid));
    QVariantList ids; for (int p : r.pids) ids << p;
    m.insert(QVariantMap{{"key", r.key}, {"name", r.name}, {"sub", r.sub}, {"icon", r.icon}, {"kind", r.kind}, {"cpu", r.cpu}, {"mem", double(r.mem)}, {"disk", r.disk}, {"threads", r.threads}, {"state", r.state}, {"count", r.count}, {"mine", r.mine}, {"appId", r.appId}, {"pids", ids}});
    QStringList names; for (int p : r.pids) names << m_procs.value(p).comm;
    m["names"] = names;
    return m;
}
QVariantList Tasks::send(const QString &key, const QString &sig)
{
    const int i = find(key);
    QVariantList l;
    if (i >= 0) for (int pid : m_rows[i].pids) l << pid;
    return sendTo(l, sig);
}
QVariantList Tasks::sendTo(const QVariantList &pids, const QString &sig)
{
    const int s = sig == "KILL" ? SIGKILL : sig == "STOP" ? SIGSTOP : sig == "CONT" ? SIGCONT : SIGTERM;
    QVariantList no;
    for (const auto &v : pids) {
        const int pid = v.toInt();
        const auto p = m_procs.value(pid);
        const QByteArray st = slurp("/proc/" + QString::number(pid) + "/stat"); // make sure the number still means the same process
        if (pid <= 1 || pid == getpid() || p.pid != pid || st.mid(st.lastIndexOf(')') + 2).split(' ').value(19).toULongLong() != p.start) continue;
        if (::kill(pid, s) != 0) { if (errno == EPERM) no << pid; }
        else if (s == SIGTERM) ::kill(pid, SIGCONT); // a paused program can't close until it runs again
    }
    QTimer::singleShot(350, this, &Tasks::sample);
    return no;
}
int Tasks::alive(const QVariantList &pids) const
{
    int n = 0;
    for (const auto &v : pids) { const QByteArray st = slurp("/proc/" + v.toString() + "/stat"); if (!st.isEmpty() && st.mid(st.lastIndexOf(')') + 2, 1) != "Z") n++; }
    return n;
}
