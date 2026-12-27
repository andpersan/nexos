#pragma once
#include "beep.h"
#include <QElapsedTimer>
#include <QImage>
#include <QJSEngine>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QPointer>
#include <QQuickPaintedItem>
#include <QSet>
#include <QTimer>
#include <atomic>
#include <memory>
#include <thread>
// The stage of App Maker: draws a scene, and plays it. What people build is only data. Their own code runs in an engine of its own
// that knows nothing but the stage: no files, no network, no other apps.
class Stage;
class Thing : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString name MEMBER name)
    Q_PROPERTY(double x MEMBER x WRITE setX) Q_PROPERTY(double y MEMBER y WRITE setY) Q_PROPERTY(double w MEMBER w) Q_PROPERTY(double h MEMBER h) Q_PROPERTY(double vx MEMBER vx) Q_PROPERTY(double vy MEMBER vy)
    Q_PROPERTY(double angle MEMBER angle) Q_PROPERTY(double speed MEMBER speed) Q_PROPERTY(double opacity MEMBER opacity) Q_PROPERTY(bool visible MEMBER visible) Q_PROPERTY(QString text MEMBER text) Q_PROPERTY(QString look MEMBER look) Q_PROPERTY(QString color MEMBER color) Q_PROPERTY(QString role MEMBER role) Q_PROPERTY(bool grounded MEMBER ground)
public:
    QString id, name, kind, look, text, color, role; double x = 0, y = 0, w = 60, h = 60, vx = 0, vy = 0, angle = 0, speed = 200, jump = 620, opacity = 1, size = 24, round = 12, range = 200; bool visible = true, ground = false, gone = false, flip = false, bold = true, stomp = true, vertical = false, copy = false, focus = false;
    QString keys = "both"; bool ticks = false; double sx = 0, sy = 0, age = 0, coyote = 0, buffer = 0, blink = 0, pop = 0, life = 0; int dir = 1; QStringList lines; QSet<int> ticked; QPointer<Thing> on; QString align = "center";
    void setX(double v) { x = v; } void setY(double v) { y = v; }
    Q_INVOKABLE void remove() { gone = true; } Q_INVOKABLE void show() { visible = true; } Q_INVOKABLE void hide() { visible = false; } Q_INVOKABLE void move(double dx, double dy) { x += dx; y += dy; }
    Q_INVOKABLE bool touches(QObject *o) const { auto *t = qobject_cast<Thing *>(o); return t && hits(*t); }
    bool hits(const Thing &o, double in = 0) const { return visible && o.visible && !gone && !o.gone && std::abs(x - o.x) * 2 < w + o.w - in && std::abs(y - o.y) * 2 < h + o.h - in; }
};
class Stage : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QVariantMap project READ project WRITE setProject NOTIFY projectChanged)
    Q_PROPERTY(int scene READ scene WRITE setScene NOTIFY sceneChanged)
    Q_PROPERTY(bool playing READ playing NOTIFY playingChanged)
    Q_PROPERTY(QStringList picked MEMBER m_picked WRITE setPicked)
    Q_PROPERTY(bool grid MEMBER m_grid WRITE setGrid)
    Q_PROPERTY(bool sound READ sound WRITE setSound NOTIFY projectChanged)
    Q_PROPERTY(QVariantMap vars READ vars NOTIFY varsChanged)
    Q_PROPERTY(QString trouble READ trouble NOTIFY troubleChanged)
    Q_PROPERTY(QString memory READ memory WRITE setMemory NOTIFY remembered)
public:
    explicit Stage(QQuickItem *p = nullptr); ~Stage() override;
    QVariantMap project() const { return m_p.toVariantMap(); } void setProject(const QVariantMap &p); int scene() const { return m_scene; } void setScene(int s); bool playing() const { return m_playing; }
    void setPicked(const QStringList &l) { m_picked = l; update(); } void setGrid(bool g) { m_grid = g; update(); } bool sound() const { return m_beep.on; } void setSound(bool s) { m_beep.on = s; if (!s) m_beep.hush(); emit projectChanged(); }
    QVariantMap vars() const; QString trouble() const { return m_trouble; } QString memory() const { return QString::fromUtf8(QJsonDocument(m_memory).toJson(QJsonDocument::Compact)); } void setMemory(const QString &j) { m_memory = QJsonDocument::fromJson(j.toUtf8()).object(); }
    Q_INVOKABLE void play(int from = 0); Q_INVOKABLE void stop(); Q_INVOKABLE void press(const QString &key); Q_INVOKABLE void release(const QString &key);
    Q_INVOKABLE QPointF toScene(double x, double y) const; Q_INVOKABLE double zoom() const; Q_INVOKABLE QString thingAt(double x, double y) const; Q_INVOKABLE bool save(const QString &file, const QVariantMap &project); Q_INVOKABLE QVariantMap open(const QString &file) const; Q_INVOKABLE QString picture(const QString &file) const; Q_INVOKABLE QStringList soundNames() const { return Beep::names(); } Q_INVOKABLE void hear(const QString &n) { m_beep.play(n); }
    Q_INVOKABLE void nudge(const QString &id, double x, double y, double w, double h, double angle); Q_INVOKABLE QVariantList list(const QString &dir) const; Q_INVOKABLE void look(double x, double y) { const QSizeF W = world(); const double w = m_p["w"].toDouble(960), h = m_p["h"].toDouble(540); m_cam = {qBound(0., x, std::max(0., W.width() - w)), qBound(0., y, std::max(0., W.height() - h))}; update(); } Q_INVOKABLE QPointF camera() const { return m_cam; }
    Q_INVOKABLE void hearTune(const QString &n) { m_beep.tune(n); }
    // what people's own code can do, through Toy below
    void hook(const QString &what, const QString &who, const QJSValue &fn); QObject *find(const QString &name); QJSValue all(const QString &name); QObject *make(const QString &name, double x, double y); void say(const QString &t, double secs = 2); void go(const QString &scene); void win(const QString &t = {}) { finish(true, t); } void lose(const QString &t = {}) { finish(false, t); }
    bool key(const QString &k) const { return m_keys.contains(k.toLower()); } void playSound(const QString &n) { m_beep.play(n); } void playTune(const QString &n) { m_beep.tune(n); } void shake(double s = .3) { m_shake = std::min(2., s); } void keep(const QString &k, const QJSValue &v); QJSValue kept(const QString &k); QPointF mouse() const { return m_mouse; } bool mouseDown() const { return m_mouseDown; } QSizeF world() const;
    void paint(QPainter *p) override;
signals:
    void projectChanged(); void sceneChanged(); void playingChanged(); void varsChanged(); void troubleChanged(); void remembered(); void ended(bool won, const QString &text); void logged(const QString &text);
protected:
    void mousePressEvent(QMouseEvent *e) override; void mouseMoveEvent(QMouseEvent *e) override; void mouseReleaseEvent(QMouseEvent *e) override; void hoverMoveEvent(QHoverEvent *e) override; void keyPressEvent(QKeyEvent *e) override; void keyReleaseEvent(QKeyEvent *e) override; void geometryChange(const QRectF &a, const QRectF &b) override { QQuickPaintedItem::geometryChange(a, b); update(); }
private:
    struct Hook { QString what, who; QJSValue fn; double at = 0; };
    void load(int s); void tick(); void step(double dt); void act(Thing &t, double dt); void moveBy(Thing &t, double dx, double dy, bool solid); Thing *add(const QJsonObject &o); Thing *spawn(const QString &name, double x, double y); void fire(const QString &what, Thing *a = nullptr, Thing *b = nullptr, const QString &arg = {}); void run(const QJsonArray &acts, Thing *a, Thing *b); void hurt(Thing &t); void finish(bool won, const QString &t); void setVar(const QString &k, const QJSValue &v); QJSValue var(const QString &k); QJSValue calc(const QString &e, bool *ok = nullptr); QString fill(const QString &t); QJSValue call(const QJSValue &f, const QJSValueList &a = {}); void engine(); void oops(const QJSValue &e); bool named(const Thing *t, const QString &n) const { return t && (n == t->name || n == "*" || (n == "#hero" && t->role.startsWith("hero"))); }
    void draw(QPainter *p, const Thing &t, bool edit); QRectF view() const; QImage emoji(const QString &t, int px); QImage image(const QString &data); void spark(double x, double y, const QColor &c, int n = 8); Thing *under(const QPointF &p, bool any) const; QPointF cam() const { return m_cam; } void type(QKeyEvent *e);
    QJsonObject m_p, m_memory; int m_scene = 0; bool m_playing = false, m_grid = false, m_over = false; QStringList m_picked; QList<Thing *> m_t; QList<Thing *> m_fresh; QSet<QString> m_keys, m_down; Beep m_beep; QTimer m_timer; QElapsedTimer m_clock; double m_left = 0, m_time = 0, m_shake = 0, m_sayFor = 0, m_fade = 0, m_varTick = 0; QString m_say, m_trouble, m_next; QPointF m_cam, m_mouse; bool m_mouseDown = false; QPointer<Thing> m_drag, m_focus; QPointF m_dragOff;
    std::unique_ptr<QJSEngine> m_js; QJSValue m_vars; QList<Hook> m_hooks; QSet<QString> m_touch, m_hooksDone; struct Bit { double x, y, vx, vy, t; QColor c; }; QList<Bit> m_bits; QHash<QString, QImage> m_pics; int m_depth = 0, m_made = 0; QHash<QString, QJSValue> m_calc; std::thread m_dog; std::atomic<qint64> m_since{0}; std::atomic<bool> m_quit{false}; class Toy *m_toy = nullptr;
};
class Toy : public QObject {
    Q_OBJECT
    Q_PROPERTY(double mouseX READ mx) Q_PROPERTY(double mouseY READ my) Q_PROPERTY(bool mouseDown READ md) Q_PROPERTY(double width READ ww) Q_PROPERTY(double height READ hh)
public:
    explicit Toy(Stage *s) : QObject(s), s(s) {}
    double mx() const { return s->mouse().x(); } double my() const { return s->mouse().y(); } bool md() const { return s->mouseDown(); } double ww() const { return s->world().width(); } double hh() const { return s->world().height(); }
    Q_INVOKABLE void hook(const QString &a, const QString &b, const QJSValue &f) { s->hook(a, b, f); } Q_INVOKABLE QObject *thing(const QString &n) { return s->find(n); } Q_INVOKABLE QJSValue all(const QString &n) { return s->all(n); } Q_INVOKABLE QObject *make(const QString &n, double x, double y) { return s->make(n, x, y); }
    Q_INVOKABLE void say(const QString &t, double n = 2) { s->say(t, n); } Q_INVOKABLE void go(const QString &n) { s->go(n); } Q_INVOKABLE void win(const QString &t = {}) { s->win(t); } Q_INVOKABLE void lose(const QString &t = {}) { s->lose(t); } Q_INVOKABLE bool key(const QString &k) const { return s->key(k); }
    Q_INVOKABLE void sound(const QString &n) { s->playSound(n); } Q_INVOKABLE void music(const QString &n) { s->playTune(n); } Q_INVOKABLE void shake(double n = .3) { s->shake(n); } Q_INVOKABLE void save(const QString &k, const QJSValue &v) { s->keep(k, v); } Q_INVOKABLE QJSValue load(const QString &k) { return s->kept(k); } Q_INVOKABLE void log(const QString &t) { emit s->logged(t.left(400)); }
private:
    Stage *s;
};
