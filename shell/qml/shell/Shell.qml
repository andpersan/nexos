import QtQuick
import QtQuick.Window
import Nexos.Native
import "../common"
QtObject {
    id: shell
    default property list<QtObject> parts
    property string popup: ""          // which menu or panel is open
    property var popupArg: ({})
    property real popupX: 0
    property bool launcher: false
    property bool search: false
    property string power: ""          // "", "shutdown", "restart", "logout"
    property bool ready: false         // desktop has been revealed
    property bool dnd: Config.dnd === true || (gaming && Config.gameQuiet !== false)
    readonly property bool gaming: game.on
    property bool hush: false          // the next notification only goes into the list
    property var bouncing: ({})        // app id -> time it was launched
    property var notes: []             // notification history
    readonly property var win: Windows ? Windows.active : null
    readonly property string activeId: win ? Apps.idForWindow(win.appId) : ""
    readonly property string activeName: { if (!win) return "Nexos"; const a = Apps.get(activeId); return a.name || win.title || win.appId }

    function toggle(name, x, arg) { if (popup === name && JSON.stringify(arg || {}) === JSON.stringify(popupArg)) { popup = ""; return } popupX = x || 0; popupArg = arg || {}; popup = name; launcher = false; search = false }
    function closeAll() { popup = ""; launcher = false; search = false }
    function start(id, files) {
        const b = Object.assign({}, bouncing); b[id] = Date.now(); bouncing = b
        Apps.launch(id, files || [])
    }
    function settled(id) { if (bouncing[id]) { const b = Object.assign({}, bouncing); delete b[id]; bouncing = b } }
    function windowsOf(id) { const r = []; for (const w of (Windows ? Windows.list : [])) if (Apps.idForWindow(w.appId) === id || (!Apps.idForWindow(w.appId) && "win:" + w.appId === id)) r.push(w); return r }
    function settings(page) { Sys.spawn(["nexos", "settings", page || ""]) ; closeAll() }
    function lock() { closeAll(); Sys.spawn(["nexos-lock"]) }
    function doPower(what) {
        power = ""
        if (what === "shutdown") Sys.run(["systemctl", "--no-wall", "poweroff"])
        else if (what === "restart") Sys.run(["systemctl", "--no-wall", "reboot"])
        else if (what === "sleep") { Sys.spawn(["sh", "-c", "nexos-lock & sleep 1; systemctl suspend"]) }
        else if (what === "logout") Sys.spawn(["nexos-logout"])
    }
    function keys(mods, key) { // type a shortcut into the focused app
        let a = ["wtype"]; for (const m of mods) a.push("-M", m); if (key.length === 1) a.push(key); else a.push("-k", key); for (const m of mods) a.push("-m", m)
        popup = ""; Qt.callLater(() => Sys.run(a))
    }
    function command(t) {
        const p = t.split("\n")
        switch (p[0]) {
        case "search": launcher = false; popup = ""; search = !search; break
        case "launcher": search = false; popup = ""; launcher = !launcher; break
        case "control": toggle("control"); break
        case "notes": toggle("notes"); break
        case "lock": lock(); break
        case "power": closeAll(); power = power ? "" : "shutdown"; break
        case "launch": start(p[1], p.slice(2)); break
        case "volume-up": Sys.setVolume(Sys.volume + 5); osd.show("volume"); if (Config.uiSounds) Sys.sound("volume"); break
        case "volume-down": Sys.setVolume(Sys.volume - 5); osd.show("volume"); if (Config.uiSounds) Sys.sound("volume"); break
        case "volume-mute": Sys.toggleMute(); osd.show("volume"); break
        case "brightness-up": Sys.setBrightness(Sys.brightness + 6); osd.show("sun"); break
        case "brightness-down": Sys.setBrightness(Sys.brightness - 6); osd.show("sun"); break
        case "popup": toggle(p[1], Number(p[2] || 0)); break
        case "close": closeAll(); break
        case "overview": closeAll(); Sys.wm("scale/toggle"); break
        case "desktop": { closeAll(); const any = Windows.list.some(x => !x.minimized); for (const x of Windows.list) x.setMinimized(any); break }
        case "apps": Apps.refresh(); break
        case "next-wallpaper": nextPaper(); break
        case "clips": case "emoji": case "shotbar": sheet(p[0]); break
        case "saver": saver(true); break
        case "saver-off": saver(false); break
        case "record": if (recording) stopRecord(); else record(p[1] || "full"); break
        case "nesu": nesu.command(p.slice(1).join("\n")); break
        case "game": game.hand(p[1]); break
        case "live": live(p[1], p.slice(2).join("\n")); break
        case "timeleft": { const m = Number(p[1]); live("limit", { icon: "hourglass", tone: "#FF9F0A", title: p[2] === "bed" ? "Bedtime soon" : "Screen time", sub: "", till: Date.now() + m * 60000, keep: 60 * m + 20 }); Sys.run(["notify-send", "-a", "Screen Time", "-i", "nexos-screentime", m + (m === 1 ? " minute left" : " minutes left"), p[2] === "bed" ? "After that it's bedtime. Save what you're working on." : "Then today's screen time is used up. Save what you're working on."]); break }
        case "timeup": timeUp = { why: p[1] || "time", till: Date.now() + Number(p[2] || 0) * 1000 }; if (!sheets.time) { closeAll(); sheet("time") } break
        case "timeok": timeUp = null; live("limit", null); if (sheets.time) sheets.time.close(); break
        case "locked": nesu.locked = true; saver(false); break
        case "unlocked": nesu.locked = false; break
        case "usage": case "people": settings(p[0]); break
        case "monitor": Sys.spawn(["nexos", "monitor"]); break
        case "intro": intro.play(); break
        case "quit": Qt.quit(); break
        }
    }
    function corner(a) { // what a screen corner can do, besides the commands above
        if (a.startsWith("app:")) { const id = a.slice(4), l = windowsOf(id); if (l.length) l[0].activate(); else start(id) }
        else if (a === "dark") Config.set("dark", !Theme.dark); else if (a === "mute") command("volume-mute"); else if (a === "focus") Config.set("dnd", !(Config.dnd === true)); else if (a === "note") Sys.spawn(["nexos", "notes", "new"]); else if (a === "music") Sys.run(["playerctl", "play-pause"]); else if (a === "screenoff") Sys.wm("nexos/screens-off"); else command(a) }
    property var glows: null
    function glow(at) { if (Theme.still) return; if (!glows) { const c = Qt.createComponent("qrc:/qml/shell/Glow.qml"); if (c.status !== Component.Ready) { console.warn(c.errorString()); return } glows = c.createObject(null) } glows.go(at) }
    readonly property var extras: [["Emoji", "smileys symbols characters", "emoji", "nexos-emoji"], ["Screen saver", "idle stars flow", "saver", "nexos-saver"], ["Clipboard history", "copy paste copied", "clips", "nexos-clips"], ["Screen Time", "usage limits children parental hours", "usage", "nexos-screentime"], ["Users", "accounts people guest child family", "people", "nexos-settings"], ["Screenshot and recording", "screen capture picture video film", "shotbar", "nexos-screenshot"]]
    // Panels that exist only while they're open
    property var sheets: ({})
    property var timeUp: null          // a child's screen time is over
    function sheet(n) {
        if (sheets[n]) { sheets[n].close(); return } closeAll(); if (nesu.open) nesu.hide()
        const c = Qt.createComponent("qrc:/qml/shell/" + ({ clips: "Clips", emoji: "Emoji", shotbar: "ShotBar", stack: "Stack", time: "TimeUp" })[n] + ".qml"); if (c.status !== Component.Ready) { console.warn(c.errorString()); return }
        const o = c.createObject(null, { shell: shell }); if (o) { const s = Object.assign({}, sheets); s[n] = o; sheets = s } }
    function sheetGone(o) { const s = Object.assign({}, sheets); for (const k in s) if (s[k] === o) delete s[k]; sheets = s; o.destroy(400) }
    property var queue: []
    function soon(f, ms) { queue = queue.concat([f]); later.interval = ms || 120; later.restart() }
    readonly property Timer later: Timer { onTriggered: { const q = shell.queue; shell.queue = []; for (const f of q) f() } }
    function paste() { const term = win && /^(?:foot|footclient|.*[Kk]onsole|.*terminal.*|kitty|Alacritty|org\.wezfurlong.*)$/i.test(win.appId); keys(term ? ["ctrl", "shift"] : ["ctrl"], "v") }
    function pasteFile(path, img) { Sys.run(["sh", "-c", (img ? "wl-copy --type image/png" : "wl-copy --type text/plain") + " < \"$1\"", "sh", path], () => soon(paste, 60)) }
    function typeText(t) { Sys.run(["wtype", t]) }
    // Folders in the dock
    property var stackDir: ({ p: "Downloads", v: "auto" })
    property real stackAt: 0
    function stack(p, at) { const again = sheets.stack && stackDir.p === p; if (sheets.stack) sheets.stack.close(); if (again) return; stackDir = (Config.dockFolders || []).find(f => f.p === p) || { p: p, v: "auto" }; stackAt = at; soon(() => { if (!sheets.stack) sheet("stack") }, 1) }
    function dirPath(p) { return p[0] === "/" ? p : Sys.home + (p === "." ? "" : "/" + p) }
    function dirName(p) { return p === "." ? "Home" : p.split("/").filter(x => x).pop() || "Computer" }
    function dirIcon(p) { return ({ ".": "user-home", Downloads: "folder-download", Documents: "folder-documents", Pictures: "folder-pictures", Music: "folder-music", Videos: "folder-videos", Desktop: "user-desktop" })[p] || "folder" }
    // The screen saver
    property bool saving: false
    property string saverKind: "flow"
    function saver(on, kind) { if (on && (nesu.locked || saving || nesu.ringing || busyCalling || recording || gaming)) return; saverKind = kind || (Config.saver && Config.saver !== "none" ? Config.saver : "flow"); if (on) { closeAll(); if (nesu.open) nesu.hide() } saving = on }
    readonly property Instantiator savers: Instantiator { model: shell.saving ? Qt.application.screens : []; delegate: Saver { required property var modelData; screen: modelData; shell: shell_ } }
    onBusyCallingChanged: if (busyCalling) saver(false)
    // Filming the screen
    property var recording: null            // { since, file }
    property var film: null
    function record(what) {
        if (recording || film) return; let cancelled = false
        film = Sys.stream(["nexos-record", what, Config.shotSound || ""], t => { if (/CANCELLED/.test(t)) cancelled = true; const n = t.match(/PID (\d+)/), m = t.match(/FILE (.+)/); if (n) filmPid = n[1]; if (m) recording = { since: Date.now(), file: m[1] } }, c => {
            const f = recording ? recording.file : ""; film = null; recording = null; if (cancelled || !f) return
            if (!Sys.exists(f)) { phoneNote("Recording didn't work", "The screen couldn't be filmed.", "nexos-screenshot", ""); return }
            filmNote = Notifs.Notify("Recording", 0, "nexos-screenshot", "Recording saved", "It's in Videos › Screen Recordings.", ["default", "Play", "show", "Show in Files"], {}, 9000); filmFile = f }) }
    property string filmPid: ""
    function stopRecord() { if (filmPid) Sys.run(["kill", "-INT", filmPid]) }
    property int filmNote: -1
    property string filmFile: ""
    // Remembers what you copy
    readonly property bool keepClips: Config.clipHistory !== false
    property var clipWatch: []
    onKeepClipsChanged: watchClips()
    function watchClips() { for (const p of clipWatch) Sys.stopStream(p); clipWatch = keepClips ? ["text", "image"].map(t => Sys.stream(["wl-paste", "--type", t, "--watch", "nexos", "clip"], () => {}, () => {})) : [] }
    readonly property Connections c1: Connections { target: Sys; function onMessage(t) { shell.command(t) } }
    readonly property Connections c2: Connections {
        target: Notifs
        function onPosted(n) {
            const k = shell.notes.filter(x => x.id !== n.id); k.unshift(n); shell.notes = k.slice(0, 60)
            if (shell.hush) return
            if (!shell.dnd || n.urgency === 2) { toasts.add(n); if (Config.uiSounds && n.urgency > 0) Sys.sound("notify") }
        }
        function onWithdrawn(id) { shell.notes = shell.notes.filter(x => x.id !== id); toasts.drop(id) }
    }
    readonly property Connections c3: Connections { target: Windows; function onOpened(w) { shell.settled(Apps.idForWindow(w.appId)); shell.launcher = false } }
    readonly property Connections c4: Connections { target: Config; function onChanged(k) { if (k === "saver" || k === "saverAfter" || k === "lockAfter") Sys.spawn(["nexos-idle"].concat(shell.gaming ? ["game"] : [])); else if (k === "nightLight") shell.night(); else if (k === "accentAuto") shell.tint(); else if (k === "darkAuto" || k === "darkFrom" || k === "darkTo") { shell.wasNight = -1; shell.clockwork() } } }
    // Dark mode by the clock. It only acts when the time comes, so you can still switch by hand in between.
    property int wasNight: -1
    function clockwork() {
        if (Config.darkAuto !== true) { wasNight = -1; return }
        const h = Sys.now.getHours(), f = Config.darkFrom, t = Config.darkTo, n = (f > t ? h >= f || h < t : h >= f && h < t) ? 1 : 0
        if (n !== wasNight) { wasNight = n; Config.set("dark", n === 1) }
    }
    readonly property Connections c5: Connections { target: Sys; function onTick() { shell.clockwork(); shell.moment() } }
    function moment() { const n = Sys.now, m = Math.floor(n.getMinutes() / 10) * 10; Theme.moment = ("0" + n.getHours()).slice(-2) + ("0" + m).slice(-2) }
    // The accent color can follow the wallpaper
    readonly property string paper: Theme.paperNow
    onPaperChanged: tint()
    function tint() { if (Config.accentAuto === true) Config.set("accent", Sys.accentOf(paper)) }
    // A new wallpaper every so often
    readonly property Timer shuffle: Timer { interval: Math.max(1, Config.wallpaperShuffle) * 60000; repeat: true; running: Config.wallpaperShuffle > 0; onTriggered: shell.nextPaper() }
    function nextPaper() {
        const l = Sys.files("/usr/share/backgrounds/nexos", ["*.jpg", "*.png"]).concat(Sys.files(Sys.home + "/Pictures/Wallpapers", ["*.jpg", "*.jpeg", "*.png", "*.webp"])).map(x => x.path).filter(x => x !== Theme.wallpaper)
        if (l.length) Config.set(Theme.dark && Config.wallpaperAuto ? "wallpaperDark" : "wallpaper", l[Math.floor(Math.random() * l.length)])
    }
    function night() { Sys.run(["sh", "-c", Config.nightLight ? "pgrep -x wlsunset || exec setsid wlsunset -T 3901 -t 3900 -l 0 -L 0 >/dev/null 2>&1 &" : "pkill -x wlsunset"]) }
    readonly property Timer unbounce: Timer { interval: 1500; repeat: true; running: Object.keys(shell.bouncing).length > 0; onTriggered: { for (const k in shell.bouncing) if (Date.now() - shell.bouncing[k] > 9000) shell.settled(k) } }
    Component.onCompleted: {
        if (Config.nightLight) night()
        if (Sys.user === "guest") soon2.start()
        soon(watchClips, 2500)
        clockwork(); moment()
        if (Config.startupAnimation && !Theme.still && Sys.env("NEXOS_NO_INTRO") === "") intro.play(); else ready = true
    }
    readonly property Timer soon2: Timer { interval: 7000; onTriggered: Sys.run(["notify-send", "-u", "critical", "-a", "Nexos", "-i", "nexos", "You're a guest", "Everything you make or download here is deleted when you log out. Put what you want to keep on a USB drive or send it to yourself."]) }
    readonly property Instantiator walls: Instantiator { model: Qt.application.screens; delegate: Wallpaper { required property var modelData; screen: modelData; shell: shell_ } }
    readonly property QtObject shell_: shell
    readonly property Instantiator bars: Instantiator { model: Qt.application.screens; delegate: MenuBar { required property var modelData; screen: modelData; shell: shell_ } }
    readonly property Dock dock: Dock { shell: shell_ }
    readonly property Pill pill: Pill { shell: shell_ }
    readonly property Instantiator corners: Instantiator { model: ["TL", "TR", "BL", "BR"]; delegate: Corner { required property string modelData; at: modelData; shell: shell_ } }
    readonly property Popups popups: Popups { shell: shell_ }
    readonly property Launcher launcherWin: Launcher { shell: shell_ }
    readonly property Search searchWin: Search { shell: shell_ }
    readonly property Toasts toasts: Toasts { shell: shell_ }
    readonly property Osd osd: Osd {}
    readonly property Gaming game: Gaming { shell: shell_ }
    readonly property Usage usage: Usage { shell: shell_ }
    // Things that are going on right now, for the pill at the top. Any program can add one:  nexos msg "live<newline>id<newline>{json}"
    property var lives: ({})
    function live(id, json) { const l = Object.assign({}, lives); let d = json; try { if (typeof json === "string") d = json ? JSON.parse(json) : null } catch (e) { d = null } if (!d) { if (!l[id]) return; delete l[id] } else l[id] = Object.assign({ since: l[id] ? l[id].since : Date.now() }, d, { seen: Date.now() }); lives = l }
    readonly property Timer liveOld: Timer { interval: 5000; repeat: true; running: Object.keys(shell.lives).length > 0; onTriggered: { for (const k in shell.lives) if (Date.now() - shell.lives[k].seen > (shell.lives[k].keep || 60) * 1000) shell.live(k, null) } }   // a program that crashed says nothing more
    // Your phone, if you linked one
    readonly property Phone phone: Phone { on: Config.phone === true }
    readonly property bool busyCalling: !!phone.call.state && phone.call.here === true
    readonly property Agenda agenda: Agenda { shell: shell_ }
    readonly property Nearby nearby: Nearby { shell: shell_ }
    readonly property Nesu nesu: Nesu { shell: shell_ }
    readonly property CallCard callCard: CallCard { shell: shell_ }
    property var phoneNotes: ({})        // notification id -> what opening it should show
    function phoneNote(title, body, icon, open, acts) { const safe = String(body).replace(/&/g, "&amp;").replace(/</g, "&lt;"), id = Notifs.Notify("Phone", 0, icon, title, safe, ["default", "Open"].concat(acts || []), { "desktop-entry": "nexos-phone" }, 9000); const m = Object.assign({}, phoneNotes); m[id] = open; phoneNotes = m }
    readonly property Connections c6: Connections {
        target: shell.phone
        function onEvent(e) {
            if (e.e === "note") { shell.phoneNote("Phone", e.t, "nexos-phone", "messages"); return } if (Config.phoneAlerts === false) return
            if (e.e === "text") { if (shell.win && shell.win.appId === "org.nexos.phone") { if (Config.uiSounds) Sys.sound("text"); return } shell.phoneNote(e.name, e.b, "nexos-phone", "thread:" + e.id, ["reply", "Reply"]) }
            else if (e.e === "missed") shell.phoneNote("Missed call", e.name || e.n || "Unknown number", "nexos-phone", "calls", e.n ? ["call", "Call back"] : []) }
    }
    readonly property Connections c7: Connections { target: Notifs; function onChosen(id, key) { if (id === shell.filmNote) { Sys.spawn(key === "show" ? ["thunar", shell.filmFile.replace(/\/[^\/]*$/, "")] : ["xdg-open", shell.filmFile]); return } const o = shell.phoneNotes[id]; if (!o) return; if (key === "call") { const c = shell.phone.recent[0]; if (c) shell.phone.dial(c.n, c.name || "") } else Sys.spawn(["nexos", "phone", o]) } }
    readonly property PowerDialog powerDialog: PowerDialog { shell: shell_ }
    readonly property Intro intro: Intro { shell: shell_ }
}
