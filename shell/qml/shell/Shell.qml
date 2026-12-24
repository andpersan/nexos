import QtQuick
import QtQuick.Window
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
    property bool dnd: Config.dnd === true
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
        case "intro": intro.play(); break
        case "quit": Qt.quit(); break
        }
    }
    readonly property Connections c1: Connections { target: Sys; function onMessage(t) { shell.command(t) } }
    readonly property Connections c2: Connections {
        target: Notifs
        function onPosted(n) {
            const k = shell.notes.filter(x => x.id !== n.id); k.unshift(n); shell.notes = k.slice(0, 60)
            if (!shell.dnd || n.urgency === 2) { toasts.add(n); if (Config.uiSounds && n.urgency > 0) Sys.sound("notify") }
        }
        function onWithdrawn(id) { shell.notes = shell.notes.filter(x => x.id !== id); toasts.drop(id) }
    }
    readonly property Connections c3: Connections { target: Windows; function onOpened(w) { shell.settled(Apps.idForWindow(w.appId)); shell.launcher = false } }
    readonly property Connections c4: Connections { target: Config; function onChanged(k) { if (k === "nightLight") shell.night() } }
    function night() { Sys.run(["sh", "-c", Config.nightLight ? "pgrep -x wlsunset || exec setsid wlsunset -T 3901 -t 3900 -l 0 -L 0 >/dev/null 2>&1 &" : "pkill -x wlsunset"]) }
    readonly property Timer unbounce: Timer { interval: 1500; repeat: true; running: Object.keys(shell.bouncing).length > 0; onTriggered: { for (const k in shell.bouncing) if (Date.now() - shell.bouncing[k] > 9000) shell.settled(k) } }
    Component.onCompleted: {
        if (Config.nightLight) night()
        if (Config.startupAnimation && !Theme.still && Sys.env("NEXOS_NO_INTRO") === "") intro.play(); else ready = true
    }
    readonly property Instantiator walls: Instantiator { model: Qt.application.screens; delegate: Wallpaper { required property var modelData; screen: modelData; shell: shell_ } }
    readonly property QtObject shell_: shell
    readonly property Instantiator bars: Instantiator { model: Qt.application.screens; delegate: MenuBar { required property var modelData; screen: modelData; shell: shell_ } }
    readonly property Dock dock: Dock { shell: shell_ }
    readonly property Popups popups: Popups { shell: shell_ }
    readonly property Launcher launcherWin: Launcher { shell: shell_ }
    readonly property Search searchWin: Search { shell: shell_ }
    readonly property Toasts toasts: Toasts { shell: shell_ }
    readonly property Osd osd: Osd {}
    readonly property PowerDialog powerDialog: PowerDialog { shell: shell_ }
    readonly property Intro intro: Intro { shell: shell_ }
}
