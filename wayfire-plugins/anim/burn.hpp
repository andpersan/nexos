// Runs the window effects in /usr/share/nexos/effects (from Burn My Windows by Simon Schneegans and others, GPL-3.0-or-later).
#pragma once
#include "animate.hpp"
#include <wayfire/core.hpp>
#include <wayfire/toplevel-view.hpp>
#include <wayfire/view-transform.hpp>
#include <wayfire/opengl.hpp>
#include <wayfire/output.hpp>
#include <cairo.h>
#include <cmath>
#include <fstream>
#include <map>
#include <memory>
#include <random>
#include <sstream>

struct burn_effect_t
{
    std::string name, shader, picture;
    int ms = 800;
    double sx = 1, sy = 1;             // how much bigger than the window it draws; sy 0 = up to the edges of the screen
    std::map<std::string, std::vector<float>> values;
    GLuint program = 0, image = 0;
    bool tried = false;
    struct slot_t { GLint at; GLenum type; };
    std::map<std::string, slot_t> slots;
};

struct burn
{
    static constexpr const char *DIR = "/usr/share/nexos/effects/";
    static std::map<std::string, burn_effect_t>& all()
    {
        static std::map<std::string, burn_effect_t> list;
        static bool read = false;
        if (!read)
        {
            read = true;
            std::ifstream f(std::string(DIR) + "effects.conf");
            for (std::string l; std::getline(f, l);)
            {
                if (l.empty() || (l[0] == '#')) { continue; }
                std::vector<std::string> p;
                std::stringstream s(l);
                for (std::string x; std::getline(s, x, '|');) { p.push_back(x); }
                if (p.size() < 6) { continue; }
                burn_effect_t e;
                e.name = p[0]; e.shader = p[1]; e.picture = p[4];
                e.ms = std::max(100, atoi(p[2].c_str()));
                std::stringstream sc(p[3]);
                std::string sy;
                sc >> e.sx >> sy;
                e.sy = sy == "screen" ? 0 : std::max(1.0, atof(sy.c_str()));
                std::stringstream v(p[5]);
                for (std::string x; v >> x;)
                {
                    auto eq = x.find('=');
                    if (eq == std::string::npos) { continue; }
                    std::stringstream n(x.substr(eq + 1));
                    for (std::string y; std::getline(n, y, ',');) { e.values[x.substr(0, eq)].push_back(atof(y.c_str())); }
                }

                list[e.name] = e;
            }
        }

        return list;
    }

    static std::mt19937& dice()
    {
        static std::mt19937 d{std::random_device{}()};
        return d;
    }

    static float roll() { return std::uniform_real_distribution<float>(0, 1)(dice()); }

    // the effect with this name; "random" is a different one each time
    static burn_effect_t *find(const std::string& name)
    {
        auto& l = all();
        if ((name == "random") && !l.empty())
        {
            return &std::next(l.begin(), std::uniform_int_distribution<int>(0, l.size() - 1)(dice()))->second;
        }

        auto i = l.find(name);
        return i == l.end() ? nullptr : &i->second;
    }

    static std::string text(const std::string& file)
    {
        std::ifstream f(DIR + file);
        std::stringstream s;
        s << f.rdbuf();
        return s.str();
    }

    // called with the GL context in place
    static bool ready(burn_effect_t& e)
    {
        if (e.tried) { return e.program; }
        e.tried = true;
        auto part = [] (GLenum kind, const std::string& src) -> GLuint
        {
            GLuint s = glCreateShader(kind);
            const char *c = src.c_str();
            glShaderSource(s, 1, &c, nullptr);
            glCompileShader(s);
            GLint ok = 0;
            glGetShaderiv(s, GL_COMPILE_STATUS, &ok);
            if (!ok)
            {
                char log[2000] = {0};
                glGetShaderInfoLog(s, sizeof log - 1, nullptr, log);
                LOGE("window effect: ", log);
                glDeleteShader(s);
                return 0;
            }

            return s;
        };
        GLuint v = part(GL_VERTEX_SHADER, "#version 300 es\nin highp vec2 position;\nin highp vec2 uv;\nuniform mat4 mvp;\nout highp vec2 vTexCoord;\n"
            "void main() { gl_Position = mvp * vec4(position, 0.0, 1.0); vTexCoord = uv; }\n");
        GLuint f = part(GL_FRAGMENT_SHADER, "#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\n" + text("common.glsl") + "\n" + text(e.shader + ".frag"));
        if (!v || !f) { return false; }
        GLuint p = glCreateProgram();
        glAttachShader(p, v);
        glAttachShader(p, f);
        glBindAttribLocation(p, 0, "position");
        glBindAttribLocation(p, 1, "uv");
        glLinkProgram(p);
        glDeleteShader(v);
        glDeleteShader(f);
        GLint ok = 0, n = 0;
        glGetProgramiv(p, GL_LINK_STATUS, &ok);
        if (!ok) { LOGE("window effect ", e.name, " doesn't link"); glDeleteProgram(p); return false; }
        glGetProgramiv(p, GL_ACTIVE_UNIFORMS, &n);
        for (int i = 0; i < n; i++)
        {
            char name[80]; GLint size; GLenum type;
            glGetActiveUniform(p, i, sizeof name, nullptr, &size, &type, name);
            e.slots[name] = {glGetUniformLocation(p, name), type};
        }

        if (!e.picture.empty())
        {
            auto *pic = cairo_image_surface_create_from_png((DIR + e.picture).c_str());
            if (cairo_surface_status(pic) != CAIRO_STATUS_SUCCESS) { cairo_surface_destroy(pic); glDeleteProgram(p); return false; }
            const int w = cairo_image_surface_get_width(pic), h = cairo_image_surface_get_height(pic);
            auto *flat = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, w, h);
            auto *cr = cairo_create(flat);
            cairo_set_source_surface(cr, pic, 0, 0);
            cairo_paint(cr);
            cairo_destroy(cr);
            cairo_surface_flush(flat);
            glGenTextures(1, &e.image);
            glBindTexture(GL_TEXTURE_2D, e.image);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_R, GL_BLUE);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_B, GL_RED);
            glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, cairo_image_surface_get_data(flat));
            glBindTexture(GL_TEXTURE_2D, 0);
            cairo_surface_destroy(flat);
            cairo_surface_destroy(pic);
        }

        e.program = p;
        return true;
    }

    static void set(const burn_effect_t& e, const std::string& name, const std::vector<float>& v)
    {
        auto s = e.slots.find(name);
        if ((s == e.slots.end()) || v.empty()) { return; }
        auto x = v;
        x.resize(4, 0);
        switch (s->second.type)
        {
          case GL_FLOAT_VEC2: glUniform2fv(s->second.at, 1, x.data()); break;
          case GL_FLOAT_VEC3: glUniform3fv(s->second.at, 1, x.data()); break;
          case GL_FLOAT_VEC4: glUniform4fv(s->second.at, 1, x.data()); break;
          case GL_INT: case GL_SAMPLER_2D: glUniform1i(s->second.at, (int)x[0]); break;
          default: glUniform1f(s->second.at, x[0]);
        }
    }
};

class burn_node_t : public wf::scene::transformer_base_node_t
{
  public:
    burn_effect_t *effect;
    double progress = 0;
    bool opening    = false;
    float seed[2]   = {burn::roll(), burn::roll()}, start[2] = {0.5, 0.5};
    float pad = 0;
    wf::dimensions_t screen{1280, 800};

    burn_node_t(burn_effect_t *e) : transformer_base_node_t(false), effect(e) {}
    std::string stringify() const override { return "nexos-burn"; }
    double tall(const wf::geometry_t& b) const { return effect->sy > 0 ? effect->sy : 2.0 * std::max(1.0, 1.0 * screen.height / std::max(1, b.height)); }
    wf::geometry_t get_bounding_box() override
    {
        auto b = get_children_bounding_box();
        const double w = b.width * effect->sx, h = b.height * tall(b);
        return {(int)std::floor(b.x + (b.width - w) / 2), (int)std::floor(b.y + (b.height - h) / 2), (int)std::ceil(w), (int)std::ceil(h)};
    }

    void gen_render_instances(std::vector<wf::scene::render_instance_uptr>& instances,
        wf::scene::damage_callback push_damage, wf::output_t *shown_on) override;
};

class burn_render_instance_t : public wf::scene::transformer_render_instance_t<burn_node_t>
{
  public:
    using transformer_render_instance_t::transformer_render_instance_t;
    void transform_damage_region(wf::region_t& damage) override { damage |= self->get_bounding_box(); }

    void render(const wf::render_target_t& target, const wf::region_t& region) override
    {
        const auto inner = self->get_children_bounding_box();
        const auto box   = self->get_bounding_box();
        if ((inner.width < 2) || (inner.height < 2)) { return; }
        auto tex = self->get_updated_contents(inner, target.scale, children);
        auto& e  = *self->effect;
        OpenGL::render_begin(target);
        if (!burn::ready(e))
        {
            // this graphics driver can't do it: just fade
            const float a = self->opening ? self->progress : 1 - self->progress;
            for (auto& b : region)
            {
                target.logic_scissor(wlr_box_from_pixman_box(b));
                OpenGL::render_texture(tex, target, inner, glm::vec4(1, 1, 1, a));
            }

            OpenGL::render_end();
            return;
        }

        const float l = box.x, t = box.y, r = box.x + box.width, b = box.y + box.height;
        const float pos[] = {l, t, r, t, l, b, r, b}, uv[] = {0, 0, 1, 0, 0, 1, 1, 1};
        GL_CALL(glUseProgram(e.program));
        GL_CALL(glActiveTexture(GL_TEXTURE0));
        GL_CALL(glBindTexture(GL_TEXTURE_2D, tex.tex_id));
        GL_CALL(glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR));
        GL_CALL(glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE));
        GL_CALL(glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE));
        if (e.image)
        {
            GL_CALL(glActiveTexture(GL_TEXTURE1));
            GL_CALL(glBindTexture(GL_TEXTURE_2D, e.image));
            for (auto& [n, s] : e.slots)
            {
                if ((s.type == GL_SAMPLER_2D) && (n != "uTexture")) { glUniform1i(s.at, 1); }
            }
        }

        burn::set(e, "uTexture", {0});
        burn::set(e, "uSize", {(float)inner.width, (float)inner.height});
        burn::set(e, "uPadding", {self->pad});
        burn::set(e, "uForOpening", {self->opening ? 1.f : 0.f});
        burn::set(e, "uIsFullscreen", {0});
        burn::set(e, "uProgress", {(float)std::clamp(self->progress, 0.0, 1.0)});
        burn::set(e, "uDuration", {e.ms / 1000.f});
        burn::set(e, "uSeed", {self->seed[0], self->seed[1]});
        burn::set(e, "uStartPos", {self->start[0], self->start[1]});
        burn::set(e, "uActorScale", {(float)self->tall(inner)});
        for (auto& [n, v] : e.values) { burn::set(e, n, v); }

        auto m = target.get_orthographic_projection();
        if (auto s = e.slots.find("mvp"); s != e.slots.end()) { glUniformMatrix4fv(s->second.at, 1, GL_FALSE, &m[0][0]); }
        GL_CALL(glBindBuffer(GL_ARRAY_BUFFER, 0));
        GL_CALL(glEnableVertexAttribArray(0));
        GL_CALL(glEnableVertexAttribArray(1));
        GL_CALL(glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 0, pos));
        GL_CALL(glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 0, uv));
        GL_CALL(glEnable(GL_BLEND));
        GL_CALL(glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA));
        for (auto& d : region)
        {
            target.logic_scissor(wlr_box_from_pixman_box(d));
            GL_CALL(glDrawArrays(GL_TRIANGLE_STRIP, 0, 4));
        }

        GL_CALL(glDisableVertexAttribArray(0));
        GL_CALL(glDisableVertexAttribArray(1));
        if (e.image) { GL_CALL(glBindTexture(GL_TEXTURE_2D, 0)); GL_CALL(glActiveTexture(GL_TEXTURE0)); }
        GL_CALL(glBindTexture(GL_TEXTURE_2D, 0));
        GL_CALL(glUseProgram(0));
        OpenGL::render_end();
    }
};

inline void burn_node_t::gen_render_instances(std::vector<wf::scene::render_instance_uptr>& instances,
    wf::scene::damage_callback push_damage, wf::output_t *shown_on)
{
    instances.push_back(std::make_unique<burn_render_instance_t>(this, push_damage, shown_on));
}

class burn_animation : public animation_base
{
    wayfire_view view;
    wf::animation::simple_animation_t progression;
    std::string name;
    bool opening = false;

  public:
    static inline burn_effect_t *next = nullptr; // which effect the next animation uses
    static inline double speed = 1;

    void init(wayfire_view view, wf::animation_description_t dur, wf_animation_type type) override
    {
        this->view  = view;
        dur.length_ms = std::max(80, (int)(next->ms / std::max(0.1, speed)));
        progression = wf::animation::simple_animation_t(wf::create_option<wf::animation_description_t>(dur));
        progression.animate(0, 1);
        opening = type & SHOWING_ANIMATION;
        if (!opening) { progression.flip(); }
        auto node = std::make_shared<burn_node_t>(next);
        node->opening = opening;
        if (auto out = view->get_output()) { node->screen = out->get_screen_size(); }
        const auto box = view->get_bounding_box();
        if (auto top = wf::toplevel_cast(view))
        {
            node->pad = std::max(0, std::min(top->get_geometry().x - box.x, 40));
        }

        if (auto out = view->get_output())
        {
            auto c = wf::get_core().get_cursor_position();
            auto o = out->get_layout_geometry();
            node->start[0] = std::clamp((c.x - o.x - box.x) / std::max(1, box.width), 0.0, 1.0);
            node->start[1] = std::clamp((c.y - o.y - box.y) / std::max(1, box.height), 0.0, 1.0);
        }

        name = "animation-nexos-burn-" + std::to_string(type);
        view->get_transformed_node()->add_transformer(node, wf::TRANSFORMER_HIGHLEVEL, name);
        step();
    }

    bool step() override
    {
        if (auto tr = view->get_transformed_node()->get_transformer<burn_node_t>(name))
        {
            tr->progress = opening ? (double)progression : 1.0 - (double)progression;
        }

        return progression.running();
    }

    void reverse() override { progression.reverse(); }
    int get_direction() override { return progression.get_direction(); }
    ~burn_animation() { view->get_transformed_node()->rem_transformer(name); }
};
