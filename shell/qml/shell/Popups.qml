import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
// A full-screen, click-away layer that hosts every menu and panel
Window {
    id: w
    required property var shell
    property string shown: ""          // stays set while the closing animation plays
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-popup"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: Screen.width; height: Screen.height; color: "transparent"; visible: shown !== ""
    onVisibleChanged: if (visible) region()
    onWidthChanged: region()
    onHeightChanged: region()
    function region() { Sys.inputRegion(w, [Qt.rect(0, 30, width, height - 30)]) }
    Connections { target: w.shell; function onPopupChanged() { if (w.shell.popup) { gone.stop(); w.shown = w.shell.popup; w.region() } else gone.restart() } }
    Timer { id: gone; interval: 170; onTriggered: w.shown = "" }
    readonly property bool open: shell.popup !== ""
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: w.shell.popup = "" }

    function menu(n) {
        const s = shell, t = s.win, id = s.activeId, live = !!t
        const mine = live ? s.windowsOf(id) : []
        const open = p => () => Sys.spawn(["xdg-open", p])
        switch (n) {
        case "logo": return [{ t: "About This Computer", act: () => s.settings("about") }, { sep: true }, { t: "System Settings…", k: "Super ,", act: () => s.settings("") }, { t: "Nexos Store…", act: () => Sys.spawn(["nexos", "store"]) }, { sep: true },
            { t: "Task Manager…", k: "Ctrl Shift Esc", act: () => Sys.spawn(["nexos", "monitor"]) }, { sep: true }, { t: "Sleep", act: () => s.doPower("sleep") }, { t: "Restart…", act: () => s.power = "restart" }, { t: "Shut Down…", act: () => s.power = "shutdown" }, { sep: true },
            { t: "Lock Screen", k: "Super L", act: () => s.lock() }, { t: "Log Out " + Sys.user + "…", act: () => s.power = "logout" }]
        case "app": return live ? [{ t: "Hide " + s.activeName, k: "Super M", act: () => { for (const x of mine) x.setMinimized(true) } }, { t: "Hide Others", act: () => { for (const x of Windows.list) if (mine.indexOf(x) < 0) x.setMinimized(true) } }, { t: "Show All", act: () => { for (const x of Windows.list) x.setMinimized(false) } }, { sep: true },
            { t: Config.dockApps.indexOf(id) >= 0 ? "Remove from Dock" : "Keep in Dock", off: !id, act: () => pin(id) }, { sep: true }, { t: "Quit " + s.activeName, k: "Super Q", act: () => { for (const x of mine) x.closeWindow() } }]
            : [{ t: "About This Computer", act: () => s.settings("about") }, { t: "System Settings…", act: () => s.settings("") }]
        case "file": return live ? [{ t: "New Window", off: !id, act: () => s.start(id) }, { sep: true }, { t: "Close Window", act: () => t.closeWindow() }] : [{ t: "New Files Window", k: "Super E", act: () => s.start("thunar") }, { t: "New Terminal Window", k: "Super T", act: () => s.start("foot") }]
        case "edit": return [{ t: "Undo", k: "Ctrl Z", act: () => s.keys(["ctrl"], "z") }, { t: "Redo", k: "Ctrl Shift Z", act: () => s.keys(["ctrl", "shift"], "z") }, { sep: true }, { t: "Cut", k: "Ctrl X", act: () => s.keys(["ctrl"], "x") }, { t: "Copy", k: "Ctrl C", act: () => s.keys(["ctrl"], "c") }, { t: "Paste", k: "Ctrl V", act: () => s.keys(["ctrl"], "v") }, { t: "Select All", k: "Ctrl A", act: () => s.keys(["ctrl"], "a") }]
        case "view": return (live ? [{ t: t.fullscreen ? "Leave Full Screen" : "Enter Full Screen", k: "Super F", act: () => t.setFullscreen(!t.fullscreen) }, { sep: true }] : []).concat([{ t: "Show All Windows", k: "Super Tab", act: () => Sys.wm("scale/toggle") }, { t: "Show Desktop", k: "Super D", act: () => { const any = Windows.list.some(x => !x.minimized); for (const x of Windows.list) x.setMinimized(any) } }, { sep: true }, { t: "Dark Mode", check: Theme.dark, act: () => Config.set("dark", !Theme.dark) }])
        case "go": return [{ t: "Home", act: open(Sys.home) }, { t: "Desktop", act: open(Sys.home + "/Desktop") }, { t: "Documents", act: open(Sys.home + "/Documents") }, { t: "Downloads", act: open(Sys.home + "/Downloads") }, { t: "Pictures", act: open(Sys.home + "/Pictures") }, { sep: true }, { t: "All Apps", k: "Super A", act: () => s.launcher = true }, { t: "Trash", act: () => Sys.spawn(["thunar", "trash:///"]) }]
        case "window": return [{ t: "Minimize", k: "Super M", act: () => t.setMinimized(true) }, { t: t && t.maximized ? "Restore" : "Zoom", k: "Super ↑", act: () => t.setMaximized(!t.maximized) }, { sep: true }, { t: "Move to Left Half", k: "Super ←", act: () => s.keys(["logo"], "Left") }, { t: "Move to Right Half", k: "Super →", act: () => s.keys(["logo"], "Right") }, { sep: true }].concat(Windows.list.map(x => ({ t: x.title || x.appId, check: x.active, act: () => x.activate() })))
        case "help": return [{ t: "Search Nexos", k: "Super Space", act: () => s.search = true }, { t: "Ask Nesu", k: "Super N", act: () => s.command("nesu") }, { t: "Keyboard Shortcuts", act: () => s.settings("shortcuts") }, { t: "Welcome Tour", act: () => Sys.spawn(["nexos", "welcome"]) }]
        case "desktop": return [{ t: "New Folder", act: () => Sys.run(["sh", "-c", "cd \"$HOME/Desktop\" && n='New Folder'; i=2; while [ -e \"$n\" ]; do n=\"New Folder $i\"; i=$((i+1)); done; mkdir \"$n\""]) }, { sep: true }, { t: "Change Wallpaper…", act: () => s.settings("wallpaper") }, { t: "Widgets…", act: () => s.settings("widgets") }, { t: "Personalize…", act: () => s.settings("look") }, { t: "Dark Mode", check: Theme.dark, act: () => Config.set("dark", !Theme.dark) }, { sep: true }, { t: "Open Terminal", act: () => s.start("foot") }, { t: "System Settings…", act: () => s.settings("") }]
        case "widget": { const i = s.popupArg.i, l = Config.widgets || []; return [{ t: "Remove Widget", act: () => Config.set("widgets", l.filter((x, j) => j !== i)) }, { sep: true }, { t: "Widgets…", act: () => s.settings("widgets") }] }
        case "dock": {
            const k = s.popupArg.key, a = Apps.get(k), ws = s.windowsOf(k)
            if (s.popupArg.kind === "trash") return [{ t: "Open", act: () => Sys.spawn(["thunar", "trash:///"]) }, { t: "Empty Trash", act: () => Sys.run(["gio", "trash", "--empty"], () => { if (Config.uiSounds) Sys.sound("trash") }) }]
            if (s.popupArg.kind === "dir") { const p = k.slice(4), l = Config.dockFolders || [], f = l.find(x => x.p === p) || {}, set = v => () => Config.set("dockFolders", l.map(x => x.p === p ? { p: p, v: v } : x))
                return [{ t: "Open in Files", act: () => Sys.spawn(["xdg-open", s.dirPath(p)]) }, { sep: true }].concat([["auto", "Show by Itself"], ["fan", "Show as Fan"], ["grid", "Show as Grid"]].map(x => ({ t: x[1], check: (f.v || "auto") === x[0], act: set(x[0]) })), [{ sep: true }, { t: "Remove from Dock", act: () => Config.set("dockFolders", l.filter(x => x.p !== p)) }, { t: "More Folders…", act: () => s.settings("dock") }]) }
            if (s.popupArg.kind === "dock") return [{ t: "Task Manager…", k: "Ctrl Shift Esc", act: () => Sys.spawn(["nexos", "monitor"]) }, { t: "Show Desktop", act: () => s.command("desktop") }, { sep: true }, { t: "Hide Automatically", check: Config.dockAutohide === true, act: () => Config.set("dockAutohide", !Config.dockAutohide) }, { t: "Magnify", check: Config.dockMagnify === true, act: () => Config.set("dockMagnify", !Config.dockMagnify) }, { sep: true }]
                .concat([["left", "Dock on the Left"], ["bottom", "Dock at the Bottom"], ["right", "Dock on the Right"]].map(x => ({ t: x[1], check: Config.dockSide === x[0], act: () => Config.set("dockSide", x[0]) })), [{ sep: true }, { t: "Dock Settings…", act: () => s.settings("dock") }])
            const l = ws.map(x => ({ t: x.title || a.name, check: x.active, act: () => x.activate() })); if (l.length) l.push({ sep: true })
            if (a.id && k !== "nexos-launcher") l.push({ t: ws.length ? "New Window" : "Open", act: () => s.start(k) })
            if (a.id) l.push({ t: Config.dockApps.indexOf(k) >= 0 ? "Remove from Dock" : "Keep in Dock", act: () => pin(k) })
            if (k === "nexos-launcher") l.push({ t: "Dock Settings…", act: () => s.settings("dock") })
            if (ws.length) l.push({ sep: true }, { t: "Quit", act: () => { for (const x of ws) x.closeWindow() } })
            return l }
        }
        return []
    }
    function pin(id) { const l = Config.dockApps.slice(), i = l.indexOf(id); if (i >= 0) l.splice(i, 1); else l.push(id); Config.set("dockApps", l) }
    readonly property bool isMenu: shown !== "" && shown !== "control" && shown !== "notes"
    MenuPanel {
        id: mp; shell: w.shell; up: w.shown === "dock"
        visible: w.isMenu; items: w.isMenu ? w.menu(w.shown) : []
        readonly property var dock: w.shell.dock; readonly property int far: dock ? dock.bar + dock.off + 10 : 90
        x: { if (w.shown === "dock" && dock.vert) return dock.side === "left" ? far : w.width - far - width; const c = w.shown === "dock" ? w.shell.popupX - width / 2 : w.shell.popupX; return Math.max(6, Math.min(w.width - width - 6, c)) }
        y: w.shown === "dock" ? (dock.vert ? Math.max(36, Math.min(w.height - height - 8, w.height - dock.height + w.shell.popupX - height / 2)) : w.height - far - height) : w.shown === "desktop" || w.shown === "widget" ? Math.min(w.height - height - 8, w.shell.popupArg.y || 0) : 32
        opacity: w.open ? 1 : 0; scale: w.open ? 1 : .97
        Behavior on opacity { NumberAnimation { duration: Theme.t(110) } }
        Behavior on scale { NumberAnimation { duration: Theme.t(130); easing.type: Easing.OutCubic } }
    }
    ControlCenter { shell: w.shell; visible: opacity > 0 && w.shown === "control"; on: w.open && w.shown === "control"; x: w.width - width - 10; y: 38 }
    NoteCenter { shell: w.shell; visible: opacity > 0 && w.shown === "notes"; on: w.open && w.shown === "notes"; x: w.width - width - 10; y: 38; maxH: w.height - 60 }
}
