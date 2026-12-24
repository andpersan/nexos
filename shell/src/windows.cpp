#include "windows.h"
#include <QGuiApplication>
#include <qpa/qplatformnativeinterface.h>
Toplevel::Toplevel(::zwlr_foreign_toplevel_handle_v1 *h, Windows *o) : QObject(o), QtWayland::zwlr_foreign_toplevel_handle_v1(h), m_owner(o) {}
Toplevel::~Toplevel() { destroy(); }
void Toplevel::activate()
{
    if (m_min) unset_minimized();
    if (auto *wl = qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>()) zwlr_foreign_toplevel_handle_v1::activate(wl->seat());
}
void Toplevel::setIconRect(QQuickWindow *dock, int x, int y, int w, int h)
{
    if (!dock || !dock->handle()) return;
    if (auto *s = static_cast<wl_surface *>(qGuiApp->platformNativeInterface()->nativeResourceForWindow("surface", dock))) set_rectangle(s, x, y, w, h);
}
void Toplevel::zwlr_foreign_toplevel_handle_v1_state(wl_array *s)
{
    m_pa = m_pn = m_px = m_pf = false;
    auto *v = static_cast<uint32_t *>(s->data);
    for (size_t i = 0; i < s->size / 4; i++) {
        if (v[i] == state_maximized) m_px = true;
        if (v[i] == state_minimized) m_pn = true;
        if (v[i] == state_activated) m_pa = true;
        if (v[i] == state_fullscreen) m_pf = true;
    }
}
void Toplevel::zwlr_foreign_toplevel_handle_v1_done()
{
    m_app = m_papp; m_title = m_ptitle; m_active = m_pa && !m_pn; m_min = m_pn; m_max = m_px; m_full = m_pf;
    if (!m_shown && !m_app.isEmpty()) { m_shown = true; m_owner->add(this); }
    emit changed();
    m_owner->refreshActive();
}
void Toplevel::zwlr_foreign_toplevel_handle_v1_closed() { m_active = false; m_owner->remove(this); deleteLater(); }

Windows::Windows() : QWaylandClientExtensionTemplate<Windows>(3) { initialize(); }
void Windows::add(Toplevel *t) { m_list.append(t); emit listChanged(); emit opened(t); }
void Windows::remove(Toplevel *t) { m_list.removeAll(t); if (m_activeWin == t) { m_activeWin = nullptr; emit activeChanged(); } emit listChanged(); refreshActive(); }
void Windows::refreshActive()
{
    QObject *a = nullptr;
    for (auto *o : m_list) if (static_cast<Toplevel *>(o)->active()) a = o;
    if (a != m_activeWin) { m_activeWin = a; emit activeChanged(); }
}
