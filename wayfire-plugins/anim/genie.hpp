// Nexos "genie": a window is poured into its dock icon when minimised, and "pop": a springy open.
#pragma once
#include "animate.hpp"
#include <wayfire/toplevel-view.hpp>
#include <wayfire/view-transform.hpp>
#include <wayfire/opengl.hpp>
#include <wayfire/output.hpp>
#include <cmath>
#include <memory>

static inline double nx_ease(double t)
{
    t = std::clamp(t, 0.0, 1.0);
    return t < 0.5 ? 4 * t * t * t : 1 - std::pow(-2 * t + 2, 3) / 2;
}

class genie_node_t : public wf::scene::transformer_base_node_t
{
  public:
    double progress = 0; // 0 = normal window, 1 = inside the dock
    wf::geometry_t target;
    static constexpr int ROWS = 48;

    genie_node_t(wf::geometry_t target) : transformer_base_node_t(false), target(target)
    {}

    std::string stringify() const override { return "nexos-genie"; }

    static OpenGL::program_t& program()
    {
        static OpenGL::program_t *prog = nullptr;
        if (!prog)
        {
            prog = new OpenGL::program_t{};
            prog->compile(R"(#version 100
attribute highp vec2 position;
attribute highp vec2 uv;
uniform mat4 mvp;
varying highp vec2 uvpos;
void main() { gl_Position = mvp * vec4(position, 0.0, 1.0); uvpos = uv; })", R"(#version 100
@builtin_ext@
precision highp float;
@builtin@
varying highp vec2 uvpos;
uniform float alpha;
void main() { gl_FragColor = get_pixel(uvpos) * alpha; })");
        }

        return *prog;
    }

    wf::geometry_t get_bounding_box() override
    {
        auto b = get_children_bounding_box();
        int x1 = std::min(b.x, target.x), y1 = std::min(b.y, target.y);
        int x2 = std::max(b.x + b.width, target.x + target.width);
        int y2 = std::max(b.y + b.height, target.y + target.height);
        return {x1 - 2, y1 - 2, x2 - x1 + 4, y2 - y1 + 4};
    }

    // Two triangle-strip vertices for every row of the window
    void mesh(std::vector<float>& pos, std::vector<float>& uv)
    {
        auto b = get_children_bounding_box();
        auto target = this->target;
        // A dock on the left or right: work the same thing out lying on its side
        const double mid = target.x + target.width / 2.0;
        const bool side  = (target.y + target.height / 2.0 < b.y + b.height * 1.2) && ((mid < b.x) || (mid > b.x + b.width));
        const bool left  = side && (mid < b.x);
        if (side)
        {
            auto lie = [&] (wf::geometry_t g) { return wf::geometry_t{g.y, left ? -g.x - g.width : g.x, g.height, g.width}; };
            b = lie(b);
            target = lie(target);
        }

        const double p     = progress;
        const double pinch = nx_ease(p / 0.55);         // sides lean towards the icon first ...
        const double drop  = nx_ease(p / 0.70);         // ... then the lower edge drops ...
        const double pull  = nx_ease((p - 0.25) / 0.75); // ... and the rest is pulled in after it
        const double top0 = b.y, bot0 = b.y + b.height, dock = target.y + target.height * 0.5;
        const double top = top0 + (dock - top0) * pull, bot = bot0 + (dock - bot0) * drop;
        const double tl = target.x + target.width * 0.12, tr = target.x + target.width * 0.88;
        for (int i = 0; i <= ROWS; i++)
        {
            const double v = 1.0 * i / ROWS;
            const double y = top + (bot - top) * v;
            double k = std::clamp((y - top0) / std::max(1.0, dock - top0), 0.0, 1.0);
            k = k * k * (3 - 2 * k) * pinch;
            const double l = b.x + (tl - b.x) * k, r = b.x + b.width + (tr - b.x - b.width) * k;
            if (side)
            {
                const double x = left ? -y : y, across = left ? 1 - v : v;
                pos.insert(pos.end(), {(float)x, (float)l, (float)x, (float)r});
                uv.insert(uv.end(), {(float)across, 1.0f, (float)across, 0.0f});
                continue;
            }

            pos.insert(pos.end(), {(float)l, (float)y, (float)r, (float)y});
            uv.insert(uv.end(), {0.0f, (float)(1 - v), 1.0f, (float)(1 - v)});
        }
    }

    void gen_render_instances(std::vector<wf::scene::render_instance_uptr>& instances,
        wf::scene::damage_callback push_damage, wf::output_t *shown_on) override;
};

class genie_render_instance_t : public wf::scene::transformer_render_instance_t<genie_node_t>
{
  public:
    using transformer_render_instance_t::transformer_render_instance_t;

    void transform_damage_region(wf::region_t& damage) override
    {
        damage |= self->get_bounding_box();
    }

    void render(const wf::render_target_t& target, const wf::region_t& region) override
    {
        auto tex = get_texture(target.scale);
        std::vector<float> pos, uv;
        self->mesh(pos, uv);
        OpenGL::render_begin(target);
        auto& prog = genie_node_t::program();
        prog.use(tex.type);
        prog.set_active_texture(tex);
        prog.attrib_pointer("position", 2, 0, pos.data());
        prog.attrib_pointer("uv", 2, 0, uv.data());
        prog.uniformMatrix4f("mvp", target.get_orthographic_projection());
        prog.uniform1f("alpha", (float)std::clamp((1.0 - self->progress) * 9.0, 0.0, 1.0));
        GL_CALL(glEnable(GL_BLEND));
        GL_CALL(glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA));
        for (auto& box : region)
        {
            target.logic_scissor(wlr_box_from_pixman_box(box));
            GL_CALL(glDrawArrays(GL_TRIANGLE_STRIP, 0, 2 * (genie_node_t::ROWS + 1)));
        }

        prog.deactivate();
        OpenGL::render_end();
    }
};

inline void genie_node_t::gen_render_instances(std::vector<wf::scene::render_instance_uptr>& instances,
    wf::scene::damage_callback push_damage, wf::output_t *shown_on)
{
    instances.push_back(std::make_unique<genie_render_instance_t>(this, push_damage, shown_on));
}

class genie_animation : public animation_base
{
    wayfire_view view;
    wf::animation::simple_animation_t progression;
    std::string name = "animation-nexos-genie";

  public:
    void init(wayfire_view view, wf::animation_description_t dur, wf_animation_type type) override
    {
        this->view  = view;
        progression = wf::animation::simple_animation_t(wf::create_option<wf::animation_description_t>(dur));
        auto top    = wf::toplevel_cast(view);
        auto hint   = top->get_minimize_hint();
        if ((hint.width <= 0) || (hint.height <= 0))
        {
            // No icon known: aim for the middle of the bottom edge, where the dock lives.
            wf::geometry_t og = view->get_output() ? view->get_output()->get_relative_geometry() :
                wf::geometry_t{0, 0, 1280, 720};
            hint = {og.width / 2 - 24, og.height - 64, 48, 48};
        }

        progression.animate(0, 1);
        if (type & SHOWING_ANIMATION)
        {
            progression.flip();
        }

        view->get_transformed_node()->add_transformer(std::make_shared<genie_node_t>(hint),
            wf::TRANSFORMER_HIGHLEVEL, name);
        step();
    }

    bool step() override
    {
        if (auto tr = view->get_transformed_node()->get_transformer<genie_node_t>(name))
        {
            tr->progress = progression;
        }

        return progression.running();
    }

    void reverse() override { progression.reverse(); }
    int get_direction() override { return progression.get_direction(); }

    ~genie_animation()
    {
        view->get_transformed_node()->rem_transformer(name);
    }
};

class pop_animation : public animation_base
{
    wayfire_view view;
    wf::animation::simple_animation_t progression;
    std::string name;

  public:
    void init(wayfire_view view, wf::animation_description_t dur, wf_animation_type type) override
    {
        this->view  = view;
        progression = wf::animation::simple_animation_t(wf::create_option<wf::animation_description_t>(dur));
        progression.animate(0, 1);
        if (type & HIDING_ANIMATION)
        {
            progression.flip();
        }

        name = "animation-nexos-pop-" + std::to_string(type);
        view->get_transformed_node()->add_transformer(
            std::make_shared<wf::scene::view_2d_transformer_t>(view), wf::TRANSFORMER_HIGHLEVEL, name);
        step();
    }

    bool step() override
    {
        double t = progression;
        double s = 1.0 - 0.16 * std::exp(-5.5 * t) * std::cos(7.5 * t); // a damped spring
        if (t >= 1.0)
        {
            s = 1.0;
        }

        if (auto tr = view->get_transformed_node()->get_transformer<wf::scene::view_2d_transformer_t>(name))
        {
            tr->alpha   = std::clamp(t * 2.6, 0.0, 1.0);
            tr->scale_x = tr->scale_y = s;
            tr->translation_y = 14.0 * (1 - nx_ease(t * 1.4));
        }

        return progression.running();
    }

    void reverse() override { progression.reverse(); }
    int get_direction() override { return progression.get_direction(); }

    ~pop_animation()
    {
        view->get_transformed_node()->rem_transformer(name);
    }
};
