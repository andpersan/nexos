#include "camera.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QPainter>
#include <QTimer>
#include <cmath>
#include <fcntl.h>
#include <linux/videodev2.h>
#include <poll.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
static int ask(int fd, unsigned long r, void *a) { int n; do n = ioctl(fd, r, a); while (n < 0 && errno == EINTR); return n; }
static inline int byte8(int v) { return v < 0 ? 0 : v > 255 ? 255 : v; }
static QImage fromYuyv(const uchar *d, int w, int h, int stride)
{
    QImage out(w, h, QImage::Format_RGB32);
    for (int y = 0; y < h; y++) { const uchar *s = d + y * stride; auto *o = reinterpret_cast<QRgb *>(out.scanLine(y));
        for (int x = 0; x + 1 < w; x += 2, s += 4) { const int u = s[1] - 128, v = s[3] - 128, r = (359 * v) >> 8, g = (88 * u + 183 * v) >> 8, b = (454 * u) >> 8; o[x] = qRgb(byte8(s[0] + r), byte8(s[0] - g), byte8(s[0] + b)); o[x + 1] = qRgb(byte8(s[2] + r), byte8(s[2] - g), byte8(s[2] + b)); } }
    return out;
}
void CamThread::run()
{
    const int fd = open(m_dev.toLocal8Bit().constData(), O_RDWR | O_NONBLOCK);
    if (fd < 0) { emit failed(errno == EBUSY ? "busy" : "open"); return; }
    // MJPEG gives large pictures at full speed on nearly every webcam. Plain YUYV is the fallback.
    bool mj = false, yu = false; for (v4l2_fmtdesc f{.index = 0, .type = V4L2_BUF_TYPE_VIDEO_CAPTURE}; ask(fd, VIDIOC_ENUM_FMT, &f) == 0; f.index++) { mj |= f.pixelformat == V4L2_PIX_FMT_MJPEG || f.pixelformat == V4L2_PIX_FMT_JPEG; yu |= f.pixelformat == V4L2_PIX_FMT_YUYV; }
    v4l2_format fm{}; fm.type = V4L2_BUF_TYPE_VIDEO_CAPTURE; fm.fmt.pix = {}; fm.fmt.pix.width = mj ? 1280 : 640; fm.fmt.pix.height = mj ? 720 : 480; fm.fmt.pix.pixelformat = mj ? V4L2_PIX_FMT_MJPEG : V4L2_PIX_FMT_YUYV; fm.fmt.pix.field = V4L2_FIELD_NONE;
    const bool set = (mj || yu) && ask(fd, VIDIOC_S_FMT, &fm) == 0; const auto pf = fm.fmt.pix.pixelformat;
    if (!set || (pf != V4L2_PIX_FMT_MJPEG && pf != V4L2_PIX_FMT_JPEG && pf != V4L2_PIX_FMT_YUYV)) { emit failed(errno == EBUSY ? "busy" : "format"); close(fd); return; }
    v4l2_streamparm sp{}; sp.type = V4L2_BUF_TYPE_VIDEO_CAPTURE; sp.parm.capture.timeperframe = {1, 30}; ask(fd, VIDIOC_S_PARM, &sp);
    v4l2_requestbuffers rq{}; rq.count = 4; rq.type = V4L2_BUF_TYPE_VIDEO_CAPTURE; rq.memory = V4L2_MEMORY_MMAP; void *m[8] = {}; size_t len[8] = {}; unsigned n = 0;
    if (ask(fd, VIDIOC_REQBUFS, &rq) == 0) for (; n < rq.count && n < 8; n++) { v4l2_buffer b{}; b.type = rq.type; b.memory = rq.memory; b.index = n; if (ask(fd, VIDIOC_QUERYBUF, &b) < 0) break; m[n] = mmap(nullptr, b.length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, b.m.offset); if (m[n] == MAP_FAILED) break; len[n] = b.length; ask(fd, VIDIOC_QBUF, &b); }
    int type = V4L2_BUF_TYPE_VIDEO_CAPTURE; const bool on = n > 0 && ask(fd, VIDIOC_STREAMON, &type) == 0; if (!on) emit failed(errno == EBUSY ? "busy" : "stream");
    int still = 0;
    while (on && !m_end) {
        pollfd p{fd, POLLIN, 0}; const int r = poll(&p, 1, 400); if (r <= 0) { if (++still > 15) { emit failed("silent"); break; } continue; }
        v4l2_buffer b{}; b.type = V4L2_BUF_TYPE_VIDEO_CAPTURE; b.memory = V4L2_MEMORY_MMAP; if (ask(fd, VIDIOC_DQBUF, &b) < 0) { if (errno == EAGAIN) continue; emit failed("gone"); break; }
        still = 0; if (!busy) { const auto *d = static_cast<const uchar *>(m[b.index]); const QImage i = pf == V4L2_PIX_FMT_YUYV ? (b.bytesused >= fm.fmt.pix.bytesperline * fm.fmt.pix.height ? fromYuyv(d, fm.fmt.pix.width, fm.fmt.pix.height, fm.fmt.pix.bytesperline) : QImage()) : QImage::fromData(d, int(b.bytesused), "JPG").convertToFormat(QImage::Format_RGB32); if (!i.isNull()) { busy = true; emit frame(i); } }
        ask(fd, VIDIOC_QBUF, &b);
    }
    if (on) ask(fd, VIDIOC_STREAMOFF, &type);
    for (unsigned i = 0; i < n; i++) munmap(m[i], len[i]);
    close(fd);
}
Camera::Camera(QQuickItem *p) : QQuickPaintedItem(p) { connect(this, &Camera::changed, this, [this] { update(); }); refresh(); }
Camera::~Camera() { endFilm(); if (m_film) m_film->waitForFinished(4000); if (m_cam) { m_cam->disconnect(this); m_cam->end(); m_cam->wait(3000); } }
void Camera::refresh()
{
    QVariantList l; for (const auto &e : QDir("/dev").entryList({"video*"}, QDir::System, QDir::Name)) {
        const QString d = "/dev/" + e; const int fd = open(d.toLocal8Bit().constData(), O_RDWR | O_NONBLOCK); if (fd < 0) continue; v4l2_capability c{}; const bool ok = ask(fd, VIDIOC_QUERYCAP, &c) == 0; close(fd);
        const auto caps = c.capabilities & V4L2_CAP_DEVICE_CAPS ? c.device_caps : c.capabilities; if (!ok || !(caps & V4L2_CAP_VIDEO_CAPTURE) || !(caps & V4L2_CAP_STREAMING)) continue;
        QString n = QString::fromUtf8(reinterpret_cast<const char *>(c.card)); l << QVariantMap{{"path", d}, {"name", n.section(':', 0, 0).trimmed()}}; }
    if (l != m_devs) { m_devs = l; emit devicesChanged(); }
    bool there = false; for (const auto &d : std::as_const(m_devs)) there |= d.toMap()["path"] == m_dev;
    if (!there) setDevice(m_devs.isEmpty() ? QString() : m_devs.first().toMap()["path"].toString());
}
void Camera::setDevice(const QString &d)
{
    if (d == m_dev && (m_cam || d.isEmpty())) return;
    if (m_cam) { m_cam->disconnect(this); m_cam->end(); connect(m_cam, &QThread::finished, m_cam, &QObject::deleteLater); m_cam = nullptr; }
    m_dev = d; m_raw = {}; m_now = {}; m_error.clear();
    if (!d.isEmpty()) {
        m_cam = new CamThread(d, nullptr);
        connect(m_cam, &CamThread::frame, this, &Camera::take);
        connect(m_cam, &CamThread::failed, this, [this](const QString &w) { m_error = w; m_raw = {}; m_now = {}; if (m_cam) { m_cam->end(); connect(m_cam, &QThread::finished, m_cam, &QObject::deleteLater); m_cam = nullptr; } endFilm(); emit changed(); });
        m_cam->start();
    }
    emit devicesChanged(); emit changed();
}
void Camera::take(const QImage &i)
{
    const bool first = m_raw.isNull(); m_raw = m_flip ? i.mirrored(true, false) : i;
    if (!m_wall) m_now = apply(m_raw, m_effect);
    if (m_film && m_film->state() == QProcess::Running && m_film->bytesToWrite() < 3LL * m_filmSize.width() * m_filmSize.height() * 4) { const QImage f = (m_now.size() == m_filmSize ? m_now : m_now.scaled(m_filmSize)).convertToFormat(QImage::Format_RGB32); m_film->write(reinterpret_cast<const char *>(f.constBits()), f.sizeInBytes()); }
    update(); if (first) emit changed();
    if (auto *c = qobject_cast<CamThread *>(sender())) c->busy = false;
}
QStringList Camera::effects() const { return {"none", "mono", "sepia", "cool", "vivid", "comic", "heat", "dream", "fisheye", "swirl", "twins", "blocks"}; }
QImage Camera::apply(const QImage &in, const QString &fx)
{
    if (fx == "none" || in.isNull()) return in;
    const int w = in.width(), h = in.height(); QImage out(w, h, QImage::Format_RGB32);
    if (fx == "blocks") return in.scaled(qMax(1, w / 16), qMax(1, h / 16), Qt::IgnoreAspectRatio, Qt::SmoothTransformation).scaled(w, h, Qt::IgnoreAspectRatio, Qt::FastTransformation);
    if (fx == "dream") { const QImage soft = in.scaled(w / 12 + 1, h / 12 + 1, Qt::IgnoreAspectRatio, Qt::SmoothTransformation).scaled(w, h, Qt::IgnoreAspectRatio, Qt::SmoothTransformation); out = in.copy(); QPainter p(&out); p.setCompositionMode(QPainter::CompositionMode_Screen); p.setOpacity(.55); p.drawImage(0, 0, soft); return out; }
    if (fx == "fisheye" || fx == "swirl" || fx == "twins") {
        // where each point comes from is worked out once per size
        static QHash<QString, QList<int>> maps; auto &m = maps[fx + QString::number(w) + "x" + QString::number(h)];
        if (m.isEmpty()) { m.resize(w * h); const double cx = w / 2., cy = h / 2., R = std::min(w, h) * .62;
            for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { double sx = x, sy = y; const double dx = x - cx, dy = y - cy, r = std::hypot(dx, dy);
                if (fx == "twins") sx = x < cx ? x : w - 1 - x; else if (r < R && r > .5) { const double q = r / R; if (fx == "fisheye") { const double k = std::pow(q, .85); sx = cx + dx * k; sy = cy + dy * k; } else { const double a = std::pow(1 - q, 2) * 2.6, c = std::cos(a), s = std::sin(a); sx = cx + dx * c - dy * s; sy = cy + dx * s + dy * c; } }
                m[y * w + x] = qBound(0, int(sy), h - 1) * w + qBound(0, int(sx), w - 1); }
            if (maps.size() > 12) { const auto keep = m; maps.clear(); return apply(in, fx); } }
        const auto *s = reinterpret_cast<const QRgb *>(in.constBits()); auto *o = reinterpret_cast<QRgb *>(out.bits()); if (in.bytesPerLine() != w * 4) return in; const int *k = m.constData(); for (int i = 0; i < w * h; i++) o[i] = s[k[i]]; return out;
    }
    static const auto heat = [] { QList<QRgb> t(256); const QColor c[6] = {QColor(8, 6, 40), QColor(74, 16, 140), QColor(204, 40, 110), QColor(250, 120, 30), QColor(255, 220, 60), QColor(255, 255, 240)}; for (int i = 0; i < 256; i++) { const double p = i / 255. * 5; const int a = std::min(4, int(p)); const double f = p - a; t[i] = qRgb(int(c[a].red() * (1 - f) + c[a + 1].red() * f), int(c[a].green() * (1 - f) + c[a + 1].green() * f), int(c[a].blue() * (1 - f) + c[a + 1].blue() * f)); } return t; }();
    const int k = fx == "mono" ? 0 : fx == "sepia" ? 1 : fx == "cool" ? 2 : fx == "vivid" ? 3 : fx == "comic" ? 4 : 5;
    for (int y = 0; y < h; y++) { const auto *s = reinterpret_cast<const QRgb *>(in.constScanLine(y)); const auto *n = reinterpret_cast<const QRgb *>(in.constScanLine(std::min(h - 1, y + 2))); auto *o = reinterpret_cast<QRgb *>(out.scanLine(y));
        for (int x = 0; x < w; x++) { const int r = qRed(s[x]), g = qGreen(s[x]), b = qBlue(s[x]), l = (r * 77 + g * 151 + b * 28) >> 8;
            switch (k) {
            case 0: { const int v = byte8((l - 128) * 9 / 8 + 128); o[x] = qRgb(v, v, v); break; }
            case 1: o[x] = qRgb(byte8(l * 9 / 8 + 14), byte8(l * 15 / 16), byte8(l * 11 / 16)); break;
            case 2: o[x] = qRgb(byte8(r * 13 / 16), byte8(g), byte8(b * 19 / 16 + 10)); break;
            case 3: o[x] = qRgb(byte8(l + (r - l) * 27 / 16), byte8(l + (g - l) * 27 / 16), byte8(l + (b - l) * 27 / 16)); break;
            case 4: { const QRgb e = s[std::min(w - 1, x + 2)]; const int d = std::abs(l - ((qRed(e) * 77 + qGreen(e) * 151 + qBlue(e) * 28) >> 8)) + std::abs(l - ((qRed(n[x]) * 77 + qGreen(n[x]) * 151 + qBlue(n[x]) * 28) >> 8)); if (d > 34) o[x] = qRgb(18, 20, 30); else { const auto q = [](int v) { return byte8((v + 26) / 52 * 52); }; o[x] = qRgb(q(byte8(l + (r - l) * 3 / 2)), q(byte8(l + (g - l) * 3 / 2)), q(byte8(l + (b - l) * 3 / 2))); } break; }
            default: o[x] = heat[l]; } } }
    return out;
}
void Camera::paint(QPainter *p)
{
    const QRectF r(0, 0, width(), height()); p->fillRect(r, QColor("#0B0D12")); if (m_raw.isNull()) return;
    const auto put = [&](const QImage &i, const QRectF &to) { const double k = std::max(to.width() / i.width(), to.height() / i.height()); const QSizeF s(to.width() / k, to.height() / k); p->drawImage(to, i, QRectF((i.width() - s.width()) / 2, (i.height() - s.height()) / 2, s.width(), s.height())); };
    if (m_wall) { const QStringList l = effects(); const double w = (r.width() - 6) / 4, h = (r.height() - 4) / 3; const QImage s = m_raw.scaled(int(w), int(w) * m_raw.height() / m_raw.width(), Qt::IgnoreAspectRatio, Qt::FastTransformation); for (int i = 0; i < l.size(); i++) put(apply(s, l[i]), {(i % 4) * (w + 2), (i / 4) * (h + 2), w, h}); return; }
    p->setRenderHint(QPainter::SmoothPixmapTransform, true); if (m_now.isNull()) m_now = apply(m_raw, m_effect); put(m_now, r);
}
bool Camera::snap(const QString &path) { if (m_raw.isNull()) return false; QDir().mkpath(QFileInfo(path).path()); return apply(m_raw, m_effect).save(path, "JPG", 92); }
bool Camera::film(const QString &path, bool sound)
{
    if (m_film || m_raw.isNull()) return false; QDir().mkpath(QFileInfo(path).path());
    m_path = path; m_filmSize = QSize(m_raw.width() / 2 * 2, m_raw.height() / 2 * 2); m_film = new QProcess(this);
    QStringList a{"-v", "error", "-y", "-use_wallclock_as_timestamps", "1", "-f", "rawvideo", "-pix_fmt", "bgr0", "-s", QString("%1x%2").arg(m_filmSize.width()).arg(m_filmSize.height()), "-i", "-"};
    if (sound) a << "-use_wallclock_as_timestamps" << "1" << "-thread_queue_size" << "512" << "-f" << "pulse" << "-i" << "default" << "-c:a" << "aac" << "-b:a" << "128k" << "-af" << "aresample=async=1";
    a << "-r" << "30" << "-c:v" << "libx264" << "-preset" << "veryfast" << "-crf" << "22" << "-pix_fmt" << "yuv420p" << "-movflags" << "+faststart" << path;
    connect(m_film, &QProcess::finished, this, [this] { auto *f = m_film; m_film = nullptr; f->deleteLater(); emit changed(); emit filmed(m_path, QFileInfo(m_path).size() > 1000); });
    connect(m_film, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) { if (e != QProcess::FailedToStart || !m_film) return; m_film->deleteLater(); m_film = nullptr; emit changed(); emit filmed(m_path, false); });
    m_film->setProcessChannelMode(QProcess::ForwardedErrorChannel); m_film->start("ffmpeg", a); emit changed(); return true;
}
void Camera::endFilm() { if (!m_film || m_film->state() != QProcess::Running) return; m_film->closeWriteChannel(); QTimer::singleShot(250, m_film, [f = m_film] { f->terminate(); }); } // the end of the pictures, then the end of the sound
