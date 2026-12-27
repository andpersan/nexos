#include "guard.h"
#include <algorithm>
#include <cerrno>
#include <csignal>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <fcntl.h>
#include <memory>
#include <poll.h>
#include <set>
#include <string>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>
#include <vector>

static const std::set<std::string> FINE{"wl_compositor", "wl_subcompositor", "wl_shm", "wl_seat", "wl_output", "wl_data_device_manager", "wl_drm", "xdg_wm_base", "xdg_activation_v1", "zwp_linux_dmabuf_v1", "wp_linux_drm_syncobj_manager_v1",
    "wp_viewporter", "wp_presentation", "wp_fractional_scale_manager_v1", "wp_cursor_shape_manager_v1", "wp_tearing_control_manager_v1", "wp_single_pixel_buffer_manager_v1", "wp_content_type_manager_v1", "wp_alpha_modifier_v1", "wp_fifo_manager_v1",
    "wp_commit_timing_manager_v1", "zxdg_decoration_manager_v1", "zxdg_output_manager_v1", "org_kde_kwin_server_decoration_manager", "zwp_relative_pointer_manager_v1", "zwp_pointer_constraints_v1", "zwp_pointer_gestures_v1", "zwp_text_input_manager_v3",
    "zwp_primary_selection_device_manager_v1", "zwp_idle_inhibit_manager_v1", "zwp_tablet_manager_v2"};
struct Way { int from = -1, to = -1; std::vector<char> in, out; std::deque<int> fds; };
struct Link { Way up, down; std::set<uint32_t> regs; bool dead = false; ~Link() { for (auto *w : {&up, &down}) for (int f : w->fds) close(f); close(up.from); close(up.to); } };
static uint32_t u32(const char *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static std::string text(const char *p, size_t left) { if (left < 4) return {}; const uint32_t n = u32(p); return n < 1 || n > left - 4 ? std::string() : std::string(p + 4, n - 1); }
static bool take(Way &w)
{
    char b[65536]; alignas(cmsghdr) char c[CMSG_SPACE(sizeof(int) * 64)]; iovec v{b, sizeof b}; msghdr m{}; m.msg_iov = &v; m.msg_iovlen = 1; m.msg_control = c; m.msg_controllen = sizeof c;
    const ssize_t n = recvmsg(w.from, &m, MSG_DONTWAIT | MSG_CMSG_CLOEXEC); if (n < 0) return errno == EAGAIN || errno == EINTR; if (n == 0) return false;
    for (cmsghdr *h = CMSG_FIRSTHDR(&m); h; h = CMSG_NXTHDR(&m, h)) if (h->cmsg_level == SOL_SOCKET && h->cmsg_type == SCM_RIGHTS) { const size_t k = (h->cmsg_len - CMSG_LEN(0)) / sizeof(int); for (size_t i = 0; i < k; i++) { int f; memcpy(&f, CMSG_DATA(h) + i * sizeof(int), sizeof f); w.fds.push_back(f); } }
    w.in.insert(w.in.end(), b, b + n); return w.in.size() < 4000000;
}
// Whole messages only: object, then size and number of the message, then what's in it
static bool sift(Link &l, Way &w, bool up)
{
    size_t p = 0;
    while (w.in.size() - p >= 8) {
        const uint32_t id = u32(&w.in[p]), h = u32(&w.in[p + 4]), op = h & 0xFFFF, n = h >> 16; if (n < 8) return false; if (w.in.size() - p < n) break;
        const char *a = w.in.data() + p + 8; const size_t z = n - 8; bool pass = true;
        if (up) {
            if (id == 1 && op == 1 && z >= 4) l.regs.insert(u32(a));                                       // wl_display.get_registry
            else if (l.regs.count(id) && op == 0 && (z < 8 || !FINE.count(text(a + 4, z - 4)))) return false;   // wl_registry.bind to something it was never offered
        } else if (l.regs.count(id) && op == 0 && z >= 8 && !FINE.count(text(a + 4, z - 4))) pass = false;      // wl_registry.global
        if (pass) w.out.insert(w.out.end(), w.in.begin() + p, w.in.begin() + p + n);
        p += n;
    }
    w.in.erase(w.in.begin(), w.in.begin() + p); return true;
}
static bool give(Way &w)
{
    while (!w.out.empty()) {
        alignas(cmsghdr) char c[CMSG_SPACE(sizeof(int) * 28)]; const size_t k = std::min<size_t>(w.fds.size(), 28); iovec v{w.out.data(), w.fds.size() > 28 ? 1 : w.out.size()}; msghdr m{}; m.msg_iov = &v; m.msg_iovlen = 1;
        if (k) { m.msg_control = c; m.msg_controllen = CMSG_SPACE(sizeof(int) * k); cmsghdr *h = CMSG_FIRSTHDR(&m); h->cmsg_level = SOL_SOCKET; h->cmsg_type = SCM_RIGHTS; h->cmsg_len = CMSG_LEN(sizeof(int) * k); for (size_t i = 0; i < k; i++) memcpy(CMSG_DATA(h) + i * sizeof(int), &w.fds[i], sizeof(int)); }
        const ssize_t n = sendmsg(w.to, &m, MSG_DONTWAIT | MSG_NOSIGNAL); if (n < 0) return errno == EAGAIN || errno == EINTR;
        for (size_t i = 0; i < k; i++) { close(w.fds.front()); w.fds.pop_front(); }
        w.out.erase(w.out.begin(), w.out.begin() + n);
    }
    return true;
}
static int real()
{
    const char *r = getenv("XDG_RUNTIME_DIR"), *d = getenv("WAYLAND_DISPLAY"); if (!d || !*d) return -1; const std::string p = d[0] == '/' ? d : std::string(r ? r : "") + "/" + d;
    sockaddr_un a{}; a.sun_family = AF_UNIX; if (p.size() >= sizeof a.sun_path) return -1; strcpy(a.sun_path, p.c_str()); const int s = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0); if (connect(s, reinterpret_cast<sockaddr *>(&a), sizeof a)) { close(s); return -1; } return s;
}
int runGuard(int argc, char **argv)
{
    if (argc < 3) return 2;
    static std::string path; path = argv[2]; prctl(PR_SET_PDEATHSIG, SIGTERM); signal(SIGPIPE, SIG_IGN); const auto end = +[](int) { unlink(path.c_str()); _exit(0); }; signal(SIGTERM, end); signal(SIGINT, end);
    sockaddr_un a{}; a.sun_family = AF_UNIX; if (path.size() >= sizeof a.sun_path) return 1; strcpy(a.sun_path, path.c_str()); unlink(a.sun_path); umask(0177);
    const int s = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC | SOCK_NONBLOCK, 0); if (bind(s, reinterpret_cast<sockaddr *>(&a), sizeof a) || listen(s, 16)) return 1; puts("ready"); fflush(stdout);
    std::vector<std::unique_ptr<Link>> l;
    for (;;) {
        std::vector<pollfd> p{{s, POLLIN, 0}}; for (auto &x : l) { const short o1 = x->up.out.empty() ? 0 : POLLOUT, o2 = x->down.out.empty() ? 0 : POLLOUT; p.push_back({x->up.from, short((x->up.out.size() < 1000000 ? POLLIN : 0) | o2), 0}); p.push_back({x->up.to, short((x->down.out.size() < 1000000 ? POLLIN : 0) | o1), 0}); }
        if (poll(p.data(), p.size(), -1) < 0) { if (errno == EINTR) continue; return 1; }
        for (size_t i = 0; i < l.size(); i++) { Link &x = *l[i]; const short c = p[1 + i * 2].revents, r = p[2 + i * 2].revents;
            if (c & (POLLIN | POLLHUP | POLLERR)) if (!take(x.up) || !sift(x, x.up, true)) x.dead = true;
            if (!x.dead && r & (POLLIN | POLLHUP | POLLERR)) if (!take(x.down) || !sift(x, x.down, false)) x.dead = true;
            if (!give(x.up) || !give(x.down)) x.dead = true; }
        std::erase_if(l, [](const auto &x) { return x->dead; });
        if (p[0].revents & POLLIN) { const int c = accept4(s, nullptr, nullptr, SOCK_CLOEXEC); if (c >= 0) { const int r = real(); if (r < 0 || l.size() > 60) { close(c); if (r >= 0) close(r); } else { auto x = std::make_unique<Link>(); x->up.from = x->down.to = c; x->up.to = x->down.from = r; l.push_back(std::move(x)); } } }
    }
}
