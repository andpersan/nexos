#include "beep.h"
#include <QElapsedTimer>
#include <QRandomGenerator>
#include <cmath>
static constexpr int R = 32000;
QStringList Beep::names() { return {"coin", "jump", "hit", "pop", "click", "win", "lose", "boom", "laser", "power"}; }
QStringList Beep::tunes() { return {"happy", "calm", "tense"}; }
Beep::Beep(QObject *p) : QObject(p), m_clock(new QElapsedTimer) { m_t.setInterval(20); connect(&m_t, &QTimer::timeout, this, &Beep::feed); }
Beep::~Beep() { hush(); if (m_out) { m_out->closeWriteChannel(); m_out->kill(); m_out->waitForFinished(300); } delete m_clock; }
static double wave(int k, double p) { p -= std::floor(p); return k == 0 ? std::sin(p * 6.28318) : k == 1 ? (p < .5 ? .6 : -.6) : k == 2 ? 4 * std::abs(p - .5) - 1 : (p < .25 ? .55 : -.55); }
static void tone(QVector<float> &o, double at, double len, double f1, double f2, int k, double vol, double fall = 3)
{
    const int a = at * R, n = len * R; if (o.size() < a + n) o.resize(a + n); double p = 0; for (int i = 0; i < n; i++) { const double t = double(i) / n; p += (f1 + (f2 - f1) * t) / R; o[a + i] += wave(k, p) * vol * std::exp(-fall * t) * std::min(1., i / 60.) * std::min(1., (n - i) / 120.); }
}
static void noise(QVector<float> &o, double at, double len, double vol, double soft) { const int a = at * R, n = len * R; if (o.size() < a + n) o.resize(a + n); double y = 0; for (int i = 0; i < n; i++) { const double t = double(i) / n, x = QRandomGenerator::global()->generateDouble() * 2 - 1; y += (x - y) * soft; o[a + i] += y * vol * std::exp(-5 * t); } }
QVector<float> Beep::make(const QString &n)
{
    QVector<float> o;
    if (n == "coin") { tone(o, 0, .07, 988, 988, 1, .22, 1); tone(o, .07, .28, 1319, 1319, 1, .22, 4); } else if (n == "jump") tone(o, 0, .2, 260, 720, 1, .2, 2); else if (n == "hit") { tone(o, 0, .22, 320, 70, 1, .3, 3); noise(o, 0, .12, .25, .5); }
    else if (n == "pop") tone(o, 0, .09, 420, 980, 0, .5, 4); else if (n == "click") tone(o, 0, .035, 900, 700, 0, .35, 4); else if (n == "win") { const double f[] = {523, 659, 784, 1047}; for (int i = 0; i < 4; i++) tone(o, i * .11, i == 3 ? .5 : .16, f[i], f[i], 3, .22, 3); }
    else if (n == "lose") { const double f[] = {440, 415, 392, 330}; for (int i = 0; i < 4; i++) tone(o, i * .17, i == 3 ? .55 : .2, f[i], f[i] * .97, 1, .2, 3); } else if (n == "boom") { noise(o, 0, .6, 1.1, .12); tone(o, 0, .4, 110, 34, 0, .6, 4); } else if (n == "laser") tone(o, 0, .18, 1500, 180, 1, .18, 2); else if (n == "power") for (int i = 0; i < 6; i++) tone(o, i * .05, .09, 330 * std::pow(1.122, i * 2), 330 * std::pow(1.122, i * 2), 3, .2, 1);
    return o;
}
QVector<float> Beep::song(const QString &n)
{
    QVector<float> o; const bool calm = n == "calm", tense = n == "tense"; const double st = calm ? .3 : tense ? .17 : .16; const int root = calm ? 57 : tense ? 52 : 60; const QList<QList<int>> ch = tense ? QList<QList<int>>{{0, 3, 7}, {0, 3, 7}, {-2, 2, 5}, {-4, 0, 3}} : calm ? QList<QList<int>>{{0, 3, 7}, {-4, 0, 3}, {3, 7, 10}, {-2, 2, 5}} : QList<QList<int>>{{0, 4, 7}, {-3, 0, 4}, {5, 9, 12}, {7, 11, 14}};
    const auto hz = [&](int s) { return 440 * std::pow(2., (root + s - 69) / 12.); }; QRandomGenerator g(tense ? 7 : calm ? 21 : 4);
    for (int b = 0; b < 8; b++) for (int i = 0; i < 8; i++) { const auto &c = ch[b % 4]; const double t = (b * 8 + i) * st; tone(o, t, st * (calm ? 2.2 : .9), hz(c[(i * (tense ? 2 : 1) + i / 3) % 3] + 12), hz(c[(i * (tense ? 2 : 1) + i / 3) % 3] + 12), calm ? 0 : 3, calm ? .1 : .06, 2.5); if (i % (calm ? 8 : 4) == 0) tone(o, t, st * (calm ? 7 : 3.5), hz(c[0] - 12), hz(c[0] - 12), 2, .16, 1.5);
        if (!calm && i % 2 == 0) noise(o, t, .03, i % 4 == 2 ? .12 : .05, .8); if (b >= 4 && g.bounded(3) != 0 && i % 2 == 0) { const int m = c[g.bounded(3)] + 24; tone(o, t, st * 1.8, hz(m), hz(m), calm ? 0 : 1, calm ? .09 : .05, 2); } }
    o.resize(int(64 * st * R)); return o;
}
void Beep::start()
{
    if (m_out) return; m_out = new QProcess(this); connect(m_out, &QProcess::finished, this, [this, o = m_out] { o->deleteLater(); if (m_out == o) { m_out = nullptr; m_t.stop(); } }); connect(m_out, &QProcess::errorOccurred, this, [this, o = m_out](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) { o->deleteLater(); if (m_out == o) m_out = nullptr; m_t.stop(); on = false; } });
    m_out->start("pacat", {"--playback", "--format=float32le", QString("--rate=%1").arg(R), "--channels=1", "--latency-msec=60", "--client-name=Nexos", "--stream-name=Game"}); m_sent = 0; m_clock->start(); m_t.start();
}
void Beep::feed()
{
    if (!m_out) return; if (m_now.isEmpty() && !m_song) { if (++m_idle > 250) { m_out->closeWriteChannel(); m_out = nullptr; m_t.stop(); return; } } else m_idle = 0;   // nothing to hear for a while: the stream ends
    const qint64 want = m_clock->elapsed() * R / 1000 + R / 12; const int n = int(std::min<qint64>(want - m_sent, R / 4)); if (n <= 0) return; QVector<float> b(n, 0.f);
    if (m_song && !m_song->isEmpty()) for (int i = 0; i < n; i++) { b[i] += (*m_song)[m_at]; m_at = (m_at + 1) % m_song->size(); }
    for (auto &h : m_now) for (int i = 0; i < n && h.at < h.s->size(); i++) b[i] += (*h.s)[h.at++]; m_now.removeIf([](const Hit &h) { return h.at >= h.s->size(); });
    for (float &x : b) x = std::tanh(x * 1.1f) * .8f; m_out->write(reinterpret_cast<const char *>(b.constData()), n * 4); m_sent += n;
}
void Beep::play(const QString &n) { if (!on || !names().contains(n)) return; if (!m_s.count(n)) m_s[n] = make(n); start(); m_idle = 0; if (m_now.size() > 11) m_now.removeFirst(); m_now << Hit{&m_s[n], 0}; }
void Beep::tune(const QString &n) { if (!tunes().contains(n) || !on) { m_song = nullptr; return; } const QString k = "~" + n; if (!m_s.count(k)) m_s[k] = song(n); if (m_song != &m_s[k]) { m_song = &m_s[k]; m_at = 0; } start(); }
void Beep::hush() { m_song = nullptr; m_now.clear(); }
