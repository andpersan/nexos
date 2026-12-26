import QtQuick
import "../common"
// Small moving things over the wallpaper: snow, rain, fireflies, bubbles or shooting stars. They rest while something covers the desktop.
Item {
    id: fx
    required property bool calm
    readonly property string kind: Config.wallpaperFx || ""
    readonly property real slow: Sys.env("NEXOS_SOFT") === "1" || Sys.env("NEXOS_FALLBACK") !== "" ? 1.5 : 1   // without a graphics driver: fewer of them, and fewer pictures a second
    readonly property int n: Math.round((({ snow: 64, rain: 60, fireflies: 22, bubbles: 18, stars: 26 })[kind] || 0) / slow)
    readonly property bool go: n > 0 && !calm && !Theme.still
    visible: n > 0
    property var p: []
    property int t: 0
    onKindChanged: p = []
    function fresh(i, first) {
        const r = Math.random, W = width, H = height
        if (kind === "snow") return { x: r() * W, y: first ? r() * H : -8, s: 3 + r() * 5, v: 1 + r() * 1.7, w: r() * 6.3, o: .5 + r() * .45 }
        if (kind === "rain") return { x: r() * (W + 120), y: first ? r() * H : -20 - r() * 60, s: 10 + r() * 12, v: 20 + r() * 14, w: 0, o: .22 + r() * .3 }
        if (kind === "bubbles") return { x: r() * W, y: first ? r() * H : H + 30, s: 8 + r() * 26, v: -(.6 + r() * 1.4), w: r() * 6.3, o: .3 + r() * .35 }
        if (kind === "fireflies") return { x: r() * W, y: H * (.35 + r() * .6), s: 4 + r() * 2.5, v: r() * 6.3, w: r() * 6.3, o: 1 }
        return { x: r() * W, y: Math.pow(r(), 1.5) * H * .6, s: 1.6 + r() * 1.8, v: 0, w: r() * 6.3, o: 1 } }
    Timer { interval: fx.slow * (fx.kind === "rain" ? 33 : fx.kind === "stars" ? 90 : 50); repeat: true; running: fx.go
        onTriggered: {
            if (fx.p.length !== fx.n) { const l = []; for (let i = 0; i < fx.n; i++) l.push(fx.fresh(i, true)); fx.p = l }
            fx.t++; const k = fx.kind, l = fx.p, W = fx.width, H = fx.height, q = fx.slow
            for (let i = 0; i < l.length; i++) { const it = rep.itemAt(i); if (!it) continue; let a = l[i]
                if (k === "snow") { a.y += a.v * q; a.w += .035 * q; a.x += Math.sin(a.w) * .7 * q; if (a.y > H) l[i] = a = fx.fresh(i, false) }
                else if (k === "rain") { a.y += a.v * q; a.x -= a.v * .16 * q; if (a.y > H) l[i] = a = fx.fresh(i, false) }
                else if (k === "bubbles") { a.y += a.v * q; a.w += .03 * q; a.x += Math.sin(a.w) * .5 * q; if (a.y < -40) l[i] = a = fx.fresh(i, false) }
                else if (k === "fireflies") { a.v += (Math.random() - .5) * .5; a.x += Math.cos(a.v) * 1.1 * q; a.y += Math.sin(a.v) * .8 * q; a.w += .06 * q; if (a.x < 0 || a.x > W || a.y < H * .25 || a.y > H) l[i] = a = fx.fresh(i, false) }
                else a.w += .16 * q
                it.x = a.x; it.y = a.y; const o = k === "fireflies" ? Math.max(0, Math.sin(a.w)) : k === "stars" ? .35 + .5 * Math.max(0, Math.sin(a.w)) : a.o; if (Math.abs(it.opacity - o) > .04) it.opacity = o
                if (it.s !== a.s) it.s = a.s }
            if (k === "stars" && fx.t % 95 === 40) shoot.fire() } }
    Repeater { id: rep; model: fx.n
        Item { id: d; property real s: 3; opacity: 0
            Rectangle { visible: fx.kind === "fireflies"; x: -d.s; y: -d.s; width: d.s * 3; height: width; radius: width / 2; color: "#38FFE27A" }
            Rectangle { width: fx.kind === "rain" ? 1.4 : d.s; height: d.s; radius: fx.kind === "rain" ? .7 : d.s / 2; color: fx.kind === "bubbles" ? "#22FFFFFF" : fx.kind === "fireflies" ? "#FFF1A8" : "#FFFFFF"; border.width: fx.kind === "bubbles" ? 1 : 0; border.color: "#B3FFFFFF"; rotation: fx.kind === "rain" ? 9 : 0
                Rectangle { visible: fx.kind === "bubbles"; x: d.s * .22; y: d.s * .2; width: d.s * .2; height: width; radius: width / 2; color: "#D9FFFFFF" } } } }
    Rectangle { id: shoot; visible: false; height: 2; width: 110; radius: 1; rotation: 24; transformOrigin: Item.Right; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#E6FFFFFF" } }
        function fire() { sx.from = Math.random() * fx.width * .6 - 100; sx.to = sx.from + fx.width * .32; sy.from = 40 + Math.random() * fx.height * .22; sy.to = sy.from + fx.width * .32 * .445; an.restart() }
        ParallelAnimation { id: an; onStarted: shoot.visible = true; onStopped: shoot.visible = false; NumberAnimation { id: sx; target: shoot; property: "x"; duration: 850 } NumberAnimation { id: sy; target: shoot; property: "y"; duration: 850 } SequentialAnimation { NumberAnimation { target: shoot; property: "opacity"; from: 0; to: 1; duration: 160 } PauseAnimation { duration: 380 } NumberAnimation { target: shoot; property: "opacity"; to: 0; duration: 300 } } } }
}
