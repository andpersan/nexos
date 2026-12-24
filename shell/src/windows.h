#pragma once
#include "qwayland-wlr-foreign-toplevel-management-unstable-v1.h"
#include <QObject>
#include <QQmlListProperty>
#include <QQuickWindow>
#include <QtWaylandClient/QWaylandClientExtension>
class Windows;
class Toplevel : public QObject, public QtWayland::zwlr_foreign_toplevel_handle_v1 {
    Q_OBJECT
    Q_PROPERTY(QString appId READ appId NOTIFY changed)
    Q_PROPERTY(QString title READ title NOTIFY changed)
    Q_PROPERTY(bool active READ active NOTIFY changed)
    Q_PROPERTY(bool minimized READ minimized NOTIFY changed)
    Q_PROPERTY(bool maximized READ maximized NOTIFY changed)
    Q_PROPERTY(bool fullscreen READ fullscreen NOTIFY changed)
public:
    Toplevel(::zwlr_foreign_toplevel_handle_v1 *h, Windows *owner);
    ~Toplevel() override;
    QString appId() const { return m_app; }
    QString title() const { return m_title; }
    bool active() const { return m_active; }
    bool minimized() const { return m_min; }
    bool maximized() const { return m_max; }
    bool fullscreen() const { return m_full; }
    Q_INVOKABLE void activate();
    Q_INVOKABLE void closeWindow() { close(); }
    Q_INVOKABLE void setMinimized(bool on) { if (on) set_minimized(); else unset_minimized(); }
    Q_INVOKABLE void setMaximized(bool on) { if (on) set_maximized(); else unset_maximized(); }
    Q_INVOKABLE void setFullscreen(bool on) { if (on) set_fullscreen(nullptr); else unset_fullscreen(); }
    Q_INVOKABLE void setIconRect(QQuickWindow *dock, int x, int y, int w, int h);
signals:
    void changed();
protected:
    void zwlr_foreign_toplevel_handle_v1_title(const QString &t) override { m_ptitle = t; }
    void zwlr_foreign_toplevel_handle_v1_app_id(const QString &t) override { m_papp = t; }
    void zwlr_foreign_toplevel_handle_v1_state(wl_array *s) override;
    void zwlr_foreign_toplevel_handle_v1_done() override;
    void zwlr_foreign_toplevel_handle_v1_closed() override;
private:
    Windows *m_owner;
    QString m_app, m_title, m_papp, m_ptitle;
    bool m_active = false, m_min = false, m_max = false, m_full = false, m_pa = false, m_pn = false, m_px = false, m_pf = false, m_shown = false;
};
class Windows : public QWaylandClientExtensionTemplate<Windows>, public QtWayland::zwlr_foreign_toplevel_manager_v1 {
    Q_OBJECT
    Q_PROPERTY(QList<QObject *> list READ list NOTIFY listChanged)
    Q_PROPERTY(QObject *active READ active NOTIFY activeChanged)
public:
    Windows();
    QList<QObject *> list() const { return m_list; }
    QObject *active() const { return m_activeWin; }
    void add(Toplevel *t);
    void remove(Toplevel *t);
    void refreshActive();
signals:
    void listChanged();
    void activeChanged();
    void opened(QObject *win);
protected:
    void zwlr_foreign_toplevel_manager_v1_toplevel(::zwlr_foreign_toplevel_handle_v1 *h) override { new Toplevel(h, this); }
private:
    QList<QObject *> m_list;
    QObject *m_activeWin = nullptr;
};
