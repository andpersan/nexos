import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import Nexos.Native
import "../common"
// The live pill at the top: music, timers, calls, downloads and everything else that's going on right now. Point at it and it opens.
Window {
    id: w
    required property var shell
    LS.Window.layer: LS.Window.LayerTop
    LS.Window.anchors: LS.Window.AnchorTop
    LS.Window.margins.left: Math.round(shift * 2)
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-pill"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: 420; height: 330; color: "transparent"; visible: grown > .01
    readonly property real shift: Config.barClock === "center" ? 130 : 0        // the clock has that place
    // ---- what's going on
    property var media: null; property var down: null; property real now: Date.now()
    readonly property var timer: { for (const i of shell.nesu.items) if (i.kind === "timer" && i.at > now) return i; return null }
    readonly property var call: shell.phone.call
    readonly property var acts: { const l = [], L = shell.lives
        if (shell.recording) l.push({ k: "rec", icon: "record", tone: "#FF5F57", title: "Recording the screen", sub: "Click the square to stop", right: clock((now - shell.recording.since) / 1000) })
        if (call.state === "active") l.push({ k: "call", icon: "call", tone: "#34C759", title: call.name || call.n || "On the phone", sub: "Call", right: call.since ? clock((now - call.since) / 1000) : "" })
        if (timer) l.push({ k: "timer", icon: "timer", tone: "#FF9F0A", title: timer.text || "Timer", sub: "Until " + Sys.fmt(new Date(timer.at), Config.clock24 ? "HH:mm" : "h:mm AP"), right: clock(Math.ceil((timer.at - now) / 1000)), p: timer.len > 0 ? 1 - (timer.at - now) / (timer.len * 1000) : -1 })
        for (const k in L) if (!L[k].flash) l.push({ k: k, icon: L[k].icon || "download", img: L[k].img || "", tone: L[k].tone || "#4C9BFF", title: L[k].title || "Working on it", sub: L[k].sub || "", p: L[k].p === undefined ? -1 : L[k].p, right: L[k].till ? Math.max(1, Math.ceil((L[k].till - now) / 60000)) + " min left" : L[k].right || (L[k].p >= 0 ? Math.round(L[k].p * 100) + "%" : ""), app: L[k].app || "" })
        if (down) l.push({ k: "down", icon: "download", tone: "#4C9BFF", title: down.n > 1 ? down.n + " downloads" : "Downloading", sub: down.name, right: down.size, p: -1, app: "folder" })
        if (media) l.push({ k: "music", icon: "music", img: media.art, tone: "#FF5D8F", title: media.title, sub: media.artist || media.player, right: "" })
        return l.slice(0, 4) }
    readonly property var flash: shell.lives.flash || null
    readonly property bool any: Config.pill !== false && shell.ready && (acts.length > 0 || !!flash)
    readonly property var one: acts[0] || null; readonly property var two: acts[1] || null
    property bool open: false; readonly property bool wide: open && acts.length > 0 && !flash
    onAnyChanged: { if (!any) open = false; region() }
    property real grown: any ? 1 : 0; Behavior on grown { NumberAnimation { duration: Theme.t(w.any ? 380 : 240); easing.type: w.any ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.4 } }
    function clock(s) { s = Math.max(0, Math.floor(s)); return (s >= 3600 ? Math.floor(s / 3600) + ":" + ("0" + Math.floor(s % 3600 / 60)).slice(-2) : Math.floor(s / 60)) + ":" + ("0" + s % 60).slice(-2) }
    Timer { interval: 500; repeat: true; triggeredOnStart: true; running: w.visible && (!!w.shell.recording || w.call.state === "active" || !!w.timer); onTriggered: w.now = Date.now() }
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: w.visible && Object.keys(w.shell.lives).some(k => w.shell.lives[k].till); onTriggered: w.now = Date.now() }
    Timer { interval: 700; running: true; onTriggered: w.now = Date.now() }
    Connections { target: w.shell.nesu; function onItemsChanged() { w.now = Date.now() } }
    // music
    property var follow: null; readonly property bool wantMusic: Config.pill !== false && Config.pillMusic !== false
    onWantMusicChanged: listen(); Component.onCompleted: { listen(); Sys.watch(downs); lookDown() }
    function listen() { if (follow) { Sys.stopStream(follow); follow = null; media = null } if (!wantMusic) return
        follow = Sys.stream(["playerctl", "--follow", "metadata", "--format", "{{status}}\t{{title}}\t{{artist}}\t{{mpris:artUrl}}\t{{playerName}}"], t => { const l = t.split("\n").filter(x => x.trim() !== "" || t.trim() === ""), p = (l[l.length - 1] || "").split("\t"); if (p.length < 5 || !p[1]) { if (!t.trim()) { still.stop(); media = null } return } media = { play: p[0] === "Playing", title: p[1], artist: p[2], art: /^(file|https?):/.test(p[3]) ? p[3] : "", player: p[4].trim() }; if (media.play) still.stop(); else still.restart() }, () => { w.follow = null; w.media = null }) }
    Timer { id: still; interval: 25000; onTriggered: if (w.open) restart(); else w.media = null }
    // the browser's downloads. It keeps them in a .part file until they're done
    readonly property string downs: Sys.home + "/Downloads"
    Connections { target: Sys; function onDirChanged(d) { if (d === w.downs) soon.restart() } function onPower() { w.charge() } } Timer { id: soon; interval: 400; onTriggered: w.lookDown() } Timer { interval: 2000; repeat: true; running: !!w.down; onTriggered: w.lookDown() }
    function lookDown() { if (Config.pill === false) { down = null; return } const f = Sys.files(downs, ["*.part", "*.crdownload"]); if (!f.length) { if (down) { if (!Sys.files(downs, ["*.part", "*.crdownload"]).length && down.moved) w.shell.live("flash", { icon: "check", title: "Download finished", sub: "", flash: true, keep: 3 }); down = null } return }
        Sys.run(["find", downs, "-maxdepth", "1", "-type", "f", "(", "-name", "*.part", "-o", "-name", "*.crdownload", "-o", "-size", "0", ")", "-printf", "%s %T@ %f\\n"], (c, o) => { const n = Date.now() / 1000, all = o.trim().split("\n").map(x => x.match(/^(\d+) ([\d.]+) (.+)$/)).filter(m => m), re = /\.(part|crdownload)$/, l = all.filter(m => re.test(m[3]) && n - m[2] < 90); if (!l.length) { down = null; return } let s = 0; for (const m of l) s += Number(m[1])
            const raw = l[0][3].replace(re, ""), end = raw.replace(/^[A-Za-z0-9_+-]{8}(?=\.)/, ""), own = all.filter(m => !re.test(m[3]) && m[1] === "0" && m[3].endsWith(end)).sort((a, b) => b[2] - a[2])[0]   // Firefox writes into “Ab12Cd34.zip.part” and keeps the name free with an empty file
            down = { n: l.length, moved: true, name: own ? own[3] : raw, size: s > 1073741824 ? (s / 1073741824).toFixed(1) + " GB" : Math.round(s / 1048576) + " MB" } }) }
    // plugged in
    property int plug: -1
    function charge() { const p = Sys.hasBattery ? (Sys.charging ? 1 : 0) : -1; if (plug === 0 && p === 1) shell.live("flash", { icon: "bolt", tone: "#34C759", title: "Charging", sub: Sys.battery + "%", flash: true, keep: 3 }); plug = p }
    Connections { target: w.shell; function onDndChanged() { if (!w.shell.gaming) w.shell.live("flash", { icon: "moon", tone: "#8E7BFF", title: "Focus", sub: w.shell.dnd ? "On" : "Off", flash: true, keep: 2 }) } }
    Timer { interval: 300; repeat: true; running: !!w.flash; onTriggered: if (w.flash && Date.now() - w.flash.seen > (w.flash.keep || 3) * 1000) w.shell.live("flash", null) }

    function region() { Sys.inputRegion(w, any ? [Qt.rect(pill.x, 0, pill.width + (dot.visible ? 34 : 0), pill.y + pill.height)] : []) }
    onVisibleChanged: if (visible) region()
    HoverHandler { id: hh; onHoveredChanged: { if (hovered) { shut.stop(); peek.restart() } else { peek.stop(); shut.restart() } } } Timer { id: peek; interval: 180; onTriggered: w.open = true } Timer { id: shut; interval: 420; onTriggered: w.open = false }
    // ---- one line of the open pill
    component Ring: Canvas { id: rg; property real p: -1; property color tone: "#4C9BFF"; width: 18; height: 18; onPChanged: requestPaint(); onToneChanged: requestPaint(); renderStrategy: Canvas.Cooperative; onPaint: { const c = getContext("2d"); c.reset(); c.lineWidth = 2.6; c.lineCap = "round"; c.strokeStyle = "#40FFFFFF"; c.beginPath(); c.arc(9, 9, 7, 0, 6.2832); c.stroke(); c.strokeStyle = tone; c.beginPath(); c.arc(9, 9, 7, -1.5708, -1.5708 + 6.2832 * Math.max(.02, Math.min(1, p))); c.stroke() } }
    component Bars: Row { id: br; property bool play: true; property color tone: "#FF5D8F"; spacing: 2; height: 14; Repeater { model: 4; Rectangle { required property int index; width: 2.6; radius: 1.3; color: br.tone; anchors.verticalCenter: parent.verticalCenter; height: 4; SequentialAnimation on height { running: br.play && br.visible && w.visible && !Theme.still; loops: Animation.Infinite; NumberAnimation { to: [13, 9, 14, 10][index]; duration: [300, 420, 360, 280][index]; easing.type: Easing.InOutSine } NumberAnimation { to: [5, 4, 6, 3][index]; duration: [340, 300, 410, 330][index]; easing.type: Easing.InOutSine } } } } }
    component Pt: Rectangle { id: pt; property string sym; property color ink: "#FFFFFF"; signal hit(); width: 32; height: 32; radius: 16; color: pm.pressed ? "#55FFFFFF" : pm.containsMouse ? "#33FFFFFF" : "#1FFFFFFF"; Sym { anchors.centerIn: parent; name: pt.sym; s: 16; color: pt.ink } MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: pt.hit() } }
    component Mark: Item { id: mk; property var a: ({}); property int s: 18; width: s; height: s; Rectangle { visible: mk.s > 20 && !im.ready_; anchors.fill: parent; radius: mk.s * .27; color: Theme.a(mk.a.tone || "#4C9BFF", .26) } Sym { visible: !im.ready_; anchors.centerIn: parent; name: mk.a.icon || "sparkle"; s: mk.s > 20 ? mk.s * .5 : mk.s; color: mk.a.tone || "#FFFFFF" } Pic { visible: im.ready_ && im.local; anchors.fill: parent; radius: mk.s * .22; source: visible ? mk.a.img : "" } Image { id: im; readonly property bool local: /^file:/.test(mk.a.img || ""); readonly property bool ready_: status === Image.Ready; visible: ready_ && !local; anchors.fill: parent; source: mk.a.img ? (/^(file|https?|image):/.test(mk.a.img) ? mk.a.img : "image://icon/" + encodeURIComponent(mk.a.img)) : ""; sourceSize: Qt.size(96, 96); fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true } }
    Rectangle { // the second thing: its own little circle
        id: dot; visible: !w.wide && !w.flash && !!w.two && w.grown > .5; x: pill.x + pill.width + 6; y: 3; width: 24; height: 24; radius: 12; color: "#000000"; Mark { anchors.centerIn: parent; a: w.two || ({}); s: 13; visible: !(w.two && w.two.p >= 0) } Ring { anchors.centerIn: parent; visible: !!w.two && w.two.p >= 0; p: w.two ? w.two.p : 0; tone: w.two ? w.two.tone || "#4C9BFF" : "#4C9BFF" } }
    Rectangle {
        id: pill; color: "#000000"; clip: true; anchors.horizontalCenter: parent.horizontalCenter; y: w.wide ? 5 : 3; opacity: Math.min(1, w.grown * 2)
        width: (w.wide ? 364 : small.width + 22) * Math.max(.25, w.grown); height: w.wide ? Math.min(w.acts.length, 4) * 66 + 12 : 24; radius: w.wide ? 26 : 12; onWidthChanged: w.region(); onHeightChanged: w.region(); onXChanged: w.region()
        Behavior on width { NumberAnimation { duration: Theme.t(340); easing.type: Easing.OutBack; easing.overshoot: .9 } } Behavior on height { NumberAnimation { duration: Theme.t(340); easing.type: Easing.OutBack; easing.overshoot: .9 } } Behavior on radius { NumberAnimation { duration: Theme.t(300) } } Behavior on y { NumberAnimation { duration: Theme.t(200) } }
        MouseArea { anchors.fill: parent; onClicked: w.open = true }
        Row { id: small; anchors.horizontalCenter: parent.horizontalCenter; height: 24; spacing: 8; opacity: w.wide ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Theme.t(130) } } readonly property var a: w.flash || w.one || ({})
            Rectangle { visible: small.a.k === "rec"; width: 9; height: 9; radius: 4.5; color: "#FF5F57"; anchors.verticalCenter: parent.verticalCenter; SequentialAnimation on opacity { running: small.a.k === "rec" && w.visible; loops: Animation.Infinite; NumberAnimation { to: .25; duration: 700 } NumberAnimation { to: 1; duration: 700 } } }
            Mark { visible: small.a.k !== "rec"; a: small.a; s: 16; anchors.verticalCenter: parent.verticalCenter }
            Txt { visible: !!w.flash; height: 24; color: "#FFFFFF"; font.pixelSize: 12; font.weight: Font.DemiBold; text: small.a.title || "" } Txt { visible: !!w.flash && text !== ""; height: 24; color: small.a.tone || "#9AA3B8"; font.pixelSize: 12; font.weight: Font.DemiBold; text: small.a.sub || "" }
            Txt { visible: !w.flash && small.a.k === "music"; height: 24; width: Math.min(implicitWidth, 130); color: "#FFFFFF"; font.pixelSize: 12; font.weight: Font.Medium; text: small.a.title || "" }
            Bars { visible: !w.flash && small.a.k === "music"; play: !!w.media && w.media.play; anchors.verticalCenter: parent.verticalCenter }
            Txt { visible: !w.flash && small.a.k !== "music" && text !== ""; height: 24; color: small.a.k === "rec" ? "#FFFFFF" : small.a.tone || "#FFFFFF"; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }); text: small.a.right || "" }
            Ring { visible: !w.flash && small.a.p >= 0 && small.a.k !== "music"; p: small.a.p === undefined ? 0 : small.a.p; tone: small.a.tone || "#4C9BFF"; anchors.verticalCenter: parent.verticalCenter; scale: .85 } }
        Column { x: 6; y: 6; width: 352; opacity: w.wide ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Theme.t(220) } }
            Repeater { model: w.wide ? w.acts.map(a => a.k) : []
                Item { id: ln; required property string modelData; required property int index; readonly property var a: w.acts.find(x => x.k === modelData) || ({}); width: 352; height: 66
                    Rectangle { visible: ln.index > 0; x: 14; width: parent.width - 28; height: 1; color: "#1FFFFFFF" }
                    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 20; color: lm.containsMouse && ln.a.app ? "#14FFFFFF" : "transparent" } MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (ln.a.app === "folder") { Sys.spawn(["xdg-open", w.downs]); w.open = false } else if (ln.a.app && Apps.get(ln.a.app).id) { w.shell.start(ln.a.app); w.open = false } } }
                    Item { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 42; height: 42; Mark { anchors.fill: parent; a: ln.a; s: 42 } }
                    Column { x: 66; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 66 - rt.width - 22; spacing: 2; Txt { width: parent.width; text: ln.a.title || ""; color: "#FFFFFF"; font.pixelSize: 13; font.weight: Font.DemiBold } Txt { width: parent.width; visible: text !== "" && !(ln.a.p >= 0 && ln.a.k !== "timer"); text: ln.a.sub || ""; color: "#98A1B5"; font.pixelSize: 12 }
                        Item { visible: ln.a.p >= 0 && ln.a.k !== "timer"; width: parent.width; height: 12; Rectangle { y: 4; width: parent.width; height: 5; radius: 2.5; color: "#2EFFFFFF"; Rectangle { height: 5; radius: 2.5; width: parent.width * Math.max(0.02, Math.min(1, ln.a.p || 0)); color: ln.a.tone || "#4C9BFF"; Behavior on width { NumberAnimation { duration: 300 } } } } } }
                    Row { id: rt; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 7
                        Txt { visible: text !== ""; height: 32; text: ln.a.right || ""; color: ln.a.tone || "#FFFFFF"; font.pixelSize: ln.a.k === "timer" || ln.a.k === "rec" || ln.a.k === "call" ? 20 : 13; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
                        Pt { visible: ln.a.k === "rec"; sym: "stop"; ink: "#FF5F57"; onHit: w.shell.stopRecord() } Pt { visible: ln.a.k === "timer"; sym: "close"; onHit: if (w.timer) w.shell.nesu.lose(w.timer.id) } Pt { visible: ln.a.k === "call"; sym: "hangup"; ink: "#FF5F57"; onHit: w.shell.phone.hangup() }
                        Repeater { model: ln.a.k === "music" ? 3 : 0; Pt { required property int index; sym: index === 0 ? "prev" : index === 2 ? "next" : w.media && w.media.play ? "pause" : "play"; onHit: Sys.run(["playerctl", index === 0 ? "previous" : index === 2 ? "next" : "play-pause"]) } } } } } } }
}
