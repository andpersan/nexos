#include "pad.h"
#include <QDir>
#include <QFileSystemWatcher>
#include <fcntl.h>
#include <linux/input.h>
#include <sys/ioctl.h>
#include <unistd.h>
static bool bit(const unsigned long *b, int n) { return b[n / (8 * sizeof(long))] >> (n % (8 * sizeof(long))) & 1; }
static QString nameOf(int c)
{
    switch (c) { case BTN_SOUTH: return "a"; case BTN_EAST: return "b"; case BTN_NORTH: return "y"; case BTN_WEST: return "x"; case BTN_TL: return "lb"; case BTN_TR: return "rb"; case BTN_TL2: return "lt"; case BTN_TR2: return "rt";
        case BTN_SELECT: return "back"; case BTN_START: return "start"; case BTN_MODE: return "home"; case BTN_DPAD_UP: return "up"; case BTN_DPAD_DOWN: return "down"; case BTN_DPAD_LEFT: return "left"; case BTN_DPAD_RIGHT: return "right"; }
    return c >= BTN_JOYSTICK && c < BTN_JOYSTICK + 4 ? QStringList{"a", "b", "x", "y"}[c - BTN_JOYSTICK] : QString();
}
Pad::Pad(QObject *p) : QObject(p)
{
    auto *w = new QFileSystemWatcher({"/dev/input"}, this); m_scan.setSingleShot(true); m_scan.setInterval(700); connect(&m_scan, &QTimer::timeout, this, &Pad::scan); connect(w, &QFileSystemWatcher::directoryChanged, &m_scan, qOverload<>(&QTimer::start));
    m_again.setInterval(130); connect(&m_again, &QTimer::timeout, this, [this] { if (m_held.contains(m_last)) emit pressed(m_last); else m_again.stop(); }); scan();   // holding an arrow repeats it
}
Pad::~Pad() { for (int f : m_dev.keys()) { delete m_dev[f].n; close(f); } }
QString Pad::name() const { return m_dev.isEmpty() ? QString() : m_dev.begin()->name; }
void Pad::scan()
{
    bool news = false;
    for (const QString &e : QDir("/dev/input").entryList({"event*"}, QDir::System)) {
        const QString path = "/dev/input/" + e; if (m_path.contains(path)) continue; const int f = open(path.toUtf8(), O_RDONLY | O_NONBLOCK | O_CLOEXEC); if (f < 0) continue;
        unsigned long k[KEY_MAX / (8 * sizeof(long)) + 1]{}, a[ABS_MAX / (8 * sizeof(long)) + 1]{}; ioctl(f, EVIOCGBIT(EV_KEY, sizeof k), k); ioctl(f, EVIOCGBIT(EV_ABS, sizeof a), a);
        if (!(bit(k, BTN_SOUTH) || bit(k, BTN_JOYSTICK)) || !(bit(a, ABS_X) || bit(k, BTN_DPAD_UP) || bit(a, ABS_HAT0X)) || bit(k, BTN_TOOL_FINGER) || bit(k, KEY_A)) { close(f); continue; }
        Dev d; char n[128]{}; ioctl(f, EVIOCGNAME(sizeof n - 1), n); d.name = QString::fromUtf8(n); for (int c : {ABS_X, ABS_Y, ABS_HAT0X, ABS_HAT0Y}) { input_absinfo i{}; if (bit(a, c) && !ioctl(f, EVIOCGABS(c), &i)) d.range[c] = {i.minimum, i.maximum}; }
        d.n = new QSocketNotifier(f, QSocketNotifier::Read, this); connect(d.n, &QSocketNotifier::activated, this, [this, f] { read(f); }); m_dev[f] = d; m_path[path] = f; news = true;
    }
    if (news) emit changed();
}
void Pad::drop(int f) { auto d = m_dev.take(f); d.n->setEnabled(false); d.n->deleteLater(); close(f); for (auto i = m_path.begin(); i != m_path.end();) i = i.value() == f ? m_path.erase(i) : ++i; for (const QString &k : QSet(m_held)) set(k, false); emit changed(); }
void Pad::set(const QString &k, bool on)
{
    if (k.isEmpty() || m_held.contains(k) == on) return;
    if (on) { m_held.insert(k); emit pressed(k); if (k == "up" || k == "down" || k == "left" || k == "right") { m_last = k; m_again.stop(); QTimer::singleShot(380, this, [this, k] { if (m_held.contains(k) && m_last == k) m_again.start(); }); } }
    else { m_held.remove(k); emit released(k); }
}
void Pad::lean(Dev &d, int c, int v)
{
    const auto r = d.range.value(c, {-1, 1}); const double x = r.second > r.first ? 2. * (v - r.first) / (r.second - r.first) - 1 : 0; const bool side = c == ABS_X || c == ABS_HAT0X; const QString was = d.axis.value(c), now = x < -.5 ? (side ? "left" : "up") : x > .5 ? (side ? "right" : "down") : QString();
    if (was != now) { d.axis[c] = now; if (!was.isEmpty()) set(was, false); set(now, true); }
}
void Pad::read(int f)
{
    input_event e[32]; ssize_t n;
    while ((n = ::read(f, e, sizeof e)) > 0) for (int i = 0; i < int(n / sizeof *e); i++) { if (e[i].type == EV_KEY && e[i].value < 2) set(nameOf(e[i].code), e[i].value); else if (e[i].type == EV_ABS && m_dev[f].range.contains(e[i].code)) lean(m_dev[f], e[i].code, e[i].value); }
    if (n == 0 || (n < 0 && errno != EAGAIN)) drop(f);
}
