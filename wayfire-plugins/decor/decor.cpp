// Nexos windows: title bar with three round buttons on the left, rounded corners and a soft shadow.
// The way a decoration hooks into Wayfire follows Wayfire's own decoration plugin (MIT).
#define GLM_FORCE_RADIANS
#include <cairo.h>
#include <linux/input-event-codes.h>
#include <pango/pangocairo.h>
#include <wayfire/core.hpp>
#include <wayfire/matcher.hpp>
#include <wayfire/nonstd/wlroots-full.hpp>
#include <wayfire/opengl.hpp>
#include <wayfire/output.hpp>
#include <wayfire/output-layout.hpp>
#include <cstring>
#include <wayfire/plugin.hpp>
#include <wayfire/plugins/common/cairo-util.hpp>
#include <wayfire/plugins/common/simple-texture.hpp>
#include <wayfire/plugins/common/shared-core-data.hpp>
#include <wayfire/plugins/ipc/ipc-method-repository.hpp>
#include <wayfire/seat.hpp>
#include <wayfire/idle.hpp>
#include <wayfire/view.hpp>
#include <chrono>
#include <map>
#include <memory>
#include <wayfire/scene-input.hpp>
#include <wayfire/scene-operations.hpp>
#include <wayfire/scene-render.hpp>
#include <wayfire/signal-definitions.hpp>
#include <wayfire/toplevel-view.hpp>
#include <wayfire/toplevel.hpp>
#include <wayfire/txn/transaction-manager.hpp>
#include <wayfire/view-transform.hpp>
#include <wayfire/window-manager.hpp>
#include <wayfire/workarea.hpp>
#include <wayfire/workspace-set.hpp>

namespace
{
struct style_t
{
    wf::option_wrapper_t<std::string> font{"nexos-decor/font"};
    wf::option_wrapper_t<int> title_height{"nexos-decor/title_height"};
    wf::option_wrapper_t<int> radius{"nexos-decor/corner_radius"};
    wf::option_wrapper_t<int> shadow{"nexos-decor/shadow_radius"};
    wf::option_wrapper_t<double> shadow_alpha{"nexos-decor/shadow_alpha"};
    wf::option_wrapper_t<bool> right{"nexos-decor/buttons_right"};
    wf::option_wrapper_t<std::string> look{"nexos-decor/buttons_style"}; // color, gray or symbols
    wf::option_wrapper_t<wf::color_t> active{"nexos-decor/active_color"};
    wf::option_wrapper_t<wf::color_t> inactive{"nexos-decor/inactive_color"};
    wf::option_wrapper_t<wf::color_t> text{"nexos-decor/text_color"};
    wf::option_wrapper_t<wf::color_t> line{"nexos-decor/line_color"};
    wf::option_wrapper_t<wf::color_t> edge{"nexos-decor/edge_color"};
};

style_t *style = nullptr;

constexpr int EDGE_REACH   = 7;  // how far outside the window the resize edge reaches
constexpr int BDIA  = 13; // button diameter
constexpr int BX0  = 14; // first button
constexpr int BSTEP = 21; // distance between buttons

enum btn_t { NONE = -1, CLOSE = 0, MINIMIZE = 1, ZOOM = 2 };

bool is_maximized(wayfire_toplevel_view v)
{
    return v->toplevel()->current().tiled_edges == wf::TILED_EDGES_ALL;
}

// ------------------------------------------------------------------ corners and shadow
class round_node_t : public wf::scene::transformer_base_node_t
{
  public:
    std::weak_ptr<wf::toplevel_view_interface_t> _view;
    explicit round_node_t(wayfire_toplevel_view view) : transformer_base_node_t(false)
    {
        _view = view->weak_from_this();
    }

    std::string stringify() const override { return "nexos-round"; }

    bool flat() const
    {
        auto v = _view.lock();
        return !v || v->toplevel()->current().fullscreen || is_maximized({v});
    }

    wf::geometry_t window_box()
    {
        auto v = _view.lock();
        return v ? v->get_geometry() : get_children_bounding_box();
    }

    wf::geometry_t get_bounding_box() override
    {
        auto b = get_children_bounding_box();
        if (flat() || (style->shadow <= 0))
        {
            return b;
        }

        int m = style->shadow * 1.45;
        return {b.x - m, b.y - m, b.width + 2 * m, b.height + 2 * m};
    }

    static OpenGL::program_t& program()
    {
        static OpenGL::program_t *prog = nullptr;
        if (!prog)
        {
            prog = new OpenGL::program_t{};
            prog->compile(R"(#version 100
attribute highp vec2 position;
uniform mat4 mvp;
uniform highp vec4 inner;
varying highp vec2 pos;
varying highp vec2 uvpos;
void main() {
    gl_Position = mvp * vec4(position, 0.0, 1.0);
    pos = position;
    uvpos = vec2((position.x - inner.x) / inner.z, 1.0 - (position.y - inner.y) / inner.w);
})", R"(#version 100
@builtin_ext@
precision highp float;
@builtin@
varying highp vec2 pos;
varying highp vec2 uvpos;
uniform vec4 box;
uniform float radius;
uniform float px;
uniform float srad;
uniform float salpha;
uniform vec4 edge;
float sdf(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
}
void main() {
    vec2 h = box.zw * 0.5;
    vec2 c = box.xy + h;
    float d = sdf(pos - c, h, radius);
    float inside = clamp(0.5 - d * px, 0.0, 1.0);
    vec4 col = vec4(0.0);
    if (inside > 0.0) {
        col = get_pixel(uvpos) * inside;
        if (d > -2.0) {
            float e = clamp(1.0 - abs(d + 0.5) * px, 0.0, 1.0) * edge.a;
            col = mix(col, vec4(edge.rgb, 1.0) * col.a, e);
        }
    }
    if (inside < 1.0 && salpha > 0.0) {
        float s1 = 1.0 - clamp((sdf(pos - c - vec2(0.0, srad * 0.32), h, radius + 6.0) + srad * 0.35) / (srad * 1.35), 0.0, 1.0);
        float s2 = 1.0 - clamp(d / 5.0, 0.0, 1.0);
        float s = s1 * s1 * salpha + s2 * s2 * 0.10;
        col += vec4(0.0, 0.0, 0.0, s) * (1.0 - inside);
    }
    gl_FragColor = col;
})");
        }

        return *prog;
    }

    void gen_render_instances(std::vector<wf::scene::render_instance_uptr>& instances,
        wf::scene::damage_callback push_damage, wf::output_t *shown_on) override;
};

class round_instance_t : public wf::scene::transformer_render_instance_t<round_node_t>
{
  public:
    using transformer_render_instance_t::transformer_render_instance_t;

    void render(const wf::render_target_t& target, const wf::region_t& region) override
    {
        auto inner = self->get_children_bounding_box();
        auto tex   = get_texture(target.scale);
        OpenGL::render_begin(target);
        if (self->flat())
        {
            for (auto& box : region)
            {
                target.logic_scissor(wlr_box_from_pixman_box(box));
                OpenGL::render_texture(tex, target, inner);
            }

            OpenGL::render_end();
            return;
        }

        auto v = self->_view.lock();
        const bool active = v && v->activated;
        auto win = self->window_box();
        auto bb  = self->get_bounding_box();
        const float x1 = bb.x, y1 = bb.y, x2 = bb.x + bb.width, y2 = bb.y + bb.height;
        const float verts[] = {x1, y1, x2, y1, x2, y2, x1, y2};
        auto& p = round_node_t::program();
        p.use(tex.type);
        p.set_active_texture(tex);
        p.attrib_pointer("position", 2, 0, verts);
        p.uniformMatrix4f("mvp", target.get_orthographic_projection());
        p.uniform4f("inner", {inner.x, inner.y, inner.width, inner.height});
        p.uniform4f("box", {win.x, win.y, win.width, win.height});
        p.uniform1f("radius", (float)(int)style->radius);
        p.uniform1f("px", target.scale);
        p.uniform1f("srad", (float)std::max(1, (int)style->shadow) * (active ? 1.0f : 0.7f));
        p.uniform1f("salpha", style->shadow > 0 ? (float)(double)style->shadow_alpha * (active ? 1.0f : 0.6f) : 0.0f);
        wf::color_t e = style->edge;
        p.uniform4f("edge", {e.r, e.g, e.b, e.a});
        GL_CALL(glEnable(GL_BLEND));
        GL_CALL(glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA));
        for (auto& box : region)
        {
            target.logic_scissor(wlr_box_from_pixman_box(box));
            GL_CALL(glDrawArrays(GL_TRIANGLE_FAN, 0, 4));
        }

        p.deactivate();
        OpenGL::render_end();
    }
};

void round_node_t::gen_render_instances(std::vector<wf::scene::render_instance_uptr>& instances,
    wf::scene::damage_callback push_damage, wf::output_t *shown_on)
{
    instances.push_back(std::make_unique<round_instance_t>(this, push_damage, shown_on));
}

// ------------------------------------------------------------------ title bar
class title_node_t : public wf::scene::node_t, public wf::pointer_interaction_t, public wf::touch_interaction_t
{
    std::weak_ptr<wf::toplevel_view_interface_t> _view;
    wf::simple_texture_t tex;
    std::string drawn_key;
    wf::pointf_t cur{-100, -100};
    btn_t pressed   = NONE;
    bool hover_btns = false, grabbed = false, was_double = false;
    uint32_t last_press = 0;
    wf::signal::connection_t<wf::view_title_changed_signal> on_title = [=] (auto) { damage(); };

  public:
    wf::dimensions_t size{0, 0};

    explicit title_node_t(wayfire_toplevel_view view) : node_t(false)
    {
        _view = view->weak_from_this();
        view->connect(&on_title);
    }

    ~title_node_t()
    {
        OpenGL::render_begin();
        tex.release();
        OpenGL::render_end();
    }

    std::string stringify() const override { return "nexos-titlebar"; }

    int title_h() const
    {
        auto v = _view.lock();
        return (!v || v->toplevel()->current().fullscreen) ? 0 : (int)style->title_height;
    }

    void damage() { wf::scene::damage_node(shared_from_this(), get_bounding_box()); }

    // Surface contents start at (0, 0); the title bar sits right above them.
    wf::geometry_t get_bounding_box() override { return {0, -title_h(), size.width, title_h()}; }

    bool dialog() const
    {
        auto v = _view.lock();
        return v && v->parent;
    }

    // Middle of a button. On the right the order is the one people know from Windows: minimize, zoom, close.
    double button_x(int i, double width) const
    {
        static const int place[3] = {0, 2, 1};
        return style->right ? width - BX0 - BDIA / 2.0 - place[i] * BSTEP : BX0 + BDIA / 2.0 + i * BSTEP;
    }

    btn_t button_at(wf::pointf_t p) const
    {
        double cy = title_h() / 2.0;
        for (int i = 0; i < 3; i++)
        {
            if (dialog() && (i != CLOSE)) { continue; }
            double cx = button_x(i, size.width);
            if (std::hypot(p.x - cx, p.y - cy) <= BDIA / 2.0 + 3.5) { return (btn_t)i; }
        }

        return NONE;
    }

    bool resizable() const
    {
        auto v = _view.lock();
        return v && !is_maximized({v}) && !v->toplevel()->current().fullscreen;
    }

    // p is relative to the outer top-left corner of the window
    uint32_t edges_at(wf::pointf_t p) const
    {
        if (!resizable()) { return 0; }
        uint32_t e = 0;
        const int corner = 16;
        bool left = p.x < 0, right = p.x >= size.width, top = p.y < 2, bottom = p.y >= size.height;
        if (!(left || right || top || bottom)) { return 0; }
        if (left || (p.x < corner && (top || bottom))) { e |= WLR_EDGE_LEFT; }
        if (right || (p.x >= size.width - corner && (top || bottom))) { e |= WLR_EDGE_RIGHT; }
        if (top || (p.y < corner && (left || right))) { e |= WLR_EDGE_TOP; }
        if (bottom || (p.y >= size.height - corner && (left || right))) { e |= WLR_EDGE_BOTTOM; }
        return e;
    }

    std::optional<wf::scene::input_node_t> find_node_at(const wf::pointf_t& at) override
    {
        auto v = _view.lock();
        if (!v || !v->is_mapped() || (title_h() == 0)) { return {}; }
        wf::pointf_t p{at.x, at.y + title_h()};
        int g = resizable() ? EDGE_REACH : 0;
        bool in_title = p.x >= 0 && p.x < size.width && p.y >= 0 && p.y < title_h();
        bool in_outer = p.x >= -g && p.x < size.width + g && p.y >= -g && p.y < size.height + g;
        bool in_win   = p.x >= 0 && p.x < size.width && p.y >= 0 && p.y < size.height;
        if (in_title || (in_outer && !in_win))
        {
            return wf::scene::input_node_t{.node = this, .local_coords = p};
        }

        return {};
    }

    wf::pointer_interaction_t& pointer_interaction() override { return *this; }
    wf::touch_interaction_t& touch_interaction() override { return *this; }

    void redraw(float scale)
    {
        auto v = _view.lock();
        if (!v) { return; }
        int w = size.width * scale, h = title_h() * scale;
        std::string key = std::to_string(w) + "x" + std::to_string(h) + (v->activated ? "a" : "i") +
            (hover_btns ? "h" : "-") + std::to_string(pressed) + (dialog() ? "d" : "w") + (std::string)style->font +
            (style->right ? "R" : "L") + (std::string)style->look + std::to_string(((wf::color_t)style->active).r) + std::to_string(((wf::color_t)style->text).r) + v->get_title();
        if ((key == drawn_key) || (w <= 0) || (h <= 0)) { return; }
        drawn_key = key;

        auto surf = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, w, h);
        auto cr   = cairo_create(surf);
        cairo_scale(cr, scale, scale);
        const double W = size.width, H = title_h();
        wf::color_t bg = v->activated ? style->active : style->inactive;
        cairo_set_source_rgba(cr, bg.r, bg.g, bg.b, bg.a);
        cairo_paint(cr);
        wf::color_t ln = style->line;
        cairo_set_source_rgba(cr, ln.r, ln.g, ln.b, ln.a);
        cairo_rectangle(cr, 0, H - 1, W, 1);
        cairo_fill(cr);

        static const double col[3][3] = {{1.00, 0.40, 0.36}, {1.00, 0.74, 0.22}, {0.20, 0.79, 0.38}};
        wf::color_t tc = style->text;
        const std::string look = style->look;
        const bool symbols = look == "symbols", gray = look == "gray";
        for (int i = 0; i < 3; i++)
        {
            const double cx = button_x(i, W), cy = H / 2.0;
            const bool off  = dialog() && (i != CLOSE);
            const bool lit  = (v->activated || hover_btns) && !off;
            cairo_new_path(cr);
            if (symbols)
            {
                if (off) { continue; }
                if ((pressed == i) || hover_btns)
                {
                    cairo_arc(cr, cx, cy, BDIA / 2.0 + 2.5, 0, 2 * M_PI);
                    cairo_set_source_rgba(cr, tc.r, tc.g, tc.b, pressed == i ? 0.24 : 0.10);
                    cairo_fill(cr);
                }
            } else
            {
            cairo_arc(cr, cx, cy, BDIA / 2.0, 0, 2 * M_PI);
            if (lit && gray)
            {
                cairo_set_source_rgba(cr, tc.r, tc.g, tc.b, pressed == i ? 0.60 : 0.38);
                cairo_fill_preserve(cr);
                cairo_set_source_rgba(cr, 0, 0, 0, 0.05);
            } else if (lit)
            {
                double k = pressed == i ? 0.78 : 1.0;
                cairo_set_source_rgb(cr, col[i][0] * k, col[i][1] * k, col[i][2] * k);
                cairo_fill_preserve(cr);
                cairo_set_source_rgba(cr, 0, 0, 0, 0.14);
            } else
            {
                cairo_set_source_rgba(cr, tc.r, tc.g, tc.b, 0.16);
                cairo_fill_preserve(cr);
                cairo_set_source_rgba(cr, 0, 0, 0, 0.05);
            }

            cairo_set_line_width(cr, 0.8);
            cairo_stroke(cr);
            }

            if ((hover_btns || symbols) && !off)
            {
                if (symbols) { cairo_set_source_rgba(cr, tc.r, tc.g, tc.b, v->activated || hover_btns ? 0.85 : 0.38); } else { cairo_set_source_rgba(cr, 0, 0, 0, 0.58); }
                cairo_set_line_width(cr, symbols ? 1.3 : 1.5);
                cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
                const double r = symbols ? 3.6 : 2.5;
                if (i == CLOSE)
                {
                    cairo_move_to(cr, cx - r, cy - r); cairo_line_to(cr, cx + r, cy + r);
                    cairo_move_to(cr, cx + r, cy - r); cairo_line_to(cr, cx - r, cy + r);
                } else
                {
                    cairo_move_to(cr, cx - r - .6, cy); cairo_line_to(cr, cx + r + .6, cy);
                    if (i == ZOOM) { cairo_move_to(cr, cx, cy - r - .6); cairo_line_to(cr, cx, cy + r + .6); }
                }

                cairo_stroke(cr);
            }
        }

        auto layout = pango_cairo_create_layout(cr);
        auto font   = pango_font_description_from_string(((std::string)style->font).c_str());
        pango_layout_set_font_description(layout, font);
        pango_font_description_free(font);
        pango_layout_set_text(layout, v->get_title().c_str(), -1);
        pango_layout_set_ellipsize(layout, PANGO_ELLIPSIZE_MIDDLE);
        pango_layout_set_single_paragraph_mode(layout, true);
        const double pad = BX0 + 3 * BSTEP + 10;
        pango_layout_set_width(layout, std::max(0.0, W - 2 * pad) * PANGO_SCALE);
        pango_layout_set_alignment(layout, PANGO_ALIGN_CENTER);
        int tw, th;
        pango_layout_get_pixel_size(layout, &tw, &th);
        cairo_set_source_rgba(cr, tc.r, tc.g, tc.b, v->activated ? 0.92 : 0.45);
        cairo_move_to(cr, pad, (H - th) / 2.0);
        if (W > 2 * pad + 20) { pango_cairo_show_layout(cr, layout); }
        g_object_unref(layout);
        cairo_destroy(cr);
        OpenGL::render_begin();
        cairo_surface_upload_to_texture(surf, tex);
        OpenGL::render_end();
        cairo_surface_destroy(surf);
    }

    class instance_t : public wf::scene::render_instance_t
    {
        std::shared_ptr<title_node_t> self;
        wf::scene::damage_callback push;
        wf::signal::connection_t<wf::scene::node_damage_signal> on_damage =
            [=] (wf::scene::node_damage_signal *ev) { push(ev->region); };

      public:
        instance_t(title_node_t *s, wf::scene::damage_callback push) : push(push)
        {
            self = std::dynamic_pointer_cast<title_node_t>(s->shared_from_this());
            s->connect(&on_damage);
        }

        void schedule_instructions(std::vector<wf::scene::render_instruction_t>& out,
            const wf::render_target_t& target, wf::region_t& damage) override
        {
            wf::region_t ours = damage & self->get_bounding_box();
            if (!ours.empty())
            {
                out.push_back(wf::scene::render_instruction_t{.instance = this, .target = target, .damage = std::move(ours)});
            }
        }

        void render(const wf::render_target_t& target, const wf::region_t& region) override
        {
            self->redraw(target.scale);
            OpenGL::render_begin(target);
            for (const auto& box : region)
            {
                target.logic_scissor(wlr_box_from_pixman_box(box));
                OpenGL::render_texture(self->tex.tex, target, self->get_bounding_box(), glm::vec4(1.0f),
                    OpenGL::TEXTURE_TRANSFORM_INVERT_Y);
            }

            OpenGL::render_end();
        }
    };

    void gen_render_instances(std::vector<wf::scene::render_instance_uptr>& instances,
        wf::scene::damage_callback push_damage, wf::output_t*) override
    {
        instances.push_back(std::make_unique<instance_t>(this, push_damage));
    }

    // --- mouse
    void moved(wf::pointf_t p)
    {
        cur = p;
        bool h = p.y >= 0 && p.y < title_h() && p.x > BX0 - 5 && p.x < BX0 + (dialog() ? 1 : 3) * BSTEP;
        if (h != hover_btns) { hover_btns = h; damage(); }
        auto e = edges_at(p);
        wf::get_core().set_cursor(e ? wlr_xcursor_get_resize_name((wlr_edges)e) : "default");
        if (grabbed && (pressed == NONE))
        {
            grabbed = false;
            if (auto v = _view.lock()) { wf::get_core().default_wm->move_request({v}); }
        }
    }

    void press(bool down)
    {
        auto v = _view.lock();
        if (!v) { return; }
        auto& wm = wf::get_core().default_wm;
        if (down)
        {
            pressed = button_at(cur);
            if (pressed != NONE) { damage(); return; }
            if (auto e = edges_at(cur)) { wm->resize_request({v}, e); return; }
            uint32_t now = wf::get_current_time();
            if (now - last_press < 350) { was_double = true; last_press = 0; } else { last_press = now; grabbed = true; }
            return;
        }

        grabbed = false;
        if (was_double)
        {
            was_double = false;
            wm->tile_request({v}, v->pending_tiled_edges() ? 0 : wf::TILED_EDGES_ALL);
            return;
        }

        btn_t hit = button_at(cur) == pressed ? pressed : NONE;
        pressed = NONE;
        damage();
        if (hit == CLOSE) { v->close(); }
        if (hit == MINIMIZE) { wm->minimize_request({v}, true); }
        if (hit == ZOOM) { wm->tile_request({v}, v->pending_tiled_edges() ? 0 : wf::TILED_EDGES_ALL); }
    }

    wf::pointf_t outer(wf::pointf_t p) { return {p.x, p.y + title_h()}; }
    void handle_pointer_enter(wf::pointf_t p) override { moved(outer(p)); }
    void handle_pointer_motion(wf::pointf_t p, uint32_t) override { moved(outer(p)); }
    void handle_pointer_leave() override
    {
        cur = {-100, -100};
        grabbed = false;
        pressed = NONE;
        if (hover_btns) { hover_btns = false; }
        damage();
    }

    void handle_pointer_button(const wlr_pointer_button_event& ev) override
    {
        if (ev.button == BTN_LEFT) { press(ev.state == WLR_BUTTON_PRESSED); }
    }

    void handle_touch_down(uint32_t, int, wf::pointf_t p) override { cur = outer(p); press(true); }
    void handle_touch_up(uint32_t, int, wf::pointf_t) override { press(false); }
    void handle_touch_motion(uint32_t, int, wf::pointf_t p) override { moved(outer(p)); }
};

// ------------------------------------------------------------------ glue
struct decorator_t : public wf::custom_data_t
{
    wayfire_toplevel_view view;
    std::shared_ptr<title_node_t> node;
    wf::signal::connection_t<wf::view_activated_state_signal> on_active = [=] (auto) { node->damage(); view->damage(); };
    wf::signal::connection_t<wf::view_geometry_changed_signal> on_geometry = [=] (auto) { resize(); };
    wf::signal::connection_t<wf::view_fullscreen_signal> on_fs = [=] (auto) { resize(); };

    explicit decorator_t(wayfire_toplevel_view v) : view(v), node(std::make_shared<title_node_t>(v))
    {
        node->size = wf::dimensions(v->get_pending_geometry());
        wf::scene::add_back(v->get_surface_root_node(), node);
        v->connect(&on_active);
        v->connect(&on_geometry);
        v->connect(&on_fs);
    }

    void resize()
    {
        view->damage();
        node->size = wf::dimensions(view->get_geometry());
        view->damage();
    }

    wf::decoration_margins_t margins(const wf::toplevel_state_t& s) const
    {
        return {.left = 0, .right = 0, .bottom = 0, .top = s.fullscreen ? 0 : (int)style->title_height};
    }

    ~decorator_t() { wf::scene::remove_child(node); }
};

const std::string ROUND = "nexos-round";

// Without a graphics card, drawing happens on processor threads and nothing tells the kernel to wait for them.
// Finish every frame before it is handed to the screen, otherwise half-drawn frames show up as flicker.
struct finish_frames_t : public wf::custom_data_t
{
    wf::wl_listener_wrapper on_precommit;
    explicit finish_frames_t(wf::output_t *o)
    {
        on_precommit.set_callback([] (void*)
        {
            OpenGL::render_begin();
            glFinish();
            OpenGL::render_end();
        });
        on_precommit.connect(&o->handle->events.precommit);
    }
};
}

class nexos_decor : public wf::plugin_interface_t
{
    wf::view_matcher_t ignore_views{"nexos-decor/ignore_views"};
    wf::view_matcher_t round_views{"nexos-decor/round_views"};
    style_t opts;

    wf::signal::connection_t<wf::txn::new_transaction_signal> on_new_tx = [=] (wf::txn::new_transaction_signal *ev)
    {
        for (const auto& obj : ev->tx->get_objects())
        {
            auto top = std::dynamic_pointer_cast<wf::toplevel_t>(obj);
            if (!top) { continue; }
            if (auto deco = top->get_data<decorator_t>())
            {
                top->pending().margins = deco->margins(top->pending());
                continue;
            }

            if (top->current().mapped || !top->pending().mapped) { continue; }
            if (auto view = wf::find_view_for_toplevel(top))
            {
                if (wants_title(view)) { add(view); }
                round(view);
            }
        }
    };

    wf::signal::connection_t<wf::view_decoration_state_updated_signal> on_state =
        [=] (wf::view_decoration_state_updated_signal *ev) { update(ev->view); };
    wf::signal::connection_t<wf::view_mapped_signal> on_map = [=] (wf::view_mapped_signal *ev)
    {
        auto t = wf::toplevel_cast(ev->view);
        if (!t) { return; }
        round(t);
        if (ev->is_positioned || t->parent || t->pending_fullscreen() || t->pending_tiled_edges() || !t->get_output()) { return; }
        ev->is_positioned = true;
        auto area = t->get_output()->workarea->get_workarea();
        auto g    = t->get_pending_geometry();
        const int step = 26 * (opened++ % 6) - 52;
        int x = area.x + (area.width - g.width) / 2 + step, y = area.y + (area.height - g.height) * 2 / 5 + step;
        x = std::clamp(x, area.x, std::max(area.x, area.x + area.width - g.width));
        y = std::clamp(y, area.y, std::max(area.y, area.y + area.height - g.height));
        t->move(x, y);
    };
    int opened = 2;
    wf::signal::connection_t<wf::view_activated_state_signal> on_focus =
        [=] (wf::view_activated_state_signal *ev) { ev->view->damage(); };

    bool software = false;
    wf::signal::connection_t<wf::output_added_signal> on_output =
        [=] (wf::output_added_signal *ev) { watch_output(ev->output); };

    // Game Mode's frame counter: how many new pictures the focused window hands over per second. It only counts while somebody asks.
    struct counted_t { wf::wl_listener_wrapper commit, gone; int n = 0; bool dead = false; };
    std::map<wlr_surface*, std::unique_ptr<counted_t>> counted;
    std::weak_ptr<wf::view_interface_t> counted_view;
    std::chrono::steady_clock::time_point counted_at;
    double counted_last = -1;
    wf::wl_timer<false> counted_stop;
    wf::shared_data::ref_ptr_t<wf::ipc::method_repository_t> ipc;

    static void count_one(wlr_surface *f, int, int, void *data)
    {
        auto self = static_cast<nexos_decor*>(data);
        if (self->counted.count(f)) { return; }
        auto c = std::make_unique<counted_t>();
        auto p = c.get();
        p->commit.set_callback([p, f] (void*) { if (f->current.committed & WLR_SURFACE_STATE_BUFFER) { p->n++; } });
        p->gone.set_callback([p] (void*) { p->dead = true; p->commit.disconnect(); p->gone.disconnect(); });
        p->commit.connect(&f->events.commit);
        p->gone.connect(&f->events.destroy);
        self->counted[f] = std::move(c);
    }

    // keeps the screen on while a game runs: a controller doesn't count as the mouse
    std::unique_ptr<wf::idle_inhibitor_t> awake;
    wf::ipc::method_callback on_awake = [=] (nlohmann::json d) -> nlohmann::json
    {
        bool on = d.is_object() && d.contains("on") && d["on"].is_boolean() && d["on"].get<bool>();
        if (on != (awake != nullptr)) { awake = on ? std::make_unique<wf::idle_inhibitor_t>() : nullptr; }
        return {{"result", "ok"}};
    };

    wf::ipc::method_callback on_fps = [=] (nlohmann::json) -> nlohmann::json
    {
        nlohmann::json r = {{"result", "ok"}, {"fps", -1}, {"app", ""}};
        auto v = wf::get_core().seat->get_active_view();
        auto now = std::chrono::steady_clock::now();
        if (!v || !v->get_wlr_surface()) { counted.clear(); return r; }
        r["app"] = v->get_app_id();
        double secs = std::chrono::duration<double>(now - counted_at).count();
        if ((counted_view.lock().get() == v.get()) && !counted.empty() && (secs <= 0.2)) { r["fps"] = counted_last; return r; }
        if ((counted_view.lock().get() == v.get()) && !counted.empty() && (secs < 5))
        {
            int best = 0; // a window can be made of several pictures: the busiest one is the game
            for (auto& [f, c] : counted) { best = std::max(best, c->n); }
            r["fps"] = counted_last = best / secs;
        }

        if (counted_view.lock().get() != v.get()) { counted.clear(); }
        for (auto it = counted.begin(); it != counted.end();) { if (it->second->dead) { it = counted.erase(it); } else { it->second->n = 0; ++it; } }
        counted_view = v->weak_from_this();
        counted_at = now;
        wlr_surface_for_each_surface(v->get_wlr_surface(), count_one, this);
        counted_stop.disconnect();
        counted_stop.set_timeout(6000, [=] () { counted.clear(); });
        return r;
    };

    void watch_output(wf::output_t *o)
    {
        if (software && !o->has_data<finish_frames_t>()) { o->store_data(std::make_unique<finish_frames_t>(o)); }
    }

    std::function<void()> restyle = [=] ()
    {
        for (auto& v : wf::get_core().get_all_views()) { update(v); v->damage(); }
    };

  public:
    void init() override
    {
        style = &opts;
        OpenGL::render_begin();
        auto gpu = reinterpret_cast<const char*>(glGetString(GL_RENDERER));
        OpenGL::render_end();
        software = gpu && (strstr(gpu, "llvmpipe") || strstr(gpu, "softpipe"));
        wf::get_core().output_layout->connect(&on_output);
        for (auto o : wf::get_core().output_layout->get_outputs()) { watch_output(o); }
        wf::get_core().connect(&on_state);
        wf::get_core().connect(&on_map);
        wf::get_core().connect(&on_focus);
        wf::get_core().tx_manager->connect(&on_new_tx);
        opts.title_height.set_callback(restyle);
        opts.radius.set_callback(restyle);
        opts.shadow.set_callback(restyle);
        opts.active.set_callback(restyle);
        opts.text.set_callback(restyle);
        for (auto& v : wf::get_core().get_all_views()) { update(v); }
        ipc->register_method("nexos/fps", on_fps);
        ipc->register_method("nexos/awake", on_awake);
    }

    void fini() override
    {
        ipc->unregister_method("nexos/fps");
        ipc->unregister_method("nexos/awake");
        awake.reset();
        counted.clear();
        for (auto o : wf::get_core().output_layout->get_outputs()) { o->erase_data<finish_frames_t>(); }
        for (auto& v : wf::get_core().get_all_views())
        {
            if (auto t = wf::toplevel_cast(v))
            {
                remove(t);
                t->get_transformed_node()->rem_transformer(ROUND);
                wf::get_core().tx_manager->schedule_object(t->toplevel());
            }
        }
    }

    bool wants_title(wayfire_toplevel_view v) { return v->should_be_decorated() && !ignore_views.matches(v); }

    void round(wayfire_toplevel_view v)
    {
        bool want = (style->radius > 0) && (v->toplevel()->get_data<decorator_t>() || round_views.matches(v));
        auto node = v->get_transformed_node();
        bool have = node->get_transformer<round_node_t>(ROUND) != nullptr;
        if (want && !have) { node->add_transformer(std::make_shared<round_node_t>(v), 0, ROUND); }
        if (!want && have) { node->rem_transformer<round_node_t>(ROUND); }
    }

    void add(wayfire_toplevel_view v)
    {
        auto top = v->toplevel();
        if (!top->get_data<decorator_t>()) { top->store_data(std::make_unique<decorator_t>(v)); } else { return; }
        auto& pending = top->pending();
        pending.margins = top->get_data<decorator_t>()->margins(pending);
        if (!pending.fullscreen && !pending.tiled_edges)
        {
            pending.geometry = wf::expand_geometry_by_margins(pending.geometry, pending.margins);
            if (v->get_output())
            {
                pending.geometry = wf::clamp(pending.geometry, v->get_output()->workarea->get_workarea());
            }
        }
    }

    void remove(wayfire_toplevel_view v)
    {
        if (!v->toplevel()->get_data<decorator_t>()) { return; }
        v->toplevel()->erase_data<decorator_t>();
        auto& pending = v->toplevel()->pending();
        if (!pending.fullscreen && !pending.tiled_edges)
        {
            pending.geometry = wf::shrink_geometry_by_margins(pending.geometry, pending.margins);
        }

        pending.margins = {0, 0, 0, 0};
    }

    void update(wayfire_view view)
    {
        auto v = wf::toplevel_cast(view);
        if (!v) { return; }
        if (wants_title(v)) { add(v); } else { remove(v); }
        round(v);
        wf::get_core().tx_manager->schedule_object(v->toplevel());
    }
};

DECLARE_WAYFIRE_PLUGIN(nexos_decor);
