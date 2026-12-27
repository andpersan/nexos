#include "stage.h"
#include "zipfile.h"
#include <QBuffer>
#include <QFile>
#include <QFileInfo>
#include <QFontMetricsF>
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QTextLayout>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QDateTime>
#include <QSaveFile>
#include <QDir>
#include <cmath>
static double rnd(double a, double b) { return a + QRandomGenerator::global()->generateDouble() * (b - a); }
static double num(const QJsonObject &o, const char *k, double d, double lo = -1e5, double hi = 1e5) { const double v = o[QLatin1String(k)].toDouble(d); return std::isfinite(v) ? qBound(lo, v, hi) : d; }
Stage::Stage(QQuickItem *p) : QQuickPaintedItem(p)
{
    setAcceptedMouseButtons(Qt::LeftButton | Qt::RightButton); setAcceptHoverEvents(true); setAntialiasing(true); m_timer.setInterval(16); m_timer.setTimerType(Qt::PreciseTimer); connect(&m_timer, &QTimer::timeout, this, &Stage::tick); m_toy = new Toy(this);
}
Stage::~Stage() { stop(); }
void Stage::setProject(const QVariantMap &p) { m_p = QJsonObject::fromVariantMap(p); if (!m_playing) load(m_scene); emit projectChanged(); update(); }
void Stage::setScene(int s) { if (m_scene == s) return; m_scene = s; if (!m_playing) { m_cam = {}; load(s); } emit sceneChanged(); update(); }
QSizeF Stage::world() const { const auto s = m_p["scenes"].toArray().at(m_scene).toObject(); return {num(m_p, "w", 960, 200, 4000) * num(s, "wide", 1, 1, 12), num(m_p, "h", 540, 200, 4000) * num(s, "tall", 1, 1, 6)}; }
QRectF Stage::view() const { const double w = num(m_p, "w", 960, 200, 4000), h = num(m_p, "h", 540, 200, 4000), z = std::min(width() / w, height() / h); return {(width() - w * z) / 2, (height() - h * z) / 2, w * z, h * z}; }
double Stage::zoom() const { return view().width() / num(m_p, "w", 960, 200, 4000); }
QPointF Stage::toScene(double x, double y) const { const auto v = view(); return QPointF(x - v.x(), y - v.y()) / std::max(.01, zoom()) + m_cam; }

// ---------------------------------------------------------------- putting a scene together
Thing *Stage::add(const QJsonObject &o)
{
    auto *t = new Thing; t->setParent(this); QJSEngine::setObjectOwnership(t, QJSEngine::CppOwnership);
    t->id = o["id"].toString(); t->name = o["name"].toString().left(60); t->kind = o["kind"].toString("box"); t->look = o["look"].toString(); t->text = o["text"].toString().left(4000); t->color = o["color"].toString("#2F7DF6"); t->role = o["role"].toString("still"); t->align = o["align"].toString("center"); t->keys = o["keys"].toString("both");
    t->x = t->sx = num(o, "x", 100); t->y = t->sy = num(o, "y", 100); t->w = num(o, "w", 60, 4, 20000); t->h = num(o, "h", 60, 4, 20000); t->angle = num(o, "angle", 0); t->speed = num(o, "speed", 200, -4000, 4000); t->jump = num(o, "jump", 620, 0, 4000); t->size = num(o, "size", 24, 6, 300); t->round = num(o, "round", 12, 0, 500); t->range = num(o, "range", 200, 0, 20000); t->opacity = num(o, "opacity", 1, 0, 1);
    t->visible = o["visible"].toBool(true); t->bold = o["bold"].toBool(true); t->stomp = o["stomp"].toBool(true); t->vertical = o["vertical"].toBool(); t->ticks = o["ticks"].toBool(); if (t->kind == "list") { t->lines = t->text.split('\n', Qt::SkipEmptyParts); }
    if (t->role == "ball") { const double a = rnd(-.6, .6); t->vx = std::sin(a) * t->speed; t->vy = -std::cos(a) * t->speed; } return t;
}
void Stage::load(int s)
{
    for (auto *t : m_t + m_fresh) { t->gone = true; t->deleteLater(); } m_t.clear(); m_fresh.clear(); m_touch.clear(); m_bits.clear(); m_focus = nullptr; m_drag = nullptr; m_made = 0;
    const auto l = m_p["scenes"].toArray().at(s).toObject()["things"].toArray(); for (const auto &v : l) { if (m_t.size() >= 1500) break; m_t << add(v.toObject()); }
}
Thing *Stage::spawn(const QString &name, double x, double y)
{
    if (m_t.size() + m_fresh.size() > 1500) return nullptr; const auto sc = m_p["scenes"].toArray(); QJsonObject o; const auto look = [&](int i) { for (const auto &v : sc.at(i).toObject()["things"].toArray()) if (v.toObject()["name"].toString() == name) { o = v.toObject(); return true; } return false; };
    if (!look(m_scene)) { bool ok = false; for (int i = 0; i < sc.size() && !ok; i++) ok = look(i); if (!ok) return nullptr; }
    auto *t = add(o); t->x = t->sx = x; t->y = t->sy = y; t->visible = true; t->copy = true; t->id = QString("#%1").arg(++m_made); m_fresh << t; return t;
}
QObject *Stage::make(const QString &n, double x, double y) { return spawn(n, x, y); }
QObject *Stage::find(const QString &n) { for (auto *t : m_t + m_fresh) if (!t->gone && (t->name == n || t->id == n)) return t; return nullptr; }
QJSValue Stage::all(const QString &n) { QJSValue a = m_js->newArray(); int i = 0; for (auto *t : m_t + m_fresh) if (!t->gone && t->name == n) a.setProperty(i++, m_js->newQObject(t)); return a; }

// ---------------------------------------------------------------- variables and people's code
void Stage::engine()
{
    m_calc.clear(); m_hooks.clear(); m_vars = QJSValue(); m_js = std::make_unique<QJSEngine>(); m_vars = m_js->newObject(); m_js->globalObject().setProperty("_S", m_js->newQObject(m_toy)); QJSEngine::setObjectOwnership(m_toy, QJSEngine::CppOwnership); m_js->globalObject().setProperty("vars", m_vars);
    m_js->evaluate(R"JS((function (g, S) { delete g._S; const n = x => x === undefined || x === null ? "" : String(x);
        g.on = (w, a, f) => { if (typeof a === "function") { f = a; a = "" } S.hook(n(w), n(a), f) }; g.every = (s, f) => S.hook("every", n(s), f); g.after = (s, f) => S.hook("after", n(s), f); g.tick = f => S.hook("tick", "", f);
        g.thing = x => S.thing(n(x)); g.all = x => S.all(n(x)); g.make = (x, a, b) => S.make(n(x), +a || 0, +b || 0); g.say = (t, s) => S.say(n(t), s === undefined ? 2 : +s); g.go = x => S.go(n(x)); g.win = t => S.win(n(t)); g.lose = t => S.lose(n(t)); g.key = k => S.key(n(k)); g.sound = x => S.sound(n(x)); g.music = x => S.music(n(x)); g.shake = s => S.shake(s === undefined ? .3 : +s);
        g.save = (k, v) => S.save(n(k), v); g.load = (k, d) => { const v = S.load(n(k)); return v === undefined ? d : v }; g.log = (...a) => S.log(a.map(x => typeof x === "object" ? JSON.stringify(x) : n(x)).join(" ")); g.random = (a, b) => a === undefined ? Math.random() : b === undefined ? Math.random() * a : a + Math.random() * (b - a); g.pick = l => l[Math.floor(Math.random() * l.length)];
        Object.defineProperty(g, "mouse", { get: () => ({ x: S.mouseX, y: S.mouseY, down: S.mouseDown }) }); Object.defineProperty(g, "stage", { get: () => ({ width: S.width, height: S.height }) }) })(this, _S))JS");
    const auto v = m_p["vars"].toObject(); setVar("score", 0); setVar("lives", 3); setVar("time", 0); for (auto i = v.begin(); i != v.end(); ++i) setVar(i.key(), i.value().isString() ? QJSValue(i.value().toString()) : QJSValue(i.value().toDouble()));
    m_quit = false; m_since = 0; if (m_dog.joinable()) m_dog.join(); auto *e = m_js.get(); m_dog = std::thread([this, e] { while (!m_quit) { std::this_thread::sleep_for(std::chrono::milliseconds(60)); const qint64 s = m_since; if (s && QDateTime::currentMSecsSinceEpoch() - s > 1500) e->setInterrupted(true); } });
}
void Stage::oops(const QJSValue &e) { m_trouble = m_js->isInterrupted() ? "Your code took too long. Is there a loop that never ends?" : (e.property("lineNumber").toInt() > 0 ? QString("Line %1: ").arg(e.property("lineNumber").toInt()) : QString()) + e.property("message").toString(); m_js->setInterrupted(false); emit troubleChanged(); }
QJSValue Stage::call(const QJSValue &f, const QJSValueList &a) { if (m_depth > 20) return {}; m_depth++; const bool outer = m_since == 0; if (outer) m_since = QDateTime::currentMSecsSinceEpoch(); const QJSValue r = f.call(a); if (outer) m_since = 0; m_depth--; if (r.isError() || m_js->isInterrupted()) { if (m_trouble.isEmpty()) oops(r); m_js->setInterrupted(false); return {}; } return r; }
void Stage::setVar(const QString &k, const QJSValue &v) { m_vars.setProperty(k, v); emit varsChanged(); }
QJSValue Stage::var(const QString &k) { return m_vars.property(k); }
QVariantMap Stage::vars() const { return m_js ? m_vars.toVariant().toMap() : m_p["vars"].toObject().toVariantMap(); }
QJSValue Stage::calc(const QString &e, bool *ok) // sums like score * 2 + Price. Text fields count under their name
{
    if (!m_calc.contains(e)) m_calc[e] = m_js->evaluate("(function (v) { with (v) { return (" + e + "\n) } })"); QJSValue f = m_calc[e]; if (!f.isCallable()) { if (ok) *ok = false; return {}; }
    QJSValue o = m_js->newObject(); o.setPrototype(m_vars); for (auto *t : m_t) if (t->kind == "input" && !t->name.isEmpty()) { bool n; const double d = QString(t->text).replace(',', '.').trimmed().toDouble(&n); o.setProperty(QString(t->name).replace(QRegularExpression("\\W+"), "_"), n ? QJSValue(d) : QJSValue(t->text)); }
    m_since = m_since ? m_since.load() : QDateTime::currentMSecsSinceEpoch(); const QJSValue r = f.call({o}); if (!m_depth) m_since = 0; if (r.isError()) { m_js->setInterrupted(false); if (ok) *ok = false; return {}; } if (ok) *ok = true; return r;
}
static QString neat(const QJSValue &v) { if (v.isNumber()) { const double d = v.toNumber(); return std::isfinite(d) ? QString::number(std::round(d * 100) / 100, 'g', 12) : QString("?"); } return v.isUndefined() ? QString() : v.toString(); }
QString Stage::fill(const QString &t) // "You have {score} points"
{
    if (!t.contains('{') || !m_js) return t; QString o; int i = 0; while (i < t.size()) { const int a = t.indexOf('{', i), b = a < 0 ? -1 : t.indexOf('}', a); if (b < 0) { o += t.mid(i); break; } o += t.mid(i, a - i); bool ok = false; const QJSValue v = calc(t.mid(a + 1, b - a - 1), &ok); o += ok ? neat(v) : t.mid(a, b - a + 1); i = b + 1; } return o;
}
void Stage::hook(const QString &what, const QString &who, const QJSValue &fn) { if (fn.isCallable() && m_hooks.size() < 400) m_hooks << Hook{what, who, fn, m_time + who.toDouble()}; }
void Stage::keep(const QString &k, const QJSValue &v) { if (m_memory.size() > 200 && !m_memory.contains(k)) return; const auto j = QJsonValue::fromVariant(v.toVariant()); m_memory[k.left(60)] = j; if (memory().size() > 200000) m_memory.remove(k); emit remembered(); }
QJSValue Stage::kept(const QString &k) { return m_memory.contains(k) ? m_js->toScriptValue(m_memory[k].toVariant()) : QJSValue(); }

// ---------------------------------------------------------------- playing
void Stage::play(int from)
{
    stop(); m_over = false; m_trouble.clear(); emit troubleChanged(); m_say.clear(); m_hooksDone.clear(); m_sayFor = 0; m_time = 0; m_left = 0; m_next.clear(); m_keys.clear(); m_playing = true; engine(); m_scene = from; load(from); m_cam = {}; emit sceneChanged(); emit playingChanged(); m_beep.tune(m_p["scenes"].toArray().at(from).toObject()["music"].toString());
    const QString code = m_p["code"].toString(); if (!code.trimmed().isEmpty()) { m_since = QDateTime::currentMSecsSinceEpoch(); const QJSValue r = m_js->evaluate(code, "code"); m_since = 0; if (r.isError() || m_js->isInterrupted()) oops(r); }
    fire("start"); m_clock.start(); m_timer.start(); forceActiveFocus(); update();
}
void Stage::stop()
{
    m_timer.stop(); m_beep.hush(); m_quit = true; if (m_dog.joinable()) m_dog.join(); if (!m_playing) return; m_playing = false; m_hooks.clear(); m_calc.clear(); m_vars = QJSValue(); m_cam = {}; m_shake = 0; load(m_scene); m_js.reset(); emit playingChanged(); emit varsChanged(); update();
}
void Stage::finish(bool won, const QString &t) { if (m_over || !m_playing) return; m_over = true; m_beep.tune({}); m_beep.play(won ? "win" : "lose"); emit ended(won, fill(t.isEmpty() ? (won ? "You did it!" : "Game over") : t)); }
void Stage::say(const QString &t, double s) { m_say = t.left(300); m_sayFor = qBound(.2, s, 60.); }
void Stage::go(const QString &n) { m_next = n; }
void Stage::spark(double x, double y, const QColor &c, int n) { if (m_bits.size() < 300) for (int i = 0; i < n; i++) { const double a = rnd(0, 6.28), v = rnd(60, 260); m_bits << Bit{x, y, std::cos(a) * v, std::sin(a) * v - 90, rnd(.35, .7), c}; } }
void Stage::hurt(Thing &t)
{
    if (t.blink > 0 || m_over) return; const double l = var("lives").toNumber() - 1; setVar("lives", std::max(0., l)); m_beep.play("hit"); m_shake = .3; spark(t.x, t.y, QColor("#FF5D73"), 12); fire("hurt", &t);
    if (l <= 0) { t.visible = false; finish(false, {}); return; } t.x = t.sx; t.y = t.sy; t.vx = t.vy = 0; t.blink = 1.6;
}
void Stage::moveBy(Thing &t, double dx, double dy, bool solid) // stops at walls, first sideways, then up and down
{
    const auto walls = [&](const Thing &o) { return &o != &t && !o.gone && o.visible && (o.role == "solid" || o.role == "mover"); };
    t.x += dx; if (solid) for (auto *o : m_t) if (walls(*o) && t.hits(*o, 1) && std::abs(t.y - o->y) * 2 < t.h + o->h - 6) { if (dx > 0) t.x = o->x - (o->w + t.w) / 2; else if (dx < 0) t.x = o->x + (o->w + t.w) / 2; else continue; if (t.role == "ball" || t.role == "walker") t.vx = -t.vx, t.dir = -t.dir; else t.vx = 0; if (t.role == "ball") fire("touch", &t, o); }
    t.y += dy; t.ground = false; t.on = nullptr; if (solid) for (auto *o : m_t) if (walls(*o) && t.hits(*o)) { if (dy >= 0 && t.y - dy + t.h / 2 <= o->y - o->h / 2 + 12) { t.y = o->y - (o->h + t.h) / 2; if (t.role == "ball") { t.vy = -std::abs(t.vy); fire("touch", &t, o); } else t.vy = 0; t.ground = true; t.on = o; } else if (dy < 0) { t.y = o->y + (o->h + t.h) / 2; t.vy = t.role == "ball" ? std::abs(t.vy) : 0; if (t.role == "ball") fire("touch", &t, o); } }
}
void Stage::act(Thing &t, double dt)
{
    const auto sc = m_p["scenes"].toArray().at(m_scene).toObject(); const double G = sc["gravity"].toBool(true) ? num(sc, "pull", 1700, 0, 8000) : 0; const QSizeF W = world(); t.age += dt; t.blink = std::max(0., t.blink - dt); t.pop = std::max(0., t.pop - dt * 4);
    const bool one = t.keys != "wasd", two = t.keys != "arrows"; const auto dn = [&](const char *a, const char *b) { return (one && m_keys.contains(a)) || (two && m_keys.contains(b)); }; const double kx = dn("right", "d") - dn("left", "a"), ky = dn("down", "s") - dn("up", "w");
    if (t.role == "hero-jump") {
        t.vx += (kx * t.speed - t.vx) * std::min(1., dt * (t.ground ? 16 : 9)); t.vy = std::min(1400., t.vy + G * dt); t.coyote = t.ground ? .1 : t.coyote - dt; const bool j = (one && (m_down.contains("up") || m_down.contains("space"))) || (two && (m_down.contains("w") || (t.keys == "both" && m_down.contains("space")))); t.buffer = j ? .12 : t.buffer - dt;
        if (t.buffer > 0 && t.coyote > 0) { t.vy = -t.jump; t.buffer = t.coyote = 0; m_beep.play("jump"); } if (t.vy < -200 && !dn("up", "w") && !(one && m_keys.contains("space"))) t.vy += G * dt * 1.4;   // a short press is a small jump
        if (kx) t.flip = kx > 0; double carry = 0; if (t.on) carry = t.on->vx * dt; moveBy(t, t.vx * dt + carry, t.vy * dt, true); t.x = qBound(t.w / 2, t.x, W.width() - t.w / 2); if (t.y > W.height() + t.h) hurt(t);
    } else if (t.role == "hero-walk") { const double k = kx && ky ? .7071 : 1; t.vx += (kx * k * t.speed - t.vx) * std::min(1., dt * 14); t.vy += (ky * k * t.speed - t.vy) * std::min(1., dt * 14); if (kx) t.flip = kx > 0; moveBy(t, t.vx * dt, 0, true); moveBy(t, 0, t.vy * dt, true); t.x = qBound(t.w / 2, t.x, W.width() - t.w / 2); t.y = qBound(t.h / 2, t.y, W.height() - t.h / 2);
    } else if (t.role == "hero-side") { t.vx += (kx * t.speed - t.vx) * std::min(1., dt * 14); if (kx) t.flip = kx > 0; moveBy(t, t.vx * dt, 0, true); t.x = qBound(t.w / 2, t.x, W.width() - t.w / 2);
    } else if (t.role == "walker") { t.vx = t.dir * t.speed; if (G) { t.vy = std::min(1400., t.vy + G * dt); const double ox = t.x; moveBy(t, t.vx * dt, t.vy * dt, true);
            if (t.ground && t.on && (t.x + t.dir * t.w * .3 > t.on->x + t.on->w / 2 || t.x + t.dir * t.w * .3 < t.on->x - t.on->w / 2)) { bool more = false; for (auto *o : m_t) if (o != t.on && (o->role == "solid" || o->role == "mover") && std::abs(o->y - o->h / 2 - (t.on->y - t.on->h / 2)) < 8 && std::abs(t.x + t.dir * t.w * .5 - o->x) * 2 < o->w) more = true; if (!more) { t.dir = -t.dir; t.x = ox; } } if (t.y > W.height() + 200) t.gone = true; }
        else { moveBy(t, t.vx * dt, 0, true); if (std::abs(t.x - t.sx) > t.range) { t.dir = t.x > t.sx ? -1 : 1; } } if (t.x < t.w / 2) t.dir = 1; if (t.x > W.width() - t.w / 2) t.dir = -1; t.flip = t.dir > 0;
    } else if (t.role == "chaser") { Thing *h = nullptr; double best = 1e18; for (auto *o : m_t) if (o->role.startsWith("hero") && o->visible) { const double d = std::hypot(o->x - t.x, o->y - t.y); if (d < best) best = d, h = o; }
        if (h && best > 4) { const double a = std::atan2(h->y - t.y, h->x - t.x); if (G) { t.vx = (h->x > t.x ? 1 : -1) * t.speed; t.vy = std::min(1400., t.vy + G * dt); moveBy(t, t.vx * dt, t.vy * dt, true); } else { t.vx = std::cos(a) * t.speed; t.vy = std::sin(a) * t.speed; moveBy(t, t.vx * dt, 0, true); moveBy(t, 0, t.vy * dt, true); } t.flip = t.vx > 0; }
    } else if (t.role == "faller") { t.y += t.speed * dt; if (t.y > W.height() + t.h) { fire("out", &t); if (t.copy) t.gone = true; else { t.y = -t.h - rnd(0, 160); t.x = rnd(t.w / 2, W.width() - t.w / 2); } }
    } else if (t.role == "flyer") { t.x += t.speed * dt; t.flip = t.speed > 0; if (t.x > W.width() + t.w || t.x < -t.w) { fire("out", &t); if (t.copy) t.gone = true; else { t.x = t.speed > 0 ? -t.w : W.width() + t.w; } }
    } else if (t.role == "shot") { t.y -= t.speed * dt; if (t.y < -t.h) t.gone = true;
    } else if (t.role == "mover") { const double p = std::max(.2, t.range * 2 / std::max(1., std::abs(t.speed))), s = std::sin(t.age / p * 6.28318 - 1.5708) * .5 + .5, nx = t.sx + (t.vertical ? 0 : s * t.range), ny = t.sy - (t.vertical ? s * t.range : 0); t.vx = dt > 0 ? (nx - t.x) / dt : 0; t.vy = dt > 0 ? (ny - t.y) / dt : 0; t.x = nx; t.y = ny;
    } else if (t.role == "ball") { moveBy(t, t.vx * dt, 0, true); moveBy(t, 0, t.vy * dt, true); if (t.x < t.w / 2) { t.x = t.w / 2; t.vx = std::abs(t.vx); } if (t.x > W.width() - t.w / 2) { t.x = W.width() - t.w / 2; t.vx = -std::abs(t.vx); } if (t.y < t.h / 2) { t.y = t.h / 2; t.vy = std::abs(t.vy); }
        for (auto *o : m_t) if ((o->role.startsWith("hero") || o->role == "mouse") && t.hits(*o) && t.vy > 0) { const double k = qBound(-1., (t.x - o->x) / (o->w / 2), 1.), v = std::hypot(t.vx, t.vy) * 1.02; t.vx = v * std::sin(k * 1.05); t.vy = -v * std::cos(k * 1.05); t.y = o->y - (o->h + t.h) / 2; m_beep.play("pop"); }
        if (t.y > W.height() + t.h) { fire("out", &t); if (t.copy) t.gone = true; else { t.x = t.sx; t.y = t.sy; const double a = rnd(-.6, .6); t.vx = std::sin(a) * t.speed; t.vy = -std::cos(a) * t.speed; } }
    } else if (t.role == "mouse") { t.x += (m_mouse.x() - t.x) * std::min(1., dt * 22); if (t.vertical) t.y += (m_mouse.y() - t.y) * std::min(1., dt * 22); t.x = qBound(t.w / 2, t.x, W.width() - t.w / 2);
    } else if (t.role == "spin") t.angle += t.speed * dt; else if (t.vx || t.vy) { t.x += t.vx * dt; t.y += t.vy * dt; }
}
void Stage::step(double dt)
{
    m_time += dt; for (int i = 0; i < m_t.size(); i++) if (!m_t[i]->gone && m_t[i]->visible && m_t[i] != m_drag) act(*m_t[i], dt);
    // who touches whom
    QSet<QString> now; const QList<Thing *> l = m_t; static const QSet<QString> S{"coin", "danger", "goal", "spring", "walker", "chaser", "faller", "flyer", "ball", "shot", "power"};
    for (int i = 0; i < l.size(); i++) { Thing *a = l[i]; if (a->gone || !a->visible || a->role == "still" || a->role == "solid") continue;
        for (int j = 0; j < l.size(); j++) { Thing *b = l[j]; if (i == j || b->gone || !a->hits(*b, b->kind == "emoji" ? std::min(a->w, b->w) * .22 : 2)) continue; const QString k = a->id + "|" + b->id; now.insert(k); const bool hero = a->role.startsWith("hero") || a->role == "mouse";
            if (hero && S.contains(b->role)) {
                if (b->role == "coin") { b->gone = true; setVar("score", var("score").toNumber() + 1); m_beep.play("coin"); spark(b->x, b->y, QColor("#FFC93E")); fire("touch", a, b); continue; }
                if (b->role == "goal" && !m_touch.contains(k)) { fire("touch", a, b); if (m_next.isEmpty() && !m_over) { if (m_scene + 1 < m_p["scenes"].toArray().size()) { m_beep.play("win"); m_next = "next"; } else finish(true, {}); } continue; }
                if (b->role == "spring" && a->vy >= 0) { a->vy = -a->jump * 1.55; b->pop = 1; m_beep.play("power"); }
                else if (b->role == "walker" && b->stomp && a->role == "hero-jump" && a->vy > 60 && a->y < b->y - b->h * .15) { b->gone = true; a->vy = -a->jump * .6; m_beep.play("pop"); spark(b->x, b->y, QColor("#FFFFFF")); setVar("score", var("score").toNumber() + 1); fire("touch", a, b); continue; }
                else if (b->role == "danger" || b->role == "walker" || b->role == "chaser") hurt(*a);
            }
            if (!m_touch.contains(k)) fire("touch", a, b); if (a->gone) break; } }
    m_touch = now; const auto rules = m_p["rules"].toArray();
    for (const auto &v : rules) { const auto r = v.toObject(); if (r["when"].toString() != "every") continue; const double n = std::max(.05, num(r, "n", 1)); if (r["scene"].toInt(-1) >= 0 && r["scene"].toInt() != m_scene) continue; if (std::floor(m_time / n) > std::floor((m_time - dt) / n)) run(r["do"].toArray(), nullptr, nullptr); }
    for (int i = 0; i < m_hooks.size() && m_playing; i++) { auto h = m_hooks[i]; if (h.what == "tick") call(h.fn, {dt}); else if ((h.what == "every" || h.what == "after") && m_time >= h.at) { if (h.what == "after") { m_hooks.removeAt(i--); } else m_hooks[i].at = m_time + std::max(.02, h.who.toDouble()); call(h.fn); } }
    if (!m_playing) return; for (auto &b : m_bits) { b.x += b.vx * dt; b.y += b.vy * dt; b.vy += 700 * dt; b.t -= dt; } m_bits.removeIf([](const Bit &b) { return b.t <= 0; });
    for (int i = m_t.size() - 1; i >= 0; i--) if (m_t[i]->gone) m_t.takeAt(i)->deleteLater(); m_t += m_fresh; m_fresh.clear(); m_down.clear();
}
void Stage::tick()
{
    double dt = std::min(.1, m_clock.nsecsElapsed() / 1e9); m_clock.start(); m_sayFor = std::max(0., m_sayFor - dt); m_shake = std::max(0., m_shake - dt); if (m_over) { update(); return; }
    m_left += dt; while (m_left >= 1 / 60. && m_playing && !m_over) { m_left -= 1 / 60.; step(1 / 60.); } if (!m_playing) return; if ((m_varTick += dt) > .25) { m_varTick = 0; m_vars.setProperty("time", std::floor(m_time * 10) / 10); emit varsChanged();
        // "when score reaches 10", once
        for (const auto &v : m_p["rules"].toArray()) { const auto r = v.toObject(); if (r["when"].toString() != "var" || (r["scene"].toInt(-1) >= 0 && r["scene"].toInt() != m_scene)) continue; const QString k = "var|" + QString::fromUtf8(QJsonDocument(r).toJson(QJsonDocument::Compact)); bool ok; const QJSValue x = calc("(" + r["v"].toString("score") + ") " + (QStringList{">=", "<=", "==", ">", "<", "!="}.contains(r["op"].toString()) ? r["op"].toString() : ">=") + " (" + r["n"].toVariant().toString() + ")", &ok); const bool on = ok && x.toBool(); if (on && !m_down.contains(k) && !m_hooksDone.contains(k)) { m_hooksDone.insert(k); run(r["do"].toArray(), nullptr, nullptr); } else if (!on) m_hooksDone.remove(k); } }
    if (!m_next.isEmpty()) { const auto sc = m_p["scenes"].toArray(); int n = -1; if (m_next == "next") n = m_scene + 1; else if (m_next == "again") n = m_scene; else { for (int i = 0; i < sc.size(); i++) if (sc[i].toObject()["name"].toString() == m_next) n = i; if (n < 0) { bool ok; const int k = m_next.toInt(&ok); if (ok) n = k - 1; } } m_next.clear(); if (n >= 0 && n < sc.size()) { m_scene = n; load(n); m_cam = {}; m_fade = 1; m_beep.tune(sc[n].toObject()["music"].toString()); emit sceneChanged(); fire("start"); } }
    m_fade = std::max(0., m_fade - dt * 3); const QSizeF W = world(), V(num(m_p, "w", 960, 200, 4000), num(m_p, "h", 540, 200, 4000)); if (W.width() > V.width() || W.height() > V.height()) for (auto *t : m_t) if (t->role.startsWith("hero")) { const QPointF c(qBound(0., t->x - V.width() / 2, W.width() - V.width()), qBound(0., t->y - V.height() / 2, W.height() - V.height())); m_cam += (c - m_cam) * std::min(1., dt * 7); break; }
    update();
}
void Stage::fire(const QString &what, Thing *a, Thing *b, const QString &arg)
{
    if (!m_js || m_depth > 12) return; m_depth++; QPointer<Thing> pa(a), pb(b);
    for (const auto &v : m_p["rules"].toArray()) { const auto r = v.toObject(); if (r["when"].toString() != what || (r["scene"].toInt(-1) >= 0 && r["scene"].toInt() != m_scene)) continue;
        if (what == "key" ? r["key"].toString() != arg : what == "touch" ? !(named(a, r["a"].toString()) && named(b, r["b"].toString())) : r["a"].toString().isEmpty() ? false : !named(a, r["a"].toString())) continue; run(r["do"].toArray(), pa, pb); if (!m_playing) break; }
    if (m_playing) for (const auto &h : QList<Hook>(m_hooks)) if (h.what == what && (h.who.isEmpty() || h.who == arg || named(pa, h.who))) call(h.fn, {pa ? m_js->newQObject(pa) : QJSValue(arg), pb ? m_js->newQObject(pb) : QJSValue()});
    m_depth--;
}
void Stage::run(const QJsonArray &acts, Thing *a, Thing *b)
{
    QPointer<Thing> pa(a), pb(b); const QSizeF W = world(), V(num(m_p, "w", 960, 200, 4000), num(m_p, "h", 540, 200, 4000));
    const auto who = [&](const QString &n) { QList<Thing *> l; if (n == "it") { if (pa) l << pa; } else if (n == "other") { if (pb) l << pb; } else for (auto *t : m_t + m_fresh) if (!t->gone && named(t, n)) l << t; return l; };
    const auto value = [&](const QJsonObject &o, const char *k) -> QJSValue { const auto v = o[QLatin1String(k)]; if (v.isDouble()) return v.toDouble(); const QString s = v.toString(); if (s.startsWith('=')) { bool ok; const QJSValue r = calc(s.mid(1), &ok); return ok ? r : QJSValue("?"); } bool n; const double d = s.toDouble(&n); return n ? QJSValue(d) : QJSValue(fill(s)); };
    for (const auto &v : acts) { if (!m_playing) return; const auto o = v.toObject(); const QString k = o["a"].toString(), x = o["x"].toString();
        if (k == "add") setVar(o["v"].toString("score"), var(o["v"].toString("score")).toNumber() + value(o, "n").toNumber()); else if (k == "set") setVar(o["v"].toString("score"), value(o, "n")); else if (k == "say") say(fill(o["t"].toString()), num(o, "n", 2)); else if (k == "go") go(o["t"].toString("next")); else if (k == "win") finish(true, o["t"].toString()); else if (k == "lose") finish(false, o["t"].toString()); else if (k == "sound") m_beep.play(o["t"].toString("pop")); else if (k == "music") m_beep.tune(o["t"].toString()); else if (k == "shake") shake(num(o, "n", .4));
        else if (k == "save") keep(o["v"].toString("score"), var(o["v"].toString("score"))); else if (k == "load") { const QJSValue m = kept(o["v"].toString("score")); if (!m.isUndefined()) setVar(o["v"].toString("score"), m); }
        else if (k == "make") { const QString at = o["at"].toString("random"); double px = rnd(40, W.width() - 40), py = rnd(40, W.height() - 40); if (at == "top") py = -30; else if (at == "right") { px = m_cam.x() + V.width() + 40; } else if (at == "it" || at == "other") { if (auto *t = at == "it" ? pa.data() : pb.data()) px = t->x, py = t->y; } else if (at != "random") { const auto l = who(at); if (!l.isEmpty()) px = l[0]->x, py = l[0]->y - l[0]->h / 2; } spawn(x, px, py); }
        else for (auto *t : who(x)) { if (k == "hide") t->visible = false; else if (k == "show") t->visible = true; else if (k == "remove") { t->gone = true; spark(t->x, t->y, QColor("#FFFFFF"), 6); } else if (k == "move") { t->x += value(o, "dx").toNumber(); t->y += value(o, "dy").toNumber(); } else if (k == "place") { t->x = rnd(t->w, W.width() - t->w); t->y = rnd(t->h, W.height() - t->h); } else if (k == "home") { t->x = t->sx; t->y = t->sy; t->vx = t->vy = 0; }
            else if (k == "text") t->text = fill(o["t"].toString()); else if (k == "look") { t->look = o["t"].toString(); if (t->kind != "emoji" && t->look.startsWith('#')) t->color = t->look; } else if (k == "speed") t->speed = value(o, "n").toNumber(); else if (k == "jump") { t->vy = -t->jump; t->ground = false; } else if (k == "turn") t->angle += value(o, "n").toNumber(); else if (k == "grow") { const double f = qBound(.05, value(o, "n").toNumber() / 100, 20.); t->w = qBound(4., t->w * f, 4000.); t->h = qBound(4., t->h * f, 4000.); } else if (k == "bounce") t->pop = 1;
            else if (k == "line") { const QString s = fill(o["t"].toString()).trimmed(); if (!s.isEmpty() && t->lines.size() < 500) t->lines << s; } else if (k == "clear") { t->lines.clear(); t->ticked.clear(); if (t->kind == "input") t->text.clear(); } else if (k == "hurt") hurt(*t); } }
}

// ---------------------------------------------------------------- mouse and keys
Thing *Stage::under(const QPointF &p, bool any) const { for (int i = m_t.size() - 1; i >= 0; i--) { auto *t = m_t[i]; if (t->gone || (!any && !t->visible)) continue; if (std::abs(p.x() - t->x) * 2 <= std::max(t->w, any ? 14. : 0.) && std::abs(p.y() - t->y) * 2 <= std::max(t->h, any ? 14. : 0.)) return t; } return nullptr; }
QString Stage::thingAt(double x, double y) const { auto *t = under(toScene(x, y), true); return t ? t->id : QString(); }
void Stage::mousePressEvent(QMouseEvent *e)
{
    if (!m_playing) { e->ignore(); return; } forceActiveFocus(); m_mouse = toScene(e->position().x(), e->position().y()); m_mouseDown = true; m_focus = nullptr; for (auto *t : m_t) t->focus = false; if (m_over) return;
    for (int i = m_t.size() - 1; i >= 0; i--) { auto *t = m_t[i]; if (t->gone || !t->visible || std::abs(m_mouse.x() - t->x) * 2 > t->w || std::abs(m_mouse.y() - t->y) * 2 > t->h) continue; if (t->kind == "input") { t->focus = true; m_focus = t; break; }
        if (t->kind == "list") { const int n = int((m_mouse.y() - (t->y - t->h / 2) - 10) / (t->size * 1.7)); if (n >= 0 && n < t->lines.size()) { if (t->ticks) { if (m_mouse.x() > t->x + t->w / 2 - t->size * 1.8) { t->lines.removeAt(n); QSet<int> s; for (int q : t->ticked) if (q != n) s.insert(q > n ? q - 1 : q); t->ticked = s; } else if (!t->ticked.remove(n)) t->ticked.insert(n); m_beep.play("click"); } fire("click", t); } break; }
        if (t->role == "drag") { m_drag = t; m_dragOff = QPointF(t->x, t->y) - m_mouse; m_t.move(i, m_t.size() - 1); } if (t->kind == "button") { t->pop = 1; m_beep.play("click"); } fire("click", t); break; }
    fire("tap");
}
void Stage::mouseMoveEvent(QMouseEvent *e) { if (!m_playing) { e->ignore(); return; } m_mouse = toScene(e->position().x(), e->position().y()); if (m_drag) { m_drag->x = m_mouse.x() + m_dragOff.x(); m_drag->y = m_mouse.y() + m_dragOff.y(); } }
void Stage::mouseReleaseEvent(QMouseEvent *) { m_mouseDown = false; if (m_drag) { auto *t = m_drag.data(); m_drag = nullptr; if (m_playing) fire("drop", t); } }
void Stage::hoverMoveEvent(QHoverEvent *e) { if (m_playing) m_mouse = toScene(e->position().x(), e->position().y()); }
static QString keyName(QKeyEvent *e) { switch (e->key()) { case Qt::Key_Left: return "left"; case Qt::Key_Right: return "right"; case Qt::Key_Up: return "up"; case Qt::Key_Down: return "down"; case Qt::Key_Space: return "space"; case Qt::Key_Return: case Qt::Key_Enter: return "enter"; case Qt::Key_Backspace: return "backspace"; } const int k = e->key(); return k >= Qt::Key_0 && k <= Qt::Key_Z ? QString(QChar(k)).toLower() : QString(); }
void Stage::press(const QString &k) { if (!m_playing || k.isEmpty() || m_keys.contains(k)) return; m_keys.insert(k); m_down.insert(k); if (!m_over) fire("key", nullptr, nullptr, k); }
void Stage::release(const QString &k) { m_keys.remove(k); }
void Stage::keyPressEvent(QKeyEvent *e)
{
    if (!m_playing) { e->ignore(); return; }
    if (m_focus && !e->text().isEmpty() && e->key() != Qt::Key_Escape) { if (e->key() == Qt::Key_Backspace) m_focus->text.chop(1); else if (e->key() == Qt::Key_Return || e->key() == Qt::Key_Enter) fire("enter", m_focus); else if (e->text()[0].isPrint() && m_focus->text.size() < 200) m_focus->text += e->text(); return; }
    const QString k = keyName(e); if (k.isEmpty()) { e->ignore(); return; } if (!e->isAutoRepeat()) press(k);
}
void Stage::keyReleaseEvent(QKeyEvent *e) { if (!e->isAutoRepeat()) release(keyName(e)); }

// ---------------------------------------------------------------- drawing
QImage Stage::emoji(const QString &t, int px)
{
    px = qBound(12, (px + 7) / 8 * 8, 512); const QString k = t + QChar(1) + QString::number(px); auto i = m_pics.find(k); if (i != m_pics.end()) return *i; if (m_pics.size() > 400) m_pics.clear();
    QImage big(160, 160, QImage::Format_ARGB32_Premultiplied); big.fill(Qt::transparent); { QPainter p(&big); QFont f("Noto Color Emoji"); f.setPixelSize(118); p.setFont(f); p.setPen(Qt::black); p.drawText(QRectF(-40, -20, 240, 200), Qt::AlignCenter, QString(t).replace(QString::fromUtf8("\uFE0F\u200D"), QString::fromUtf8("\u200D"))); }
    return m_pics[k] = big.copy(8, 8, 144, 144).scaled(px, px, Qt::KeepAspectRatio, Qt::SmoothTransformation);
}
QImage Stage::image(const QString &d)
{
    if (!d.startsWith("data:image/")) return {}; const QString k = "~" + QString::number(qHash(d)) + QString::number(d.size()); auto i = m_pics.find(k); if (i != m_pics.end()) return *i; QByteArray b = QByteArray::fromBase64(d.mid(d.indexOf(',') + 1).toLatin1()); QBuffer f(&b); f.open(QIODevice::ReadOnly); QImageReader r(&f); r.setDecideFormatFromContent(true); const QSize s = r.size(); return m_pics[k] = s.isValid() && s.width() <= 4096 && s.height() <= 4096 && (r.format() == "png" || r.format() == "jpeg" || r.format() == "webp") ? r.read().convertToFormat(QImage::Format_ARGB32_Premultiplied) : QImage();
}
QString Stage::picture(const QString &file) const { QImageReader r(file); r.setAutoTransform(true); QImage i = r.read(); if (i.isNull()) return {}; if (std::max(i.width(), i.height()) > 640) i = i.scaled(640, 640, Qt::KeepAspectRatio, Qt::SmoothTransformation); QByteArray b; QBuffer f(&b); f.open(QIODevice::WriteOnly); const bool a = i.hasAlphaChannel(); i.save(&f, a ? "PNG" : "JPG", a ? -1 : 88); return QString(a ? "data:image/png;base64," : "data:image/jpeg;base64,") + QString::fromLatin1(b.toBase64()); }
// text with emoji in it. "❤️" is also a plain letter in most fonts, so what's meant as an emoji is said here
static QSizeF words(QPainter *p, const QFont &f, const QRectF &r, Qt::Alignment al, QString s, bool paint = true)
{
    s.replace(QString::fromUtf8("\uFE0F\u200D"), QString::fromUtf8("\u200D")); s.replace('\n', QChar::LineSeparator); QTextLayout l(s, f); QTextOption o(al); o.setWrapMode(QTextOption::WrapAtWordBoundaryOrAnywhere); l.setTextOption(o);
    QList<QTextLayout::FormatRange> fs; QTextCharFormat k; k.setFontFamilies({"Noto Color Emoji"}); for (int i = 0; i < s.size();) { const char32_t c = s[i].isHighSurrogate() && i + 1 < s.size() ? QChar::surrogateToUcs4(s[i], s[i + 1]) : s[i].unicode(); int n = c > 0xFFFF ? 2 : 1; const bool e = c >= 0x1F000 || c == 0x200D || (i + n < s.size() && s[i + n].unicode() == 0xFE0F); if (i + n < s.size() && s[i + n].unicode() == 0xFE0F) n++; if (e) { if (!fs.isEmpty() && fs.last().start + fs.last().length == i) fs.last().length += n; else fs << QTextLayout::FormatRange{i, n, k}; } i += n; }
    l.setFormats(fs); l.beginLayout(); double y = 0, w = 0; for (;;) { QTextLine q = l.createLine(); if (!q.isValid()) break; q.setLineWidth(r.width()); q.setPosition({0, y}); y += q.height(); w = std::max(w, q.naturalTextWidth()); } l.endLayout(); if (paint) l.draw(p, QPointF(r.x(), r.center().y() - y / 2)); return {w, y};
}
void Stage::draw(QPainter *p, const Thing &t, bool edit)
{
    if (t.gone || (!t.visible && !edit) || (t.blink > 0 && int(t.blink * 12) % 2)) return; p->save(); p->translate(t.x, t.y); if (t.angle) p->rotate(t.angle); if (t.pop > 0) { const double s = 1 + .16 * std::sin(t.pop * 3.14159); p->scale(s, 2 - s); } double o = t.opacity * (t.visible ? 1 : .35); p->setOpacity(o);
    const QRectF r(-t.w / 2, -t.h / 2, t.w, t.h); const QColor c(t.color); QFont f("Inter"); f.setPixelSize(std::max(1., t.size)); f.setBold(t.bold); p->setFont(f); const QString txt = t.text.contains('{') && m_playing ? fill(t.text) : t.text; const auto al = t.align == "left" ? Qt::AlignLeft : t.align == "right" ? Qt::AlignRight : Qt::AlignHCenter;
    if (t.kind == "emoji") { const double z = p->worldTransform().m11() ? std::abs(p->worldTransform().m11()) : 1; if (t.flip) p->scale(-1, 1); const double s = std::min(t.w, t.h); p->drawImage(QRectF(-s / 2, -s / 2, s, s), emoji(t.look, int(s * std::min(2., std::hypot(p->worldTransform().m11(), p->worldTransform().m12()) ? std::hypot(p->worldTransform().m11(), p->worldTransform().m12()) : z)))); }
    else if (t.kind == "picture") { const QImage i = image(t.look); if (t.flip) p->scale(-1, 1); if (!i.isNull()) p->drawImage(r, i); else { p->setPen(QPen(QColor("#8A93A5"), 2, Qt::DashLine)); p->drawRect(r); } }
    else if (t.kind == "circle") { p->setPen(Qt::NoPen); p->setBrush(c); p->drawEllipse(r); }
    else if (t.kind == "spike") { QPainterPath q; const int n = std::max(1, int(std::round(t.w / t.h * 1.2))); for (int i = 0; i < n; i++) { const double a = r.x() + r.width() * i / n, b = r.width() / n; q.moveTo(a, r.bottom()); q.lineTo(a + b / 2, r.top()); q.lineTo(a + b, r.bottom()); } p->setPen(Qt::NoPen); p->setBrush(c); p->drawPath(q); }
    else if (t.kind == "text") { p->setPen(c); words(p, f, r, al, txt); }
    else if (t.kind == "input") { p->setPen(QPen(t.focus ? QColor("#2F7DF6") : QColor("#C5CBD8"), t.focus ? 3 : 2)); p->setBrush(Qt::white); p->drawRoundedRect(r, 9, 9); const bool none = txt.isEmpty(); p->setPen(none ? QColor("#9AA3B5") : QColor("#1B2030")); f.setBold(false); p->setFont(f); p->setClipRect(r.adjusted(8, 0, -8, 0), Qt::IntersectClip); p->drawText(r.adjusted(12, 0, -12, 0), Qt::AlignVCenter | (none || QFontMetricsF(f).horizontalAdvance(txt) < r.width() - 26 ? Qt::AlignLeft : Qt::AlignRight), (none && !t.focus ? t.look : txt) + (t.focus && int(m_time * 2) % 2 == 0 ? "|" : "")); }
    else if (t.kind == "list") { p->setPen(QPen(QColor("#DDE2EB"), 2)); p->setBrush(Qt::white); p->drawRoundedRect(r, t.round, t.round); p->setClipRect(r, Qt::IntersectClip); f.setBold(false); const double lh = t.size * 1.7; const QStringList l = m_playing ? t.lines : t.text.split('\n', Qt::SkipEmptyParts); for (int i = 0; i < l.size() && i * lh < t.h; i++) { const QRectF q(r.x() + 14, r.y() + 10 + i * lh, r.width() - 28, lh); const bool k = t.ticked.contains(i); if (t.ticks) { const QRectF b(q.x(), q.center().y() - t.size * .42, t.size * .84, t.size * .84); p->setPen(QPen(k ? c : QColor("#B9C1D0"), 2)); p->setBrush(k ? QBrush(c) : QBrush(Qt::NoBrush)); p->drawEllipse(b); if (k) { p->setPen(QPen(Qt::white, t.size * .12, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin)); p->drawPolyline(QPolygonF{b.topLeft() + QPointF(b.width() * .28, b.height() * .52), b.topLeft() + QPointF(b.width() * .44, b.height() * .68), b.topLeft() + QPointF(b.width() * .73, b.height() * .34)}); } } f.setStrikeOut(k); p->setFont(f); p->setPen(k ? QColor("#9AA3B5") : QColor("#1B2030")); p->drawText(q.adjusted(t.ticks ? t.size * 1.3 : 0, 0, t.ticks ? -t.size * 1.2 : 0, 0), Qt::AlignVCenter | Qt::AlignLeft, l[i]); if (t.ticks && m_playing) { f.setStrikeOut(false); p->setFont(f); p->setPen(QColor("#B9C1D0")); p->drawText(q, Qt::AlignVCenter | Qt::AlignRight, "×"); } } }
    else { p->setPen(Qt::NoPen); if (t.kind == "button") { p->setBrush(QColor(0, 0, 0, 34)); p->drawRoundedRect(r.translated(0, 4), t.round, t.round); } const double q = std::min(t.round, std::min(t.w, t.h) / 2); p->setBrush(c); p->drawRoundedRect(r, q, q); if (t.role == "solid" && t.look == "grass") { QPainterPath a; a.addRoundedRect(r, q, q); p->setClipPath(a, Qt::IntersectClip); p->setBrush(QColor("#5BC24C")); p->drawRect(QRectF(r.x(), r.y(), r.width(), std::min(16., t.h * .4))); }
        if (!txt.isEmpty()) { p->setPen(qGray(c.rgb()) > 165 ? QColor("#1B2030") : Qt::white); words(p, f, r.adjusted(6, 0, -6, 0), Qt::AlignHCenter, txt); } }
    p->restore();
}
void Stage::paint(QPainter *p)
{
    const auto v = view(); const double z = zoom(); const auto sc = m_p["scenes"].toArray().at(m_scene).toObject(); p->setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform); const QColor a(sc["sky"].toString("#8FD3FF")), b(sc["sky2"].toString(sc["sky"].toString("#8FD3FF")));
    p->save(); p->setClipRect(v); QLinearGradient g(v.topLeft(), v.bottomLeft()); g.setColorAt(0, a); g.setColorAt(1, b); p->fillRect(v, g); const QImage back = image(sc["back"].toString()); if (!back.isNull()) { const QSizeF s = QSizeF(back.size()).scaled(v.size(), Qt::KeepAspectRatioByExpanding); p->drawImage(QRectF(v.center() - QPointF(s.width(), s.height()) / 2, s), back); }
    p->translate(v.topLeft()); p->scale(z, z); if (m_shake > 0) p->translate(rnd(-9, 9) * std::min(1., m_shake * 3), rnd(-9, 9) * std::min(1., m_shake * 3)); const QPointF c(std::round(m_cam.x() * z) / z, std::round(m_cam.y() * z) / z); p->translate(-c); const QRectF seen(c, v.size() / z);
    if (!m_playing && m_grid) { QColor q = qGray(a.rgb()) > 128 ? QColor(0, 0, 0, 20) : QColor(255, 255, 255, 26); p->setPen(QPen(q, 1 / z)); for (double x = std::floor(seen.left() / 40) * 40; x < seen.right(); x += 40) p->drawLine(QPointF(x, seen.top()), QPointF(x, seen.bottom())); for (double y = std::floor(seen.top() / 40) * 40; y < seen.bottom(); y += 40) p->drawLine(QPointF(seen.left(), y), QPointF(seen.right(), y)); }
    for (auto *t : m_t) if (QRectF(t->x - t->w, t->y - t->h, t->w * 2, t->h * 2).intersects(seen)) draw(p, *t, !m_playing);
    p->setPen(Qt::NoPen); for (const auto &q : m_bits) { QColor k = q.c; k.setAlphaF(std::min(1., q.t * 2.5)); p->setBrush(k); p->drawEllipse(QPointF(q.x, q.y), 4, 4); }
    if (!m_playing) for (auto *t : m_t) if (m_picked.contains(t->id)) { p->save(); p->translate(t->x, t->y); p->rotate(t->angle); const QRectF r(-t->w / 2, -t->h / 2, t->w, t->h); p->setBrush(Qt::NoBrush); p->setPen(QPen(Qt::white, 4 / z)); p->drawRect(r); p->setPen(QPen(QColor("#2F7DF6"), 2 / z)); p->drawRect(r); if (m_picked.size() == 1) { p->setBrush(Qt::white); const double h = 5 / z; for (const QPointF &q : {r.topLeft(), r.topRight(), r.bottomLeft(), r.bottomRight(), QPointF(r.right(), 0), QPointF(0, r.bottom())}) p->drawRect(QRectF(q.x() - h, q.y() - h, 2 * h, 2 * h)); } p->restore(); }
    p->restore(); if (m_fade > 0) { p->fillRect(v, QColor(0, 0, 0, int(255 * m_fade))); }
    if (m_playing && m_sayFor > 0) { QFont f("Inter"); f.setPixelSize(std::max(11, int(22 * z))); f.setBold(true); p->setFont(f); const QSizeF q = words(p, f, QRectF(0, 0, v.width() * .7, 9999), Qt::AlignHCenter, m_say, false); const QRectF r(v.center().x() - q.width() / 2 - 22 * z, v.y() + v.height() * .14, q.width() + 44 * z, q.height() + 26 * z); p->setOpacity(std::min(1., m_sayFor * 4)); p->setPen(Qt::NoPen); p->setBrush(QColor(20, 24, 38, 225)); p->drawRoundedRect(r, 14 * z, 14 * z); p->setPen(Qt::white); words(p, f, QRectF(v.center().x() - v.width() * .35, r.y(), v.width() * .7, r.height()), Qt::AlignHCenter, m_say); }
}

// ---------------------------------------------------------------- files
void Stage::nudge(const QString &id, double x, double y, double w, double h, double angle) { for (auto *t : m_t) if (t->id == id) { t->x = x; t->y = y; t->w = w; t->h = h; t->angle = angle; } update(); }
QVariantList Stage::list(const QString &dir) const
{
    QVariantList l; for (const auto &i : QDir(dir).entryInfoList({"*.nexapp"}, QDir::Files, QDir::Time)) { const auto p = open(i.filePath()); if (!p.isEmpty()) l << QVariantMap{{"file", i.filePath()}, {"name", p["name"]}, {"icon", p["icon"]}, {"sum", p["sum"]}, {"t", i.lastModified()}}; } return l;
}
bool Stage::save(const QString &file, const QVariantMap &proj)
{
    QMap<QString, QByteArray> m; m["project.json"] = QJsonDocument(QJsonObject::fromVariantMap(proj)).toJson(QJsonDocument::Compact); QImage i(256, 256, QImage::Format_ARGB32_Premultiplied); i.fill(Qt::transparent);
    { QPainter p(&i); p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform); const auto ic = proj["icon"].toMap(); QLinearGradient g(0, 0, 0, 256); const QColor c(ic["color"].toString().isEmpty() ? "#3E6DF0" : ic["color"].toString()); g.setColorAt(0, c.lighter(125)); g.setColorAt(1, c.darker(120)); p.setBrush(g); p.setPen(Qt::NoPen); p.drawRoundedRect(QRectF(10, 10, 236, 236), 56, 56); const QString l = ic["look"].toString(); const QImage q = l.startsWith("data:") ? image(l) : emoji(l.isEmpty() ? "🎮" : l, 160); const QSizeF s = QSizeF(q.size()).scaled(156, 156, Qt::KeepAspectRatio); p.drawImage(QRectF(QPointF(128 - s.width() / 2, 128 - s.height() / 2), s), q); }
    QBuffer b(&m["icon.png"]); b.open(QIODevice::WriteOnly); i.save(&b, "PNG"); b.close(); QDir().mkpath(QFileInfo(file).path()); QSaveFile f(file); return f.open(QIODevice::WriteOnly) && f.write(zipMake(m)) > 0 && f.commit();
}
QVariantMap Stage::open(const QString &file) const { QFile f(file); if (!f.open(QIODevice::ReadOnly) || f.size() > 90000000) return {}; const auto o = QJsonDocument::fromJson(zipRead(f.readAll(), "project.json")).object(); return o["maker"].toInt() ? o.toVariantMap() : QVariantMap(); }
