import QtQuick
import "../common"
// Lets devices on the same network send files here, when that's switched on in the Nearby app. Nothing comes in without a yes.
QtObject {
    id: g
    required property var shell
    readonly property bool on: Config.nearby === true
    readonly property string name: Config.nearbyName || Sys.user[0].toUpperCase() + Sys.user.slice(1) + "'s Nexos"
    property var proc: null; property var notes: ({}); property var got: ({}); property string rest: ""
    property var coming: null                 // { who, p, of }
    onOnChanged: soon.restart(); onNameChanged: soon.restart()
    property Timer soon: Timer { interval: 1500; running: true; onTriggered: g.start() }
    function start() { if (proc) { const p = proc; proc = null; Sys.stopStream(p) } if (!on) return; rest = ""; const dl = Sys.home + "/Downloads"; let p = null
        p = proc = Sys.stream(["nexos-nearby", "serve", name, dl], t => { const l = (g.rest + t).split("\n"); g.rest = l.pop(); for (const x of l) try { g.event(JSON.parse(x)) } catch (e) {} }, () => { if (g.proc === p) { g.proc = null; g.coming = null; again.restart() } }) }
    property Timer again: Timer { interval: 20000; onTriggered: if (g.on && !g.proc) g.start() }
    function size(b) { const u = ["bytes", "KB", "MB", "GB"]; let i = 0; while (b >= 1000 && i < 3) { b /= 1000; i++ } return (i && b < 10 ? b.toFixed(1) : Math.round(b)) + " " + u[i] }
    function safe(t) { return String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;") }
    function put(id, title, body, acts, about, ms) { const n = Notifs.Notify("Nearby", 0, "nexos-share", title, safe(body), acts, { "desktop-entry": "nexos-share" }, ms); const o = Object.assign({}, notes); o[n] = about; notes = o; const h = Object.assign({}, got); h[id] = n; got = h; shell.saver(false); return n }
    function event(e) {
        if (e.e === "ask") { const what = e.n === 1 ? e.names[0].split("/").pop() : e.n + " files"; put(e.id, e.who + " wants to send you something", what + ", " + size(e.bytes), ["yes", "Accept", "no", "Decline"], { ask: e.id }, 58000); if (Config.uiSounds !== false) Sys.sound("text") }
        else if (e.e === "p") coming = { who: e.who, p: e.p, of: e.of }
        else if (e.e === "off" || e.e === "fail") { coming = null; if (got[e.id] !== undefined) Notifs.dismiss(got[e.id]); if (e.e === "fail") put(e.id, "That didn't arrive", "The transfer from " + e.who + " was cut off.", [], {}, 8000) }
        else if (e.e === "done") { coming = null; put(e.id, "From " + e.who, (e.n === 1 ? e.names[0] : e.n + " files") + (e.n === 1 ? " is" : " are") + " in Downloads.", ["default", "Open", "open", "Open", "show", "Show in Files"], { path: e.path, folder: e.folder, n: e.n }, 12000); if (Config.uiSounds !== false) Sys.sound("notify") }
        else if (e.e === "text") put("t" + Date.now(), "From " + e.who, e.t.slice(0, 300), /^https?:\/\/\S+$/.test(e.t.trim()) ? ["default", "Open", "link", "Open link", "copy", "Copy"] : ["default", "Copy", "copy", "Copy"], { text: e.t }, 20000)
        else if (e.e === "full") put("f" + Date.now(), "Not enough room", e.who + " tried to send something that doesn't fit on this computer.", [], {}, 9000) }
    property Connections c: Connections { target: Notifs; function onChosen(id, key) { const n = g.notes[id]; if (!n) return
        if (n.ask) { if (key === "yes" || key === "no") Sys.run(["nexos-nearby", "answer", n.ask, key]) }
        else if (n.text !== undefined) { if (key === "link" || (key === "default" && /^https?:\/\/\S+$/.test(n.text.trim()))) Sys.spawn(["xdg-open", n.text.trim()]); else Sys.copy(n.text) }
        else if (n.path) Sys.spawn(key === "show" || n.n > 1 ? ["xdg-open", n.folder] : ["xdg-open", n.path]) } }
}
