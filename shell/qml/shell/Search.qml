import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    required property var shell
    property real on: 0
    property var files: []
    property int sel: 0
    property point at: Qt.point(-1, -1)      // where the pointer is: only when it moves does it choose
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-search"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityExclusive
    width: Screen.width; height: Screen.height; color: "transparent"; visible: shell.search || on > .01
    Connections { target: w.shell; function onSearchChanged() { if (w.shell.search) { q.text = ""; w.files = []; w.on = 1; q.forceActiveFocus() } else w.on = 0 } }
    onVisibleChanged: if (visible) q.forceActiveFocus()
    Behavior on on { NumberAnimation { duration: Theme.t(170); easing.type: Easing.OutCubic } }
    readonly property var pagesList: [["Wi-Fi and network", "network", "wifi internet"], ["Bluetooth", "bluetooth", "headphones"], ["Appearance", "look", "dark mode theme color accent"], ["Wallpaper", "wallpaper", "background picture"], ["Screen Saver", "saver", "idle"], ["Dock", "dock", "magnification icons folders stacks"], ["Animations", "motion", "genie wobbly effects fire"], ["Displays", "display", "resolution scale monitor"], ["Nesu", "nesu", "assistant voice hey nesu talk siri"], ["Phone", "phone", "call text sms iphone android link number"], ["Sound", "sound", "volume speaker"], ["Android apps", "android", "waydroid apk phone"], ["Windows apps", "windows", "wine exe"], ["Keyboard", "keyboard", "layout language"], ["Mouse and touchpad", "mouse", "scroll speed"], ["Power", "power", "battery sleep"], ["Update", "update", "upgrade"], ["About", "about", "version"], ["Keyboard shortcuts", "shortcuts", "keys help"]]
    function calc(s) {
        const e = s.replace(/×|x(?=\s*\d)/g, "*").replace(/÷/g, "/").replace(/\^/g, "**").replace(/(\d+(?:\.\d+)?)%/g, "($1/100)").replace(/\bsqrt\b/g, "Math.sqrt").replace(/\bpi\b/gi, "Math.PI").replace(/\b(sin|cos|tan|log|abs|round)\b/g, "Math.$1")
        if (!/[\d)]/.test(e) || !/[+\-*\/%(]/.test(e.replace(/^-/, "")) || !/^[\d\s+\-*\/().,%]*$/.test(e.replace(/Math\.(sqrt|PI|sin|cos|tan|log|abs|round)/g, ""))) return null
        try { const v = Function("return (" + e + ")")(); return typeof v === "number" && isFinite(v) ? String(Math.round(v * 1e10) / 1e10) : null } catch (x) { return null }
    }
    readonly property var hits: {
        const s = q.text.trim(); if (!s) return []
        const r = [], c = calc(s), l = s.toLowerCase()
        if (c !== null) r.push({ head: "Calculator", t: s + " = " + c, sub: "Press Enter to copy", icon: "nexos-calculator", act: () => Sys.copy(c) })
        Apps.search(s, 6).forEach((a, i) => r.push({ head: i ? "" : "Apps", t: a.name, sub: a.kind === "App" ? "" : a.kind + " app", icon: a.icon, act: () => w.shell.start(a.id) }))
        pagesList.filter(p => (p[0] + " " + p[2]).toLowerCase().indexOf(l) >= 0).slice(0, 4).forEach((p, i) => r.push({ head: i ? "" : "Settings", t: p[0], sub: "", icon: "nexos-settings", act: () => w.shell.settings(p[1]) }))
        w.shell.extras.filter(p => (p[0] + " " + p[1]).toLowerCase().indexOf(l) >= 0).slice(0, 3).forEach((p, i) => r.push({ head: i ? "" : "Tools", t: p[0], sub: "", icon: p[3], act: () => w.shell.soon(() => w.shell.command(p[2])) }))
        files.slice(0, 6).forEach((f, i) => r.push({ head: i ? "" : "Files", t: f.split("/").pop(), sub: f.replace(Sys.home, "Home").split("/").slice(0, -1).join(" › "), icon: f.endsWith("/") ? "folder" : "text-x-generic", act: () => Sys.spawn(["xdg-open", f]) }))
        if (Config.nesu !== false) r.push({ head: "Nesu", t: "Ask Nesu “" + s + "”", sub: "", icon: "nexos-nesu", act: () => w.shell.nesu.command(s) })
        r.push({ head: "Web", t: "Search the web for “" + s + "”", sub: "", icon: "firefox-esr", act: () => Sys.spawn(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(s)]) })
        return r
    }
    onHitsChanged: { sel = 0; at = Qt.point(-1, -1) }
    Timer { id: ft; interval: 220; onTriggered: { const s = q.text.trim(); if (s.length < 2) { w.files = []; return } Sys.run(["timeout", "4", "find", Sys.home, "-maxdepth", "6", "-name", ".*", "-prune", "-o", "-iname", "*" + s.replace(/[*?\[\]\\]/g, "") + "*", "-print"], (c, o) => { if (q.text.trim() === s) w.files = o.split("\n").filter(x => x).slice(0, 12) }) } }
    function go(i) { const h = hits[i]; if (!h) return; w.shell.search = false; h.act() }
    MouseArea { anchors.fill: parent; onClicked: w.shell.search = false }
    Glass {
        id: box; width: Math.min(640, parent.width - 40); height: 58 + (w.hits.length ? list.height + 12 : 0); radius: 18; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * .22; opacity: w.on; scale: .96 + .04 * w.on
        Behavior on height { NumberAnimation { duration: Theme.t(180); easing.type: Easing.OutCubic } }
        clip: true; MouseArea { anchors.fill: parent }
        Sym { name: "search"; s: 24; x: 18; y: 17; color: Theme.sub }
        TextField { id: q; x: 50; y: 5; width: parent.width - 66; height: 48; font.family: Theme.font; font.pixelSize: 22; color: Theme.text; placeholderText: "Search apps, files, settings or the web"; placeholderTextColor: Theme.sub; selectionColor: Theme.accent; background: null; topPadding: Math.max(0, contentHeight - Math.ceil(font.pixelSize * 1.22)) - 24; bottomPadding: -24; verticalAlignment: TextInput.AlignVCenter; onTextChanged: ft.restart()
            Keys.onEscapePressed: { if (text) text = ""; else w.shell.search = false } Keys.onReturnPressed: w.go(w.sel); Keys.onDownPressed: w.sel = Math.min(w.hits.length - 1, w.sel + 1); Keys.onUpPressed: w.sel = Math.max(0, w.sel - 1) }
        Rectangle { visible: w.hits.length; y: 57; x: 12; width: parent.width - 24; height: 1; color: Theme.line }
        Column { id: list; y: 62; x: 8; width: parent.width - 16
            Repeater { model: w.hits
                Item { id: h; required property var modelData; required property int index; width: list.width; height: 40 + (modelData.head ? 22 : 0)
                    Txt { visible: !!h.modelData.head; text: h.modelData.head; x: 10; y: 5; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.sub }
                    Rectangle { width: parent.width; height: 40; anchors.bottom: parent.bottom; radius: 10; color: w.sel === h.index ? Theme.accent : "transparent"
                        AppIcon { x: 9; s: 28; anchors.verticalCenter: parent.verticalCenter; icon: h.modelData.icon }
                        Column { x: 47; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; Txt { width: parent.width; text: h.modelData.t; font.weight: Font.Medium; color: w.sel === h.index ? "#FFFFFF" : Theme.text } Txt { visible: !!h.modelData.sub; width: parent.width; text: h.modelData.sub; font.pixelSize: 11; color: w.sel === h.index ? "#D9FFFFFF" : Theme.sub } }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: m => { const p = mapToItem(null, m.x, m.y); if (w.at.x >= 0 && (p.x !== w.at.x || p.y !== w.at.y)) w.sel = h.index; w.at = p } onClicked: w.go(h.index) } } } } }
    }
}
