import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Nexos.Native
import "../common"
import "../settings"
AppWindow {
    id: win
    width: 900; height: 640; minimumWidth: 720; minimumHeight: 460; title: "Settings"
    property string page: Args[0] || "look"
    readonly property var pages: [["network", "Network", "wifi", "#2F7DF6"], ["bluetooth", "Bluetooth", "bluetooth", "#2F7DF6"], [],
        ["look", "Appearance", "palette", "#7A5CF5"], ["wallpaper", "Wallpaper", "image", "#12A98A"], ["saver", "Screen Saver", "moon", "#5B3FC4"], ["dock", "Dock", "dock", "#3B4358"], ["bar", "Menu Bar", "control", "#3B4358"], ["frames", "Window Style", "window", "#2F7DF6"], ["widgets", "Widgets", "widget", "#EF9A1D"], ["motion", "Animations", "sparkle", "#E44C8A"], ["display", "Displays", "display", "#2F7DF6"], ["corners", "Screen Corners", "square", "#2F7DF6"], [],
        ["nesu", "Nesu", "nesu", "#7A5CF5"], ["phone", "Phone", "call", "#12A98A"], [],
        ["android", "Android Apps", "phone", "#22A565"], ["windows", "Windows Apps", "window", "#3D63E0"], ["gaming", "Games", "game", "#E44C8A"], ["vr", "VR Headset", "vr", "#7A5CF5"], [],
        ["people", "Users", "users", "#2F7DF6"], ["usage", "Screen Time", "hourglass", "#5B3FC4"], [],
        ["printers", "Printers", "printer", "#667085"], ["sound", "Sound", "volume", "#EB4D4B"], ["keyboard", "Keyboard", "keyboard", "#667085"], ["mouse", "Mouse & Touchpad", "mouse", "#667085"], ["power", "Power & Lock", "battery", "#22B573"], ["time", "Date & Time", "clock", "#EF9A1D"], [],
        ["update", "Updates", "update", "#667085"], ["shortcuts", "Shortcuts", "book", "#12A98A"], ["about", "About", "info", "#667085"]]
    Connections { target: Sys; function onMessage(t) { if (win.pages.some(p => p[0] === t)) { win.page = t; win.raise(); win.requestActivate() } } }
    Rectangle { id: side; width: 218; height: parent.height; color: Theme.side; Behavior on color { ColorAnimation { duration: 200 } }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }
        MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }
        Flickable { id: sf; y: 48; width: parent.width; height: parent.height - 48; contentHeight: sc.height + 12; function seek() { let y = 0; for (const p of win.pages) { if (p[0] === win.page) break; y += p.length ? 32 : 12 } if (y < contentY) contentY = Math.max(0, y - 8); else if (y + 40 > contentY + height) contentY = Math.min(contentHeight - height, y + 48 - height) } onHeightChanged: { contentY = 0; seek() } Connections { target: win; function onPageChanged() { sf.seek() } } clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: sc; x: 10; width: parent.width - 20; spacing: 1
                Repeater { model: win.pages
                    Item { id: si; required property var modelData; width: sc.width; height: modelData.length ? 31 : 11
                        Rectangle { visible: si.modelData.length > 0; anchors.fill: parent; radius: 8; color: win.page === si.modelData[0] ? Theme.accent : sm.containsMouse ? Theme.hover : "transparent"
                            Rectangle { x: 7; width: 21; height: 21; radius: 6; anchors.verticalCenter: parent.verticalCenter; color: si.modelData[3] || "transparent"; Sym { anchors.centerIn: parent; name: si.modelData[2] || ""; s: 14; color: "#FFFFFF" } }
                            Txt { x: 37; height: parent.height; text: si.modelData[1] || ""; font.weight: Font.Medium; color: win.page === si.modelData[0] ? "#FFFFFF" : Theme.text }
                            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: win.page = si.modelData[0] } } } } } } }
    Txt { x: side.width + 26; y: 14; height: 26; font.pixelSize: 19; font.weight: Font.Bold; text: { for (const p of win.pages) if (p[0] === win.page) return p[1]; return "" } }
    Binding { target: Sys; property: "everySecond"; value: win.page === "time" }
    Loader { id: ld; x: side.width; y: 48; width: parent.width - x; height: parent.height - y; sourceComponent: ({ vr: pVr, corners: pCorners, printers: pPrint, gaming: pGaming, people: pPeople, usage: pUsage, network: pNet, bluetooth: pBt, look: pLook, wallpaper: pWall, saver: pSaver, dock: pDock, bar: pBar, frames: pFrames, widgets: pWidgets, motion: pMotion, display: pDisp, nesu: pNesu, phone: pPhone, android: pAndroid, windows: pWin, sound: pSound, keyboard: pKb, mouse: pMouse, power: pPower, time: pTime, update: pUpdate, shortcuts: pKeys, about: pAbout })[win.page] || pLook
        onLoaded: { fadeIn.restart() } NumberAnimation { id: fadeIn; target: ld; property: "opacity"; from: 0; to: 1; duration: Theme.t(180) } }
    component Page: Scroll { id: pg; pad: 24; default property alias kids: cl.data; ColumnLayout { id: cl; width: parent.width; spacing: 16 } }
    component Hint: Txt { Layout.fillWidth: true; Layout.leftMargin: 4; color: Theme.sub; font.pixelSize: 12; wrapMode: Text.WordWrap; elide: Text.ElideNone }
    component Head: Txt { Layout.leftMargin: 4; Layout.bottomMargin: -8; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12 }
    component Sw: Row_ { id: sw; property string key; Toggle { on: Config[sw.key] === true; onToggled: v => Config.set(sw.key, v) } }

    component Pk: Row_ { id: pk; property string key; property var options: []; property int w_: 170; Picker { width: pk.w_; options: pk.options; value: Config[pk.key]; onPicked: v => Config.set(pk.key, v) } }
    function clean(o) { const v = {}; for (const k of Theme.lookKeys) v[k] = o[k] === undefined ? Theme.lookBase[k] : o[k]; return JSON.stringify(v) }
    Component { id: pVr; Page { Vr { Layout.fillWidth: true } } }
    Component { id: pPrint; Page { Printers { Layout.fillWidth: true } } }
    Component { id: pLook; Page { id: lp
        property bool naming: false
        readonly property string mine: { let k = ""; for (const x of Theme.lookKeys) k += Config[x]; return win.clean(Theme.readLook()) }
        Head { text: "Looks" }
        Grid { id: lg; Layout.fillWidth: true; columns: Math.max(3, Math.floor(width / 158)); spacing: 12; readonly property real cw: (width - (columns - 1) * spacing) / columns
            Repeater { model: Theme.looks.concat((Config.looks || []).map((l, i) => ({ name: l.name, set: l.set, own: i })))
                Item { id: lo; required property var modelData; readonly property var full: Object.assign({}, Theme.lookBase, modelData.set); readonly property bool on: lp.mine === win.clean(full); width: lg.cw; height: width * .62 + 26
                    Rectangle { width: parent.width; height: parent.width * .62; radius: 13; color: "transparent"; border.width: lo.on ? 3 : 0; border.color: Theme.accent; scale: lm.pressed ? .97 : 1; Behavior on scale { NumberAnimation { duration: 90 } } Mini { anchors.fill: parent; anchors.margins: lo.on ? 5 : 0; radius: lo.on ? 9 : 12; o: lo.full } }
                    Txt { y: parent.width * .62 + 6; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: lo.modelData.name; font.weight: lo.on ? Font.DemiBold : Font.Normal }
                    MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: Theme.useLook(lo.modelData.set) }
                    Rectangle { visible: lo.modelData.own !== undefined && (lm.containsMouse || dm_.containsMouse); x: parent.width - 28; y: 8; width: 20; height: 20; radius: 10; color: "#B3000000"; Sym { anchors.centerIn: parent; name: "close"; s: 10; color: "#FFFFFF" } MouseArea { id: dm_; anchors.fill: parent; hoverEnabled: true; onClicked: Config.set("looks", Config.looks.filter((x, i) => i !== lo.modelData.own)) } } } } }
        RowLayout { spacing: 8
            Btn { visible: !lp.naming; text: "Save this look"; icon: "save"; onClicked: { lp.naming = true; ln.text = ""; ln.forceActiveFocus() } }
            Btn { visible: !lp.naming; text: "Share it"; icon: "share"; onClicked: Sys.spawn(["nexos", "store", "share-look"]) } Btn { visible: !lp.naming; text: "More from others"; icon: "palette"; onClicked: Sys.spawn(["nexos", "store", "looks"]) }
            Field { id: ln; visible: lp.naming; implicitWidth: 200; placeholderText: "Name it"; maximumLength: 24; onAccepted: sv.clicked() }
            Btn { id: sv; visible: lp.naming; primary: true; text: "Save"; enabled: ln.text.trim() !== ""; onClicked: if (ln.text.trim()) { Config.set("looks", (Config.looks || []).concat([{ name: ln.text.trim(), set: Theme.readLook() }])); lp.naming = false } } Btn { visible: lp.naming; text: "Cancel"; onClicked: lp.naming = false } }
        Card { Row_ { text: "Dark mode"; sub: Config.darkAuto ? "On from " + win.hour(Config.darkFrom) + " to " + win.hour(Config.darkTo) : ""; Toggle { on: Theme.dark; onToggled: v => Config.set("dark", v) } }
            Sw { text: "Switch by itself"; sub: "Light during the day, dark in the evening"; key: "darkAuto"; last: Config.darkAuto !== true }
            Row_ { visible: Config.darkAuto === true; text: "Dark from"; last: true; Picker { width: 110; options: win.hours; value: Config.darkFrom; onPicked: v => Config.set("darkFrom", v) } Txt { text: "to"; height: 30 } Picker { width: 110; options: win.hours; value: Config.darkTo; onPicked: v => Config.set("darkTo", v) } } }
        Card { Row_ { text: "Accent color"; sub: Config.accentAuto ? "Follows your wallpaper" : ""; Repeater { model: Theme.accents; Rectangle { required property var modelData; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 11; color: modelData[1]; border.width: 1; border.color: "#22000000"; Rectangle { visible: !Config.accentAuto && String(Config.accent).toLowerCase() === parent.modelData[1].toLowerCase(); width: 8; height: 8; radius: 4; anchors.centerIn: parent; color: "#FFFFFF" } MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: Config.merge({ accentAuto: false, accent: modelData[1] }) } } }
                Rectangle { id: anyc; readonly property bool on: !Config.accentAuto && !Theme.accents.some(x => x[1].toLowerCase() === String(Config.accent).toLowerCase()); anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 11; border.width: 1; border.color: "#22000000"; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: anyc.on ? Theme.accent : "#FF5F6D" } GradientStop { position: .5; color: anyc.on ? Theme.accent : "#7CD992" } GradientStop { position: 1; color: anyc.on ? Theme.accent : "#5B8DEF" } }
                    Rectangle { visible: anyc.on; width: 8; height: 8; radius: 4; anchors.centerIn: parent; color: "#FFFFFF" } MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: cp.begin(String(Theme.accent)) } ColorPick { id: cp; fit: true; x: -width + 30; y: 30; onPicked: c => Config.merge({ accentAuto: false, accent: c }) } } }
            Sw { text: "Take it from the wallpaper"; key: "accentAuto" }
            Row_ { text: "Font"; last: true; Picker { width: 200; options: Sys.fonts().map(f => [f, f]); value: Theme.font; onPicked: v => Config.set("font", v) } } }
        Card { Sw { text: "Frosted glass"; sub: "Blur what's behind the dock, menus and panels"; key: "glass" }
            Row_ { text: "Light graphics"; sub: "Turns off blur and shadows to save power on slow computers"; last: !Config.liteAuto; Toggle { on: Config.lite; onToggled: v => { Config.set("liteAuto", false); Config.set("lite", v) } } }
            Row_ { visible: !!Config.liteAuto; text: "Chosen automatically"; sub: Sys.env("NEXOS_SOFT") === "1" ? "This computer has no 3D graphics Nexos can use, so light graphics is on." : "Your graphics card is fast enough for every effect."; last: true } }
        Card { Sw { text: "Night light"; sub: "Warmer colors that are easier on your eyes in the evening"; key: "nightLight" } Sw { text: "Interface sounds"; key: "uiSounds"; last: true } }
    } }
    readonly property var hours: { const r = []; for (let i = 0; i < 24; i++) r.push([i, hour(i)]); return r }
    function hour(h) { return Config.clock24 ? h + ":00" : ((h + 11) % 12 + 1) + (h < 12 ? " AM" : " PM") }
    Component { id: pWall; Page { id: wp_
        readonly property string key: Theme.dark && Config.wallpaperAuto ? "wallpaperDark" : "wallpaper"
        property var mine: []; property string c1: "#2F7DF6"; property string c2: ""
        // Your own pictures: Wallpapers first, then the newest of the rest
        Component.onCompleted: Sys.run(["sh", "-c", "cd; { find Pictures/Wallpapers -maxdepth 2 -type f -printf '9%T@ %p\\n'; find Pictures Downloads -maxdepth 2 -type f -size +40k -not -path 'Pictures/Wallpapers/*' -printf '1%T@ %p\\n'; } 2>/dev/null | grep -iE '\\.(jpe?g|png|webp)$' | sort -rn | head -40 | cut -d' ' -f2-"], (c, o) => mine = o.split("\n").filter(x => x).map(x => ({ path: Sys.home + "/" + x, name: x.split("/").pop().replace(/\.[^.]*$/, "") })))
        component Wp: Item { id: wi; property var o; implicitHeight: 138; Layout.fillWidth: true; readonly property bool on: Config[wp_.key] === o.path
            Rectangle { width: parent.width; height: 112; radius: 13; color: "transparent"; border.width: wi.on ? 3 : 0; border.color: Theme.accent; Pic { anchors.fill: parent; anchors.margins: wi.on ? 5 : 0; radius: wi.on ? 9 : 13; source: wi.o.path + (wi.o.at || "") } }
            Txt { y: 117; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: wi.o.name } MouseArea { anchors.fill: parent; onClicked: Config.set(wp_.key, wi.o.path) } }
        Card { Sw { text: "Match light and dark"; sub: "Use a different wallpaper in dark mode"; key: "wallpaperAuto" }
            Pk { text: "Change by itself"; key: "wallpaperShuffle"; options: [[0, "Never"], [15, "Every 15 minutes"], [60, "Every hour"], [1440, "Every day"]] }
            Pk { text: "Picture size"; key: "wallpaperFit"; last: true; options: [["fill", "Fill the screen"], ["fit", "Show all of it"], ["stretch", "Stretch"], ["center", "Actual size"], ["tile", "Tiles"]] } }
        Head { text: "Living: they change with the time of day" }
        GridLayout { Layout.fillWidth: true; columns: Math.max(3, Math.floor(width / 175)); columnSpacing: 14; rowSpacing: 14
            Repeater { model: ["Lake", "City", "Flow Day"]; Wp { id: lw; required property string modelData; property int k: -1; readonly property var hours: ["0600", "0715", "1000", "1400", "1730", "1915", "2030", "2200"]
                o: ({ path: "living:" + modelData, at: k < 0 ? "" : "@" + hours[k], name: modelData })
                HoverHandler { id: lh; onHoveredChanged: lw.k = hovered ? 0 : -1 } Timer { interval: 700; repeat: true; running: lh.hovered; onTriggered: lw.k = (lw.k + 1) % 8 } } } }
        Card { Pk { text: "On top of it"; sub: "Rests while a window covers the whole screen"; key: "wallpaperFx"; last: true; options: [["", "Nothing"], ["snow", "Snow"], ["rain", "Rain"], ["fireflies", "Fireflies"], ["bubbles", "Bubbles"], ["stars", "Shooting stars"]] } }
        Head { text: "Nexos" }
        GridLayout { Layout.fillWidth: true; columns: Math.max(3, Math.floor(width / 175)); columnSpacing: 14; rowSpacing: 14; Repeater { model: Sys.files("/usr/share/backgrounds/nexos", ["*.jpg", "*.png"]); Wp { required property var modelData; o: modelData } } }
        Head { text: "Colors" }
        Flow { Layout.fillWidth: true; spacing: 10
            Repeater { model: ["#1B2333", "#0E7C86", "#2F5BD7", "#5B3FC4", "#B0305C", "#D9622B", "#2D6A4F", "#E9ECF3", "#2F7DF6#7A5CF5", "#12A98A#2F7DF6", "#F2604F#7A2E8E", "#FFB88C#DE6262", "#141E30#243B55", "#FDC830#F37335"]
                Rectangle { required property string modelData; readonly property bool on: Config[wp_.key] === modelData; width: 52; height: 38; radius: 10; color: "transparent"; border.width: on ? 3 : 0; border.color: Theme.accent; Pic { anchors.fill: parent; anchors.margins: parent.on ? 5 : 0; radius: parent.on ? 6 : 10; source: parent.modelData } MouseArea { anchors.fill: parent; onClicked: Config.set(wp_.key, parent.modelData) } } }
            Btn { text: "Your own…"; implicitHeight: 38; onClicked: wc.begin(Config[wp_.key][0] === "#" ? Config[wp_.key].slice(0, 7) : "#2F7DF6"); ColorPick { id: wc; y: 42; onPicked: c => Config.set(wp_.key, c) } } }
        Head { visible: wp_.mine.length > 0; text: "Your pictures" }
        GridLayout { visible: wp_.mine.length > 0; Layout.fillWidth: true; columns: Math.max(3, Math.floor(width / 175)); columnSpacing: 14; rowSpacing: 14; Repeater { model: wp_.mine; Wp { required property var modelData; o: modelData } } }
        Hint { text: "Pictures from your Pictures and Downloads folders show up here. The ones in Pictures › Wallpapers also take part when the wallpaper changes by itself." }
        Btn { text: "Open Wallpapers folder"; icon: "folder"; onClicked: Sys.run(["sh", "-c", "mkdir -p \"$HOME/Pictures/Wallpapers\" && xdg-open \"$HOME/Pictures/Wallpapers\""]) }
    } }
    Component { id: pSaver; Page {
        Card { Pk { text: "Start after"; key: "saverAfter"; options: [[1, "1 minute"], [2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [20, "20 minutes"], [0, "Never"]] }
            Row_ { text: "Lock after"; sub: "Set this in Power & Lock"; last: true; Txt { text: Sys.live ? "Off" : Config.lockAfter ? Config.lockAfter + " minutes" : "Never"; color: Theme.sub } } }
        GridLayout { Layout.fillWidth: true; columns: Math.max(3, Math.floor(width / 200)); columnSpacing: 14; rowSpacing: 14
            Repeater { model: [["flow", "Flow"], ["stars", "Stars"], ["strings", "Strings"], ["mark", "Nexos"], ["clock", "Clock"], ["photos", "My pictures"], ["none", "None"]]
                Item { id: sv; required property var modelData; readonly property bool on: (Config.saver || "flow") === modelData[0]; implicitHeight: 146; Layout.fillWidth: true
                    Rectangle { id: sf; width: parent.width; height: 120; radius: 13; color: "transparent"; border.width: sv.on ? 3 : 0; border.color: Theme.accent
                        Rectangle { anchors.fill: parent; anchors.margins: sv.on ? 5 : 0; radius: 10; color: "#04060E"; clip: true
                            SaverArt { visible: ["flow", "stars", "strings"].indexOf(sv.modelData[0]) >= 0; anchors.fill: parent; kind: sv.modelData[0]; running: visible && sm.containsMouse; fps: 20 }
                            Logo { visible: sv.modelData[0] === "mark"; anchors.centerIn: parent; width: 50; height: 50; aurora: true }
                            Txt { visible: sv.modelData[0] === "clock"; anchors.centerIn: parent; text: Sys.fmt(Sys.now, Config.clock24 ? "HH:mm" : "h:mm"); color: "#F2F6FF"; font.pixelSize: 38; font.weight: Font.DemiBold }
                            Pic { visible: sv.modelData[0] === "photos"; anchors.fill: parent; radius: 10; source: visible ? "/usr/share/backgrounds/nexos/Sunset.jpg" : "" }
                            Txt { visible: sv.modelData[0] === "none"; anchors.centerIn: parent; text: "Off"; color: "#8FA3C8" } } }
                    Txt { y: 125; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: sv.modelData[1] }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: Config.set("saver", sv.modelData[0]) } } } }
        Btn { text: "Try it"; visible: Config.saver !== "none"; onClicked: Sys.run(["nexos", "msg", "saver"]) }
        Hint { text: "Any key or a push of the mouse ends it. You can also start it from a corner of the screen, in Mouse & Touchpad." }
    } }
    Component { id: pDock; Page { id: dkp
        property var homes: []
        Component.onCompleted: Sys.run(["sh", "-c", "cd; ls -d */ 2>/dev/null"], (c, o) => dkp.homes = ["."].concat(o.split("\n").filter(x => x).map(x => x.slice(0, -1))))
        Card { Pk { text: "Place"; key: "dockSide"; options: [["left", "Left"], ["bottom", "Bottom"], ["right", "Right"]] }
            Pk { text: "Style"; key: "dockStyle"; options: [["float", "Floating"], ["edge", "Full bar"], ["clear", "Only icons"]] }
            Row_ { text: "Size"; Slide { width: 220; value: (Config.dockSize - 28) / 60; onMoved: v => Config.set("dockSize", Math.round(28 + v * 60)) } }
            Row_ { text: "Space between icons"; last: true; Slide { width: 220; value: (Config.dockGap - 4) / 24; onMoved: v => Config.set("dockGap", Math.round(4 + v * 24)) } } }
        Card { Sw { text: "Magnify"; sub: "Icons grow as the pointer passes over them"; key: "dockMagnify" }
            Row_ { text: "How much"; visible: Config.dockMagnify; Slide { width: 220; value: (Config.dockZoom - 1.15) / 1.0; onMoved: v => Config.set("dockZoom", Math.round((1.15 + v) * 20) / 20) } }
            Pk { text: "Mark open apps with"; key: "dockMark"; last: true; options: [["dot", "A dot"], ["line", "A line"], ["none", "Nothing"]] } }
        Card { Sw { text: "Hide automatically"; key: "dockAutohide" } Sw { text: "Click an open app to minimize it"; key: "clickMinimize" } Sw { text: "Show the Trash"; key: "dockTrash"; last: true } }
        Head { text: "Folders in the dock" }
        Card { Repeater { model: Config.dockFolders || []; Row_ { id: df; required property var modelData; required property int index; text: modelData.p === "." ? "Home" : modelData.p.split("/").pop(); icon: "folder"
                Row { spacing: 8; Picker { width: 130; options: [["auto", "By itself"], ["fan", "Fan"], ["grid", "Grid"]]; value: df.modelData.v; onPicked: v => Config.set("dockFolders", Config.dockFolders.map((x, i) => i === df.index ? { p: x.p, v: v } : x)) } Btn { text: "Remove"; onClicked: Config.set("dockFolders", Config.dockFolders.filter((x, i) => i !== df.index)) } } } }
            Row_ { text: "Add a folder"; last: true; Picker { width: 200; options: dkp.homes.filter(h => !(Config.dockFolders || []).some(f => f.p === h)).map(h => [h, h === "." ? "Home" : h]); value: ""; onPicked: v => Config.set("dockFolders", (Config.dockFolders || []).concat([{ p: v, v: "auto" }])) } } }
        Hint { text: "Drag icons to rearrange them. Drag one off the dock to remove it. Right-click any app to keep it in the dock, or an empty spot for quick options." }
    } }
    Component { id: pBar; Page {
        Card { Pk { text: "Style"; key: "barStyle"; options: [["glass", "Glass"], ["solid", "Solid"], ["clear", "See-through"]] } Sw { text: "Show File, Edit and other menus"; key: "barMenus"; last: true } }
        Head { text: "Live pill" }
        Card { Sw { text: "Show what's going on"; sub: "Timers, calls, downloads, recordings and more, in the middle of the menu bar. Point at it and it opens."; key: "pill"; last: Config.pill === false } Sw { visible: Config.pill !== false; text: "Music"; sub: "What's playing, with buttons"; key: "pillMusic"; last: true } }
        Head { text: "Clock" }
        Card { Pk { text: "Place"; key: "barClock"; options: [["right", "Right"], ["center", "Middle"]] } Sw { text: "Show the date"; key: "clockDate" } Sw { text: "24-hour clock"; key: "clock24" } Sw { text: "Show seconds"; key: "clockSeconds"; last: true } }
        Head { text: "Icons" }
        Card { Sw { text: "Processor and memory"; sub: "Click it to open Task Manager"; key: "barLoad" } Sw { text: "Network"; key: "barNetwork" } Sw { text: "Search"; key: "barSearch"; last: !Sys.hasBattery } Sw { visible: Sys.hasBattery; text: "Battery percentage"; key: "batteryPercent"; last: true } }
    } }
    Component { id: pFrames; Page {
        Rectangle { Layout.fillWidth: true; implicitHeight: 190; radius: 14; color: "transparent"; clip: true; Pic { anchors.fill: parent; radius: 14; source: Theme.wallpaper }
            Rectangle { visible: Config.shadow !== "none"; anchors.centerIn: fr; anchors.verticalCenterOffset: 5; width: fr.width + 8; height: fr.height + 8; radius: fr.radius + 4; color: Config.shadow === "strong" ? "#59000000" : "#2E000000" }
            Rectangle { id: fr; anchors.centerIn: parent; width: 330; height: 130; radius: Config.corners; color: Theme.dark ? "#1D1F26" : "#FFFFFF"; border.width: 1; border.color: "#26000000"
                Rectangle { x: 1; y: 1; width: parent.width - 2; height: Config.slimTitles ? 26 : 32; topLeftRadius: Math.max(0, fr.radius - 1); topRightRadius: topLeftRadius; color: Theme.dark ? "#2B2E38" : "#F1F3F7"; Txt { anchors.centerIn: parent; text: "A window"; font.weight: Font.DemiBold }
                    Row { x: Theme.buttonsRight ? parent.width - width - 13 : 13; anchors.verticalCenter: parent.verticalCenter; spacing: 8; Repeater { model: Theme.buttonsRight ? [1, 2, 0] : [0, 1, 2]; Rectangle { required property int modelData; width: 13; height: 13; radius: 6.5; color: Theme.buttons === "symbols" ? "transparent" : Theme.buttons === "gray" ? (Theme.dark ? "#7D828E" : "#A9ADB6") : ["#FF665C", "#FFBD38", "#33C961"][modelData]; Sym { visible: Theme.buttons === "symbols"; anchors.centerIn: parent; s: 13; name: ["close", "minus", "plus"][parent.modelData] } } } } } } }
        Card { Pk { text: "Window buttons"; key: "buttonsSide"; options: [["left", "On the left"], ["right", "On the right"]] } Pk { text: "Button style"; key: "buttonsStyle"; last: true; options: [["color", "Colored"], ["gray", "Gray"], ["symbols", "Symbols"]] } }
        Card { Row_ { text: "Round corners"; sub: Config.corners === 0 ? "Square" : Config.corners + " px"; Slide { width: 220; value: Config.corners / 24; onMoved: v => Config.set("corners", Math.round(v * 24)) } }
            Pk { text: "Shadow"; key: "shadow"; options: [["none", "None"], ["soft", "Soft"], ["strong", "Strong"]]; sub: Config.lite ? "Light graphics is on, so windows have no shadow" : "" } Sw { text: "Slim title bars"; key: "slimTitles"; last: true } }
        Card { Pk { text: "Pointer size"; key: "cursorSize"; last: true; sub: "Some apps pick this up the next time you sign in"; options: [[24, "Normal"], [32, "Large"], [48, "Very large"]] } }
    } }
    Component { id: pWidgets; Page { id: wg
        function add(t) { const l = (Config.widgets || []).map(x => Object.assign({}, x)), n = l.length; const at = { clock: [.37, .1], analog: [.05, .1], calendar: [.05, .36], system: [.05, .68], note: [.78, .1] }[t]; const same = l.filter(x => x.t === t).length; l.push({ t: t, x: at[0] + same * .03, y: at[1] + same * .05 }); Config.set("widgets", l) }
        function drop(t) { const l = Config.widgets.map(x => Object.assign({}, x)); for (let i = l.length - 1; i >= 0; i--) if (l[i].t === t) { l.splice(i, 1); break } Config.set("widgets", l) }
        Hint { text: "Widgets live on the desktop, behind your windows. Drag them where you want them. Right-click one to remove it." }
        Card { Repeater { model: [["clock", "Clock", "Big time and date", "clock", "#EF9A1D"], ["analog", "Clock with hands", "", "clock", "#7A5CF5"], ["calendar", "Calendar", "This month", "book", "#EB4D4B"], ["system", "Computer", "Processor and memory. Double-click for Task Manager", "gauge", "#12A98A"], ["note", "Note", "Something to remember", "list", "#E08A12"]]
            Row_ { required property var modelData; required property int index; readonly property int n: (Config.widgets || []).filter(x => x.t === modelData[0]).length; text: modelData[1]; sub: modelData[2]; icon: modelData[3]; tint: modelData[4]; last: index === 4; Btn { visible: parent.parent.parent.n > 0; text: "Remove"; onClicked: wg.drop(modelData[0]) } Btn { text: "Add"; primary: parent.parent.parent.n === 0; onClicked: wg.add(modelData[0]) } } } }
        Head { visible: (Config.widgets || []).some(x => x.t === "note"); text: "What the note says" }
        Card { visible: (Config.widgets || []).some(x => x.t === "note"); Item { Layout.fillWidth: true; implicitHeight: 110; Flickable { anchors.fill: parent; anchors.margins: 12; contentHeight: ta.implicitHeight; clip: true; TextArea { id: ta; width: parent.width; padding: 0; background: null; wrapMode: TextArea.Wrap; color: Theme.text; font.family: Theme.font; font.pixelSize: 14; placeholderText: "Type here"; placeholderTextColor: Theme.sub; text: Config.widgetNote; onTextChanged: sn.restart(); Timer { id: sn; interval: 400; onTriggered: Config.set("widgetNote", ta.text) } } } } }
        Card { Sw { text: "See-through"; sub: "Let the wallpaper shine through widgets"; key: "widgetGlass"; last: true } }
    } }
    Component { id: pMotion; Motion { } }
    Component { id: pDisp; Page { id: dp
        property var outs: []
        function load() { Sys.run(["wlr-randr", "--json"], (c, o) => { try { dp.outs = JSON.parse(o) } catch (e) { dp.outs = [] } }) }
        Component.onCompleted: load()
        function put(o, k, v) { const d = Object.assign({}, Config.displays), m = (o.modes || []).find(x => x.current) || {}; d[o.name] = Object.assign({ mode: m.width ? m.width + "x" + m.height + "@" + Math.round(m.refresh * 1000) : "auto", scale: o.scale || 1, transform: "normal" }, d[o.name] || {}); d[o.name][k] = v; Config.set("displays", d)
            const a = ["wlr-randr", "--output", o.name]; if (k === "scale") a.push("--scale", String(v)); else if (k === "transform") a.push("--transform", v); else a.push("--mode", v.replace(/@(\d+)$/, (x, n) => "@" + (n / 1000))); Sys.run(a, () => rl.restart()) }
        Timer { id: rl; interval: 900; onTriggered: dp.load() }
        Repeater { model: dp.outs
            Card { id: oc; required property var modelData
                Row_ { icon: "display"; tint: Theme.accent; text: (oc.modelData.make ? oc.modelData.make + " " : "") + (oc.modelData.model || oc.modelData.name); sub: oc.modelData.name }
                Row_ { text: "Resolution"; Picker { width: 200; options: { const s = {}, r = []; for (const m of oc.modelData.modes || []) { const l = m.width + " × " + m.height + "  " + Math.round(m.refresh) + " Hz"; if (!s[l]) { s[l] = 1; r.push([m.width + "x" + m.height + "@" + Math.round(m.refresh * 1000), l]) } } return r } value: { const m = (oc.modelData.modes || []).find(x => x.current); return m ? m.width + "x" + m.height + "@" + Math.round(m.refresh * 1000) : "" } onPicked: v => dp.put(oc.modelData, "mode", v) } }
                Row_ { text: "Size of everything"; Picker { options: [[1, "100%"], [1.25, "125%"], [1.5, "150%"], [1.75, "175%"], [2, "200%"]]; value: oc.modelData.scale; onPicked: v => dp.put(oc.modelData, "scale", v) } }
                Row_ { text: "Rotation"; last: true; Picker { options: [["normal", "Normal"], ["90", "90°"], ["180", "180°"], ["270", "270°"]]; value: oc.modelData.transform; onPicked: v => dp.put(oc.modelData, "transform", v) } } } }
        Card { visible: Sys.hasBrightness; Row_ { text: "Brightness"; last: true; Slide { width: 220; value: Sys.brightness / 100; onMoved: v => Sys.setBrightness(Math.round(v * 100)) } } }
    } }
    Component { id: pNet; Page { id: np
        property var list: []; property bool radio: true; property string ask: ""; property string msg: ""; property string busy: ""
        function esc(l) { return l.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":")) }
        function load() { Sys.run(["nmcli", "radio", "wifi"], (c, o) => np.radio = o.trim() === "enabled"); Sys.run(["nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list"], (c, o) => { const s = {}, r = []; for (const l of o.split("\n")) { const f = np.esc(l); if (f.length < 4 || !f[3] || s[f[3]]) continue; s[f[3]] = 1; r.push({ on: f[0] === "*", sig: Number(f[1]), sec: f[2], ssid: f[3] }) } r.sort((a, b) => b.on - a.on || b.sig - a.sig); np.list = r }) }
        function join(n, pw) { np.busy = n; np.msg = ""; const a = ["nmcli", "--wait", "30", "device", "wifi", "connect", n]; if (pw) a.push("password", pw); Sys.run(a, (c, o, e) => { np.busy = ""; if (c) { if (!pw && np.list.find(x => x.ssid === n && x.sec)) np.ask = n; else np.msg = /Secrets|password|802-1x|psk/i.test(e + o) ? "That password didn't work." : "Couldn't connect to " + n + "." } else np.ask = ""; Sys.refreshNet(); np.load() }) }
        Component.onCompleted: load(); Timer { interval: 9000; repeat: true; running: true; onTriggered: if (!np.ask) np.load() }
        Card { Row_ { icon: Sys.net.type === "wifi" ? "wifi" : Sys.net.type === "ethernet" ? "ethernet" : "wifi-off"; tint: Sys.net.type === "none" ? "#8A93A5" : Theme.good; text: Sys.net.type === "none" ? "Not connected" : Sys.net.type === "ethernet" ? "Connected by cable" : "Connected to " + Sys.net.name; sub: Sys.net.type === "ethernet" ? Sys.net.name : ""; last: !Sys.net.wifi } Row_ { visible: !!Sys.net.wifi; text: "Wi-Fi"; last: true; Toggle { on: np.radio; onToggled: v => { np.radio = v; Sys.run(["nmcli", "radio", "wifi", v ? "on" : "off"], () => np.load()) } } } }
        AdBlock { }
        Hint { visible: !Sys.net.wifi; text: "No Wi-Fi adapter was found. In a virtual machine that's normal: it uses your real computer's connection." }
        Txt { visible: np.msg; Layout.leftMargin: 4; text: np.msg; color: Theme.bad }
        Card { visible: np.list.length > 0 && np.radio
            Repeater { model: np.list
                ColumnLayout { id: nl; required property var modelData; required property int index; spacing: 0; Layout.fillWidth: true
                    Row_ { text: nl.modelData.ssid; link: true; arrow: false; last: nl.index === np.list.length - 1 && np.ask !== nl.modelData.ssid; onClicked: if (!nl.modelData.on) { if (np.ask === nl.modelData.ssid) np.ask = ""; else np.join(nl.modelData.ssid, "") }
                        Spinner { visible: np.busy === nl.modelData.ssid; width: 18; height: 18 } Sym { visible: nl.modelData.on; name: "check"; s: 15; color: Theme.accent } Sym { visible: nl.modelData.sec; name: "lock"; s: 13; color: Theme.sub } Sym { name: "wifi"; s: 17; opacity: .35 + nl.modelData.sig / 160 } }
                    RowLayout { visible: np.ask === nl.modelData.ssid; Layout.margins: 12; spacing: 8; Field { id: pw; Layout.fillWidth: true; echoMode: TextInput.Password; placeholderText: "Password"; onAccepted: np.join(nl.modelData.ssid, text); onVisibleChanged: if (visible) forceActiveFocus() } Btn { primary: true; text: "Join"; enabled: pw.text.length > 7 && !np.busy; onClicked: np.join(nl.modelData.ssid, pw.text) } } } } }
    } }
    Component { id: pBt; Page { id: bp
        property bool have: true; property bool on: false; property var devs: []; property string busy: ""; property var scan: null
        function load() { Sys.run(["bluetoothctl", "show"], (c, o) => { bp.have = o.indexOf("Controller") >= 0; bp.on = o.indexOf("Powered: yes") >= 0 }); Sys.run(["sh", "-c", "bluetoothctl devices | while read -r _ m n; do i=$(bluetoothctl info $m); echo \"$m|$n|$(echo \"$i\" | grep -c 'Paired: yes')|$(echo \"$i\" | grep -c 'Connected: yes')\"; done"], (c, o) => { bp.devs = o.split("\n").filter(x => x).map(l => { const f = l.split("|"); return { mac: f[0], name: f[1], paired: f[2] === "1", on: f[3] === "1" } }).filter(d => d.paired || !/^([0-9A-F]{2}-){5}/.test(d.name)).sort((a, b) => b.on - a.on || b.paired - a.paired) }) }
        Component.onCompleted: { load(); scan = Sys.stream(["bluetoothctl", "--timeout", "120", "scan", "on"], () => {}, () => {}) } Component.onDestruction: if (scan) Sys.stopStream(scan)
        Timer { interval: 4000; repeat: true; running: true; onTriggered: bp.load() }
        Card { Row_ { icon: "bluetooth"; tint: bp.on ? Theme.accent : "#8A93A5"; text: "Bluetooth"; sub: bp.have ? "" : "No Bluetooth adapter was found"; last: true; Toggle { visible: bp.have; on: bp.on; onToggled: v => { bp.on = v; Sys.run(["sh", "-c", (v ? "rfkill unblock bluetooth; " : "") + "bluetoothctl power " + (v ? "on" : "off")], () => bp.load()) } } } }
        Card { visible: bp.on && bp.devs.length > 0; Repeater { model: bp.devs; Row_ { id: bd; required property var modelData; required property int index; text: modelData.name; sub: modelData.on ? "Connected" : modelData.paired ? "Paired" : "Nearby"; last: index === bp.devs.length - 1; Spinner { visible: bp.busy === bd.modelData.mac; width: 18; height: 18 }
            Btn { text: bd.modelData.on ? "Disconnect" : "Connect"; enabled: !bp.busy; onClicked: { const m = bd.modelData.mac; bp.busy = m; Sys.run(["sh", "-c", bd.modelData.on ? "bluetoothctl disconnect " + m : "bluetoothctl --timeout 20 pair " + m + "; bluetoothctl trust " + m + "; bluetoothctl --timeout 15 connect " + m], () => { bp.busy = ""; bp.load() }) } } Btn { visible: bd.modelData.paired; flat: true; icon: "trash"; onClicked: Sys.run(["bluetoothctl", "remove", bd.modelData.mac], () => bp.load()) } } } }
        Hint { visible: bp.on; text: "Looking for devices. Put your headphones, mouse or controller in pairing mode and it will show up here." }
    } }
    Component { id: pNesu; Page { id: np
        property bool have: Sys.exists(Sys.home + "/.local/share/nexos/voice/done"); property var job: null; property int pc: 0; property bool then: false; property string err: ""
        property var mics: []; property int step: -1; property var got: []; property string heard: ""; property real loud: 0; property bool ready: false
        function get(on) { if (job) return; then = on; err = ""; pc = 0; let log = ""; job = Sys.stream(["nexos-voice-setup"], t => { log = (log + t).slice(-600); const m = t.match(/P (\d+)/g); if (m) np.pc = parseInt(m[m.length - 1].slice(2)) }, c => { np.job = null; np.have = Sys.exists(Sys.home + "/.local/share/nexos/voice/done"); if (np.have) { if (np.then) Config.set("nesuHey", true); Sys.run(["nexos", "msg", "nesu", "check"]) } else if (c) np.err = log.replace(/P \d+\s*/g, "").trim().split("\n").pop() || "That didn't work. Please try again." }) }
        function loadMics() { Sys.run(["pactl", "-f", "json", "list", "sources"], (c, o) => { try { np.mics = JSON.parse(o).filter(s => !/\.monitor$/.test(s.name)).map(s => [s.name, s.description || s.name]) } catch (e) { np.mics = [] } }) }
        Component.onCompleted: loadMics(); Timer { interval: 4000; repeat: true; running: true; onTriggered: np.loadMics() }
        Component.onDestruction: { if (np.job) Sys.stopStream(np.job); np.stopTeach() }
        // Learning how you say the name: it is spelled out by the recognizer three times, and those spellings count too
        Voice { id: tv; onEvent: e => { if (np.step < 0) return; if (e.e === "ready") { np.ready = true; tv.send("teach") } else if (e.e === "level") np.loud = e.v; else if (e.e === "taught") { np.loud = 0; const t = e.t || ""; if (t.replace(/ /g, "").length < 4 || t.split(" ").length > 5) { np.heard = "I didn't catch that. Once more?"; again.restart(); return } np.heard = ""; np.got = np.got.concat([t]); np.step++; if (np.step >= 3) np.learned(); else again.restart() } else if (e.e === "silence") { np.heard = e.dead ? (Sys.env("NEXOS_VM") === "oracle" ? "Only silence. In VirtualBox, open Devices › Audio and tick Audio Input." : "Only silence. Is the microphone on?") : "I didn't hear anything."; again.restart() } else if (e.e === "error" || e.e === "gone") { np.heard = e.t === "microphone" ? "There's no microphone." : "That didn't start."; np.step = -1; Sys.run(["nexos", "msg", "nesu", "resume"]) } } }
        Timer { id: again; interval: 900; onTriggered: if (np.step >= 0) tv.send("teach") }
        function teach() { step = 0; got = []; heard = ""; ready = false; Sys.run(["nexos", "msg", "nesu", "pause"]); tv.start({ source: Config.nesuMic || "" }) }
        function stopTeach() { if (step < 0 && !tv.running) return; step = -1; again.stop(); tv.stop(); Sys.run(["nexos", "msg", "nesu", "resume"]) }
        function learned() { const plain = /^(?:hey|hello|hi|hey you|thank you|okay|yes|no|hey there|how are you|what|never mind)$/, l = (Config.nesuOwn || []).slice(); for (const t of got) if (!plain.test(t) && l.indexOf(t) < 0) l.push(t); Config.set("nesuOwn", l.slice(-8)); stopTeach(); heard = "Done. I'll know it's you." }
        RowLayout { spacing: 18; Layout.fillWidth: true; Orb { s: 84; mood: np.step >= 0 ? "listening" : "idle"; level: np.loud; Layout.preferredWidth: 84; Layout.preferredHeight: 84 }
            ColumnLayout { spacing: 3; Txt { text: "Nesu"; font.pixelSize: 22; font.weight: Font.Bold } Txt { Layout.fillWidth: true; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.2; color: Theme.sub; text: "Opens apps, changes settings, sets timers and reminders, answers questions, and calls and texts for you. Click its icon in the menu bar or press Super N." } }
            Toggle { on: Config.nesu !== false; onToggled: v => Config.set("nesu", v) } }
        Card { visible: Config.nesu !== false
            Row_ { text: "“Hey Nesu”"; sub: np.have ? "Say it any time and start talking. Uses about 300 MB of memory while it's on." : "Say it any time and start talking. This gets Nesu's voice first, about 135 MB."; last: !np.job && !np.err; Toggle { on: np.have ? Config.nesuHey === true : np.job !== null && np.then; onToggled: v => { if (np.have) Config.set("nesuHey", v); else if (v) np.get(true) } } }
            Row_ { visible: np.job !== null; text: "Getting the voice"; sub: np.pc < 97 ? np.pc + "%" : "Unpacking…"; last: true; Bar { width: 220; value: np.pc / 100; anchors.verticalCenter: parent.verticalCenter } Btn { text: "Stop"; onClicked: { Sys.stopStream(np.job); np.job = null } } }
            Row_ { visible: np.err !== ""; icon: "info"; tint: Theme.warn; text: "The voice isn't here yet"; sub: np.err; last: true; Btn { text: "Try again"; onClicked: np.get(np.then) } } }
        Card { visible: Config.nesu !== false && np.mics.length === 0; Row_ { icon: "mic"; tint: Theme.warn; text: "No microphone found"; last: true; sub: Sys.env("NEXOS_VM") === "oracle" ? "Nexos is running in VirtualBox. In the VirtualBox window, open Devices › Audio and tick Audio Input." : "Plug one in, or connect headphones that have one." } }
        Card { visible: Config.nesu !== false && !np.have && np.job === null; Row_ { text: "Talk by clicking"; sub: "Nesu answers when you click its icon, but doesn't listen for its name"; last: true; Btn { text: "Get the voice"; onClicked: np.get(false) } } }
        Card { visible: Config.nesu !== false && np.have
            Row_ { text: "Microphone"; Picker { width: 240; options: [["", "Automatic"]].concat(np.mics); value: Config.nesuMic || ""; onPicked: v => Config.set("nesuMic", v) } }
            Row_ { text: np.step < 0 ? "Teach Nesu your voice" : !np.ready ? "Getting ready…" : "Say “Hey Nesu”"; sub: np.heard || (np.step < 0 ? "If it often misses its name, say it three times here" : ""); Row { visible: np.step >= 0; spacing: 6; anchors.verticalCenter: parent.verticalCenter; Repeater { model: 3; Rectangle { required property int index; width: 9; height: 9; radius: 4.5; anchors.verticalCenter: parent.verticalCenter; color: index < np.step ? Theme.good : Theme.press } } } Btn { visible: np.step < 0 && (Config.nesuOwn || []).length > 0; flat: true; text: "Forget"; onClicked: { Config.set("nesuOwn", []); np.heard = "" } } Btn { text: np.step < 0 ? "Start" : "Stop"; enabled: np.mics.length > 0; onClicked: np.step < 0 ? np.teach() : np.stopTeach() } }
            Sw { text: "Speak answers"; sub: "When you talk to it. If you type, it answers in writing."; key: "nesuSpeak" }
            Pk { text: "Talking speed"; key: "nesuSpeed"; options: [[0.85, "Slow"], [1, "Normal"], [1.2, "Fast"], [1.4, "Very fast"]]; last: true } }
        Card { visible: Config.nesu !== false
            Row_ { text: "Your city"; sub: "For the weather. Empty means the city of your time zone."; Field { width: 220; text: Config.nesuCity || ""; placeholderText: "Automatic"; maximumLength: 60; onEditingFinished: Config.set("nesuCity", text.trim()) } }
            Pk { text: "Temperature"; key: "nesuUnits"; options: [["auto", "Automatic"], ["F", "Fahrenheit"], ["C", "Celsius"]] }
            Sw { text: "Icon in the menu bar"; key: "barNesu"; last: true } }
        Card { visible: np.have && np.job === null; Row_ { text: "Nesu's voice"; sub: "Takes 176 MB of space. You can get it again any time."; last: true; Btn { text: "Remove"; onClicked: { Config.set("nesuHey", false); Sys.run(["nexos", "msg", "nesu", "pause"], () => Sys.run(["nexos-voice-setup", "remove"], () => { np.have = false; Sys.run(["nexos", "msg", "nesu", "resume"]) })) } } } }
        Hint { text: "What you say is turned into text on this computer. The sound is never saved and never leaves it. Only questions for the web, the weather and the Store go out, as text. While “Hey Nesu” is on, a dot shows on its icon, and it stops listening when the screen is locked." }
        Hint { text: "Speech: NVIDIA Parakeet (CC BY 4.0), sherpa-onnx, Silero. Voice: Piper “Kristin”, eSpeak NG. Weather: Open-Meteo.com. Facts: Wikipedia." }
    } }
    Component { id: pPhone; Page { id: pp_
        readonly property var st: ph.state; readonly property bool linked: ph.linked; readonly property var wi: st.wifi || ({}); readonly property var bt: st.bt || ({}); property bool more: false; property bool hasBt: true; property bool nat: false; property var near: []; property string pairing: ""
        readonly property bool looking: !linked || more
        Phone { id: ph; on: true; Component.onCompleted: { Config.set("phone", true); ph.send({ c: "scan", on: !pp_.linked }) } onChanged: if (pp_.looking !== pp_.sent) { pp_.sent = pp_.looking; ph.send({ c: "scan", on: pp_.looking }) } } property bool sent: true
        onMoreChanged: { sent = looking; ph.send({ c: "scan", on: looking }) }
        Component.onDestruction: { ph.send({ c: "scan", on: false }); if (pp_.st.e && !pp_.linked) Config.set("phone", false) }
        Component.onCompleted: Sys.run(["sh", "-c", "ls /sys/class/bluetooth 2>/dev/null | grep -q . && echo bt; ip -4 addr | grep -q 'inet 10\\.0\\.2\\.' && systemd-detect-virt -q && echo nat"], (c, o) => { pp_.hasBt = /bt/.test(o); pp_.nat = /nat/.test(o) })
        component Step: RowLayout { property string n; property string t; property bool ok: false; spacing: 12; Layout.fillWidth: true; Layout.leftMargin: 14; Layout.rightMargin: 14; Rectangle { Layout.alignment: Qt.AlignTop; width: 24; height: 24; radius: 12; color: parent.ok ? Theme.good : Theme.a(Theme.accent, .15); Txt { visible: !parent.parent.ok; anchors.centerIn: parent; text: parent.parent.n; font.weight: Font.Bold; font.pixelSize: 12; color: Theme.accent } Sym { visible: parent.parent.ok; anchors.centerIn: parent; name: "check"; s: 13; color: "#FFFFFF" } } Txt { Layout.fillWidth: true; text: parent.t; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.2 } }
        // ---- linked
        Card { visible: pp_.linked && pp_.wi.on === true; Row_ { icon: "phone"; tint: pp_.wi.here ? Theme.good : "#8A93A5"; text: pp_.wi.name || "Your phone"; sub: pp_.wi.here ? "Connected over Wi-Fi" + (pp_.st.battery >= 0 ? ", battery at " + pp_.st.battery + "%" : "") : "Linked, but not reachable right now. Both need to be on the same Wi-Fi, with KDE Connect open on the phone." ; last: !pp_.wi.trouble; Btn { text: "Unlink"; onClicked: ph.send({ c: "unlink", kind: "wifi" }) } } Row_ { visible: !!pp_.wi.trouble; icon: "info"; tint: Theme.warn; text: pp_.wi.trouble || ""; last: true } }
        Card { visible: pp_.linked && pp_.bt.on === true; Row_ { icon: "bluetooth"; tint: pp_.bt.here ? Theme.good : "#8A93A5"; text: pp_.bt.name || "Your phone"; sub: pp_.bt.here ? "Connected over Bluetooth" + (pp_.bt.calls ? ", calls work here" : "") + (pp_.bt.texts ? ", texts work" : "") : "Linked, but not nearby. Turn on Bluetooth on the phone."; last: !pp_.bt.trouble; Btn { text: "Unlink"; onClicked: ph.send({ c: "unlink", kind: "bt" }) } } Row_ { visible: !!pp_.bt.trouble; icon: "info"; tint: Theme.warn; text: "Texts aren't there yet"; sub: pp_.bt.trouble || ""; last: true } }
        Card { visible: pp_.wi.here === true && (ph.threads.length === 0 || ph.contacts.length === 0); Item { height: 12 } Txt { Layout.leftMargin: 14; text: "One more thing on your phone"; font.weight: Font.DemiBold } Item { height: 6 }
            Step { n: "1"; t: "Open KDE Connect and tap this computer." } Item { height: 8 } Step { n: "2"; ok: ph.threads.length > 0; t: "Under “Some plugins need permissions to work”, tap Send SMS and allow it." } Item { height: 8 } Step { n: "3"; ok: ph.contacts.length > 0; t: "Do the same for Contacts Synchronizer, so names show up, and Telephony notifier, to see who's calling." } Item { height: 10 } Btn { Layout.leftMargin: 14; text: "I did that"; onClicked: ph.send({ c: "refresh" }) } Item { height: 12 } }
        Card { visible: pp_.linked; Row_ { text: "Texts"; sub: ph.texts ? "Sent from your number, by your phone" : "Not connected right now"; Sym { visible: ph.texts; name: "check"; color: Theme.good; s: 16 } } Row_ { text: "Calls"; sub: ph.calls === "bt" ? "You talk through this computer's microphone and speakers" : ph.calls === "dial" ? "Start them here, talk on the phone. To talk through this computer, link the phone over Bluetooth too." : "Not connected right now"; Sym { visible: ph.calls !== ""; name: "check"; color: Theme.good; s: 16 } }
            Sw { text: "Show new texts and missed calls"; key: "phoneAlerts" } Row_ { text: "Open Phone"; link: true; last: true; onClicked: Sys.spawn(["nexos", "phone"]) } }
        Card { visible: pp_.linked && !(pp_.wi.on && pp_.bt.on); Row_ { text: pp_.more ? "Hide" : pp_.wi.on ? "Also link it over Bluetooth" : "Also link it over Wi-Fi"; sub: pp_.wi.on ? "To talk through this computer" : "For Android. Texts arrive faster and show older messages."; link: true; last: true; onClicked: pp_.more = !pp_.more } }
        // ---- linking
        Txt { visible: !pp_.linked; Layout.fillWidth: true; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.25; font.pixelSize: 14; text: "Link your phone, and you can call and text from this computer with your own number. It's free: everything goes through your phone, so it has to be on and nearby." }
        Head { visible: pp_.looking && !pp_.wi.on; text: "Android, over Wi-Fi" }
        Card { visible: pp_.looking && !pp_.wi.on; Item { height: 14 }
            Step { n: "1"; t: "On your phone, install the free app “KDE Connect” from Google Play or F-Droid." } Item { height: 10 } Step { n: "2"; t: "Open it. The phone and this computer have to be on the same Wi-Fi or network." } Item { height: 10 } Step { n: "3"; t: "Your phone shows up below. Press Link, then Accept on the phone." } Item { height: 12 }
            Repeater { model: (pp_.st.seen || []).filter(x => x.kind === "wifi"); Row_ { id: sd; required property var modelData; icon: "phone"; tint: Theme.accent; text: modelData.name; sub: modelData.ask === 1 ? "Now tap Accept on the phone. It should show the code " + modelData.key + "." : modelData.ask === 2 ? "Wants to link. Is " + modelData.key + " the code on your phone?" : "Ready to link"
                Spinner { visible: sd.modelData.ask === 1; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } Btn { visible: sd.modelData.ask === 2; text: "No"; onClicked: ph.send({ c: "refuse", id: sd.modelData.id }) } Btn { visible: sd.modelData.ask !== 1; primary: true; text: sd.modelData.ask === 2 ? "Yes, link" : "Link"; onClicked: ph.send({ c: "pair", id: sd.modelData.id }) } } }
            Row_ { visible: !(pp_.st.seen || []).some(x => x.kind === "wifi"); text: "Looking for your phone…"; sub: pp_.wi.trouble || ""; Spinner { width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } }
            Row_ { visible: (pp_.st.seen || []).some(x => x.kind === "wifi") && !!pp_.wi.trouble; icon: "info"; tint: Theme.warn; text: pp_.wi.trouble || "" }
            Row_ { text: "Doesn't show up?"; sub: "Type the phone's address. On the phone it's in the Wi-Fi settings, under your network's details, and looks like 192.168.1.23."; last: true; Field { id: ad; width: 130; placeholderText: "192.168.1.23"; maximumLength: 15; onAccepted: ph.send({ c: "address", ip: text }) } Btn { text: "Try"; enabled: ad.text.trim() !== ""; onClicked: ph.send({ c: "address", ip: ad.text }) } } }
        Card { visible: pp_.looking && !pp_.wi.on && pp_.nat; Row_ { icon: "info"; tint: Theme.warn; last: true; text: "Nexos is running in a virtual machine"; sub: "Its own little network hides it from your phone. In VirtualBox, open Devices › Network › Network Settings and change “Attached to” to Bridged Adapter. Or type the phone's address above." } }
        Head { visible: pp_.looking && !pp_.bt.on; text: "iPhone or Android, over Bluetooth" }
        Card { visible: pp_.looking && !pp_.bt.on && !pp_.hasBt; Row_ { icon: "bluetooth"; tint: "#8A93A5"; text: "This computer has no Bluetooth"; sub: "A USB Bluetooth stick works too."; last: true } }
        Card { visible: pp_.looking && !pp_.bt.on && pp_.hasBt; Item { height: 14 }
            Step { n: "1"; t: "On your phone, open Settings › Bluetooth and leave that screen open." } Item { height: 10 } Step { n: "2"; t: "Pick the phone below and accept on the phone. Allow contacts and messages when it asks." } Item { height: 12 }
            Repeater { model: (pp_.st.seen || []).filter(x => x.kind === "bt"); Row_ { required property var modelData; icon: "phone"; tint: Theme.accent; text: modelData.name; sub: "Paired with this computer"; Btn { primary: true; text: "Link"; onClicked: ph.send({ c: "pair", id: modelData.id }) } } }
            Repeater { model: pp_.near.filter(x => !(pp_.st.seen || []).some(y => y.id === x.mac)); Row_ { id: nd; required property var modelData; text: modelData.name; sub: "Nearby"; Spinner { visible: pp_.pairing === nd.modelData.mac; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } Btn { text: "Pair"; enabled: !pp_.pairing; onClicked: { const m = nd.modelData.mac; pp_.pairing = m; Sys.run(["sh", "-c", "bluetoothctl --agent NoInputNoOutput --timeout 40 pair " + m + "; bluetoothctl trust " + m + "; bluetoothctl --timeout 15 connect " + m + "; bluetoothctl info " + m + " | grep -q 'Paired: yes'"], c => { pp_.pairing = ""; if (!c) tryLink.go(m) }) } } } }
            Row_ { text: "Looking for phones…"; last: true; Spinner { width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } } }
        Timer { id: tryLink; property string mac; property int n: 0; interval: 1500; repeat: true; function go(m) { mac = m; n = 0; start() } onTriggered: { if (++n > 12 || pp_.bt.on) { stop(); return } if ((pp_.st.seen || []).some(x => x.id === mac)) ph.send({ c: "pair", id: mac }) } }
        property var scanner: null
        Timer { interval: 3500; repeat: true; triggeredOnStart: true; running: pp_.looking && !pp_.bt.on && pp_.hasBt; onRunningChanged: { if (running && !pp_.scanner) pp_.scanner = Sys.stream(["sh", "-c", "rfkill unblock bluetooth; bluetoothctl power on >/dev/null; exec bluetoothctl --timeout 600 scan on"], () => {}, () => { pp_.scanner = null }); else if (!running && pp_.scanner) { Sys.stopStream(pp_.scanner); pp_.scanner = null } }
            onTriggered: Sys.run(["sh", "-c", "bluetoothctl devices | while read -r _ m n; do bluetoothctl info $m | grep -q 'Icon: phone' && echo \"$m|$n\"; done"], (c, o) => pp_.near = o.split("\n").filter(x => x).map(l => ({ mac: l.split("|")[0], name: l.split("|").slice(1).join("|") }))) }
        Hint { text: "Messages, contacts and calls travel directly between your phone and this computer, encrypted, and are kept only here in your home folder. Unlinking deletes them." }
    } }
    Component { id: pSound; Page { id: sp
        property var sinks: []; property string def: ""
        function load() { Sys.run(["pactl", "-f", "json", "list", "sinks"], (c, o) => { try { sp.sinks = JSON.parse(o) } catch (e) { sp.sinks = [] } }); Sys.run(["pactl", "get-default-sink"], (c, o) => sp.def = o.trim()) }
        Component.onCompleted: load(); Timer { interval: 4000; repeat: true; running: true; onTriggered: sp.load() }
        Card { Row_ { text: "Volume"; Slide { width: 240; value: Sys.muted ? 0 : Sys.volume / 100; onMoved: v => Sys.setVolume(Math.round(v * 100)); onDone: Sys.sound("volume") } } Row_ { text: "Mute"; last: true; Toggle { on: Sys.muted; onToggled: Sys.toggleMute() } } }
        Head { text: "Play sound through" }
        Card { Repeater { model: sp.sinks; Row_ { required property var modelData; required property int index; text: modelData.description; link: true; arrow: false; last: index === sp.sinks.length - 1; onClicked: Sys.run(["pactl", "set-default-sink", modelData.name], () => sp.load()); Sym { visible: sp.def === modelData.name; name: "check"; s: 15; color: Theme.accent } } } Row_ { visible: sp.sinks.length === 0; text: "No speakers found"; last: true } }
    } }
    Component { id: pKb; Page { id: kp
        readonly property var some: [["us", "English (US)"], ["gb", "English (UK)"], ["es", "Spanish"], ["latam", "Spanish (Latin America)"], ["fr", "French"], ["ca", "French (Canada)"], ["de", "German"], ["it", "Italian"], ["pt", "Portuguese"], ["br", "Portuguese (Brazil)"], ["pl", "Polish"], ["ru", "Russian"], ["ua", "Ukrainian"], ["tr", "Turkish"], ["se", "Swedish"], ["no", "Norwegian"], ["dk", "Danish"], ["fi", "Finnish"], ["nl", "Dutch"], ["cz", "Czech"], ["gr", "Greek"], ["il", "Hebrew"], ["ara", "Arabic"], ["in", "Hindi"], ["jp", "Japanese"], ["kr", "Korean"]]
        readonly property var lays: { const l = (Sys.read("/usr/share/X11/xkb/rules/base.lst").split("! layout\n")[1] || "").split("\n\n")[0].split("\n").map(x => x.match(/^\s+([a-z]{2,8})\s+(.+)$/)).filter(x => x && x[1] !== "custom").map(x => [x[1], (some.find(s => s[0] === x[1]) || [0, x[2]])[1]]); return l.length > 20 ? l.sort((a, b) => a[1] < b[1] ? -1 : 1) : some }
        Card { Row_ { text: "Keyboard layout"; sub: /^(af|am|ara|bd|bg|brai|bt|by|eg|et|ge|gn|gr|il|in|iq|ir|kg|kh|kz|la|lk|ma|mk|mm|mn|mv|np|pk|rs|ru|sy|th|tj|ua)$/.test(Config.kbLayout) ? "Press Alt and Shift together to switch between English and this one" : ""; Picker { width: 200; options: kp.lays; value: Config.kbLayout || "us"; onPicked: v => { Config.set("kbLayout", v); Sys.run(["pkexec", "/usr/libexec/nexos-helper", "keyboard", v]) } } }
            Pk { text: "Key for accents"; sub: "Press it, then a sign and a letter: ' and e make é, ~ and n make ñ, o and c make ©"; key: "composeKey"; options: [["", "None"], ["ralt", "Right Alt"], ["caps", "Caps Lock"], ["menu", "Menu key"], ["rctrl", "Right Ctrl"]]; last: true } }
        Card { Row_ { text: "Try it"; last: true; Field { width: 260; placeholderText: "Type here" } } }
        Head { text: "Letters, signs and copied things" }
        Card { Sw { text: "Remember what I copy"; sub: "Super+V shows it. Things you pin stay, the rest is forgotten when you sign out."; key: "clipHistory" } Row_ { text: "Emoji, letters and signs"; sub: "Super+. opens them wherever you type"; Btn { text: "Open"; onClicked: Sys.run(["nexos", "msg", "emoji"]) } } Row_ { text: "Characters"; sub: "Every letter and sign of every language"; last: true; Btn { text: "Open"; onClicked: Sys.run(["nexos", "msg", "launch\nnexos-characters"]) } } }
    } }
    Component { id: pMouse; Page {
        Card { Row_ { text: "Pointer speed"; Slide { width: 220; value: (Config.pointerSpeed + 1) / 2; onMoved: v => Config.set("pointerSpeed", Math.round((v * 2 - 1) * 20) / 20) } } Sw { text: "Natural scrolling with a mouse"; sub: "The page follows the wheel the other way round"; key: "mouseNatural"; last: true } }
        Head { text: "Touchpad" }
        Card { Sw { text: "Tap to click"; key: "tapToClick" } Sw { text: "Natural scrolling"; key: "naturalScroll"; last: true } }
        Hint { text: "Swipe sideways with three fingers to change desktops. Pinch with three fingers to see all windows." }
    } }
    Component { id: pPeople; People { } }
    Component { id: pUsage; ScreenTime { } }
    Component { id: pGaming; Page { id: gp
        property var pr: null; property bool prWork: false; property string prNote: ""
        function prLook() { Sys.run(["nexos-proton", "state"], (c, o) => { try { gp.pr = JSON.parse(o) } catch (e) {} }) } Component.onCompleted: prLook()
        function prGet() { prWork = true; prNote = "Asking for permission…"; const get = () => Sys.stream(["nexos-proton", "setup"], t => { for (const l of t.split("\n")) { let o; try { o = JSON.parse(l) } catch (e) { continue } if (o.note) gp.prNote = o.note + (o.got > 1e6 ? "  " + Math.round(o.got / 1e6) + " MB" : ""); if (o.error) gp.prNote = o.error } }, c => { gp.prWork = false; if (!c) gp.prNote = ""; gp.prLook() }); if (pr && pr.tool) get(); else Sys.stream(["pkexec", "/usr/libexec/nexos-helper", "proton-install"], t => { const l = t.trim().split("\n").pop(); if (l) gp.prNote = l.slice(0, 70) }, c => { if (c) { gp.prWork = false; if (c === 126 || c === 127) gp.prNote = ""; gp.prLook() } else get() }) }
        Hint { text: "When a game is in front, Game Mode starts by itself: the computer runs at full speed, notifications wait, the screen saver stays away and Nesu stops listening." }
        Card { Sw { text: "Game Mode"; sub: "Starts and ends by itself. Super+G switches it by hand."; key: "gameMode" } Sw { text: "Full speed"; sub: Sys.hasBattery ? "Only while it's plugged in" : ""; key: "gameSpeed" } Sw { text: "No notifications"; sub: "They wait in the list"; key: "gameQuiet"; last: true } }
        Card { Sw { text: "Show frames per second"; sub: "With processor and memory, in a corner of the game"; key: "gameFps"; last: Config.gameFps !== true } Pk { visible: Config.gameFps === true; text: "Corner"; key: "gameFpsAt"; last: true; options: [["TL", "Top left"], ["TR", "Top right"], ["BL", "Bottom left"], ["BR", "Bottom right"]] } }
        Card { Row_ { icon: "game"; tint: "#E44C8A"; text: "Games"; sub: "Everything you can play, in one place"; last: true; Btn { text: "Open"; onClicked: Sys.spawn(["nexos", "games"]) } } }
        Head { text: "Windows games without Steam" }
        Card { Row_ { text: "Proton"; sub: gp.prNote || (!gp.pr ? "" : gp.pr.ready ? gp.pr.version + ", " + (gp.pr.size / 1e9).toFixed(1) + " GB" : gp.pr.ok ? "Runs games made for Windows. About 1 GB to download." : gp.pr.vm ? "Needs a real computer. A virtual machine has no graphics card for games." : "Needs a graphics card with Vulkan 1.3, and Nexos didn't find one."); last: true
            Spinner { visible: gp.prWork; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } Btn { visible: !!gp.pr && !gp.prWork; text: gp.pr && gp.pr.ready ? "Remove" : "Get it"; onClicked: if (gp.pr.ready) { gp.prWork = true; gp.prNote = "Removing…"; Sys.run(["nexos-proton", "remove"], () => { gp.prWork = false; gp.prNote = ""; gp.prLook() }) } else gp.prGet() } } }
        Hint { text: "Then double-click a game's .exe file, press “It's a game”, and it joins your other games. Games with strict cheat protection don't run on Linux." }
        Hint { text: "Something isn't recognized as a game? Open Games, press Add and tick it." } } }
    Component { id: pCorners; Page { id: co
        readonly property var acts: [["none", "Nothing"], ["overview", "Show all windows"], ["desktop", "Show the desktop"], ["launcher", "All apps"], ["search", "Search"], ["control", "Control Center"], ["notes", "Notifications"], ["nesu", "Nesu"], ["note", "New note"], ["shotbar", "Screenshot"], ["clips", "Clipboard history"], ["music", "Play or pause music"], ["mute", "Mute"], ["dark", "Dark mode on or off"], ["focus", "Focus on or off"], ["game", "Game Mode on or off"], ["monitor", "Task Manager"], ["lock", "Lock"], ["saver", "Screen saver"]].concat(Apps.list.map(a => ["app:" + a.id, "Open " + a.name]))
        component Cp: Picker { required property string at; width: 190; options: co.acts; value: Config["corner" + at]; onPicked: x => Config.set("corner" + at, x) }
        Hint { text: "Push the pointer into a corner of the screen for a moment, and something happens." }
        Item { Layout.fillWidth: true; implicitHeight: 250; Cp { at: "TL" } Cp { at: "TR"; anchors.right: parent.right } Cp { at: "BL"; anchors.bottom: parent.bottom } Cp { at: "BR"; anchors.right: parent.right; anchors.bottom: parent.bottom }
            Pic { id: sc_; anchors.centerIn: parent; width: Math.min(270, parent.width - 60); height: 150; radius: 10; source: Theme.wallpaper; Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.width: 3; border.color: Theme.dark ? "#4A4F5C" : "#1B2030" }
                Repeater { model: ["TL", "TR", "BL", "BR"]; Rectangle { required property string modelData; readonly property bool on: (Config["corner" + modelData] || "none") !== "none"; width: 26; height: 26; radius: 13; color: on ? Theme.accent : "#66FFFFFF"; border.width: 2; border.color: "#FFFFFF"; x: modelData[1] === "L" ? -9 : sc_.width - 17; y: modelData[0] === "T" ? -9 : sc_.height - 17 } } } }
        Card { Pk { text: "How fast"; key: "cornerWait"; last: true; options: [[1, "At once"], [320, "After a moment"], [800, "Slowly"]] } }
        Hint { text: "Corners rest while something fills the whole screen." } } }
    Component { id: pPower; Page { id: pp
        property string prof: ""; property bool auto: false
        Component.onCompleted: { Sys.run(["powerprofilesctl", "get"], (c, o) => pp.prof = c ? "" : o.trim()); Sys.run(["grep", "-c", "initial_session", "/etc/greetd/config.toml"], (c, o) => pp.auto = o.trim() !== "0" && c === 0) }
        Card { visible: Sys.hasBattery; Row_ { icon: "battery"; tint: Theme.good; text: "Battery " + Sys.battery + "%"; sub: Sys.charging ? "Plugged in" : "On battery"; last: true } }
        Card { visible: !!pp.prof; Row_ { text: "Power mode"; last: true; Picker { options: [["power-saver", "Save power"], ["balanced", "Balanced"], ["performance", "Full speed"]]; value: pp.prof; onPicked: v => { pp.prof = v; Sys.run(["powerprofilesctl", "set", v]) } } } }
        Card { Row_ { text: "Turn the screen off after"; Picker { options: [[2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [15, "15 minutes"], [30, "30 minutes"], [0, "Never"]]; value: Config.screenOffAfter; onPicked: v => Config.set("screenOffAfter", v) } }
            Row_ { text: "Lock after"; sub: Sys.live ? "Locking is off on the live disc" : ""; Picker { options: [[2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [30, "30 minutes"], [0, "Never"]]; value: Config.lockAfter; onPicked: v => Config.set("lockAfter", v) } }
            Row_ { text: "Sign in automatically"; sub: "Skip the password when the computer starts"; last: true; Toggle { on: pp.auto; enabled: !Sys.live; onToggled: v => Sys.run(["pkexec", "/usr/libexec/nexos-helper", "autologin", v ? "on" : "off"], c => { if (!c) pp.auto = v }) } } }
    } }
    Component { id: pTime; Page { id: tp
        property var zones: []; property string cur: ""
        Component.onCompleted: { Sys.run(["timedatectl", "list-timezones"], (c, o) => tp.zones = o.split("\n").filter(x => x.indexOf("/") > 0).map(z => [z, z.replace(/_/g, " ").replace("/", " / ")])); Sys.run(["timedatectl", "show", "-p", "Timezone", "--value"], (c, o) => tp.cur = o.trim()) }
        Card { Row_ { text: Sys.fmt(Sys.now, "dddd, MMMM d"); sub: Sys.fmt(Sys.now, Config.clock24 ? "HH:mm:ss" : "h:mm:ss AP") } Row_ { text: "Time zone"; last: true; Picker { width: 250; options: tp.zones; value: tp.cur; onPicked: v => Sys.run(["pkexec", "/usr/libexec/nexos-helper", "timezone", v], c => { if (!c) tp.cur = v }) } } }
        Card { Sw { text: "24-hour clock"; key: "clock24"; last: true } }
    } }
    Component { id: pAndroid; Page { id: ap
        property string st: "…"; property string log: ""; property real pct: -1; property bool work: false; property string note: ""; property bool gapps: false
        function load() { Sys.run(["nexos-android", "status"], (c, o) => ap.st = o.trim()) }
        Component.onCompleted: load(); Timer { interval: 5000; repeat: true; running: !ap.work; onTriggered: ap.load() }
        function go(args, label) { ap.work = true; ap.note = label; ap.pct = -1; ap.log = ""; Sys.stream(["nexos-android"].concat(args), t => { ap.log = (ap.log + t).slice(-4000); const l = t.replace(/\r/g, "\n").split("\n").filter(x => x.trim()); for (const x of l) { const m = x.match(/([\d.]+)\s*MB\/([\d.]+)\s*MB/); if (m) { ap.pct = Number(m[1]) / Number(m[2]); ap.note = "Downloading Android: " + Math.round(m[1]) + " of " + Math.round(m[2]) + " MB" } else if (/^\d+(\.\d+)?%$/.test(x.trim())) ap.pct = parseFloat(x) / 100; else if (!/^#|^\s*$/.test(x)) { ap.note = x.trim().slice(0, 160); ap.pct = -1 } } }, c => { ap.work = false; if (c) ap.note = c === 126 ? "Cancelled." : ap.note || "That didn't work."; else ap.note = ""; ap.load() }) }
        RowLayout { spacing: 16; Layout.fillWidth: true; AppIcon { icon: "nexos-android"; s: 72 } ColumnLayout { spacing: 4; Txt { text: ap.st === "running" ? "Android is running" : ap.st === "stopped" ? "Android is ready" : ap.st === "missing" ? "Run Android apps in Nexos" : "Checking…"; font.pixelSize: 18; font.weight: Font.Bold } Txt { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Theme.sub; text: "Android apps open in their own windows, sit in the dock and show up in Apps like everything else." } } }
        Card { visible: ap.st === "missing" && !ap.work
            Row_ { text: "Open Android"; sub: "Recommended. Get apps from F-Droid or from .apk files."; link: true; arrow: false; onClicked: ap.gapps = false; Sym { visible: !ap.gapps; name: "check"; s: 16; color: Theme.accent } }
            Row_ { text: "Android with Google Play"; sub: "Google asks you to register the device on its website before the Play Store works."; link: true; arrow: false; onClicked: ap.gapps = true; Sym { visible: ap.gapps; name: "check"; s: 16; color: Theme.accent } }
            Row_ { text: "Download size: about 1 GB"; sub: "Needs 3.5 GB of free space"; last: true; Btn { primary: true; text: "Set up Android"; onClicked: ap.go(["setup", ap.gapps ? "GAPPS" : "VANILLA"], "Asking for permission…") } } }
        Card { visible: ap.work || !!ap.note; Item { Layout.fillWidth: true; implicitHeight: 66; Txt { x: 14; y: 12; width: parent.width - 28; text: ap.note } Bar { visible: ap.work; x: 14; y: 42; width: parent.width - 28; busy: ap.pct < 0; value: ap.pct } } }
        Card { visible: ap.st === "running" || ap.st === "stopped"
            Row_ { text: "Android"; sub: ap.st === "running" ? "Running. Stop it to free memory." : "Starts by itself when you open an Android app."; Btn { text: ap.st === "running" ? "Stop" : "Start"; enabled: !ap.work; onClicked: ap.go([ap.st === "running" ? "stop" : "start"], ap.st === "running" ? "Stopping…" : "Starting Android…") } }
            Row_ { text: "F-Droid"; sub: "An app store with thousands of free, open Android apps"; Btn { text: "Install"; enabled: !ap.work; onClicked: ap.go(["fdroid"], "Getting F-Droid…") } }
            Row_ { text: "Show the whole Android screen"; Btn { text: "Open"; enabled: !ap.work; onClicked: ap.go(["show"], "Opening…") } }
            Row_ { text: "Remove Android"; sub: "Deletes Android and all its apps and data"; last: true; Btn { text: rm.sure ? "Really remove" : "Remove…"; id: rm; property bool sure: false; danger: sure; enabled: !ap.work; onClicked: { if (!sure) { sure = true; return } sure = false; ap.go(["remove"], "Removing…") } } } }
        Hint { text: "To install an app you downloaded, double-click its .apk file. Apps that were only made for phone (ARM) processors can't run on a PC; most apps on F-Droid work." }
    } }
    Component { id: pWin; Page { id: wp
        property bool have: false; property bool work: false; property string note: ""
        function load() { Sys.run(["which", "wine"], c => wp.have = c === 0) } Component.onCompleted: load()
        RowLayout { spacing: 16; Layout.fillWidth: true; AppIcon { icon: "nexos-windows"; s: 72 } ColumnLayout { spacing: 4; Txt { text: wp.have ? "Windows apps are ready" : "Run Windows apps"; font.pixelSize: 18; font.weight: Font.Bold } Txt { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Theme.sub; text: "Nexos uses Wine to run many .exe and .msi programs. Double-click one to open it." } } }
        Card { Row_ { text: "Wine"; sub: wp.work ? wp.note : wp.have ? "Installed" : "About 350 MB to download"; Btn { primary: !wp.have; enabled: !wp.work; text: wp.have ? "Remove" : "Install"; onClicked: { wp.work = true; wp.note = "Asking for permission…"; Sys.stream(["pkexec", "/usr/libexec/nexos-helper", wp.have ? "wine-remove" : "wine-install"], t => { const l = t.split("\n").filter(x => x.trim()); if (l.length) wp.note = l[l.length - 1].slice(0, 70) }, c => { wp.work = false; wp.load() }) } } Spinner { visible: wp.work; width: 20; height: 20 } }
            Row_ { visible: wp.have; text: "Wine settings"; Btn { text: "Open"; onClicked: Sys.spawn(["nexos-windows", "settings"]) } } Row_ { text: "Steam, Epic and other games"; sub: "Steam runs most Windows games by itself, and usually better than Wine alone."; last: true; Btn { text: "Open Store"; onClicked: Sys.spawn(["nexos", "store", "games"]) } } }
        Hint { text: "Not every Windows program works. Games with strict anti-cheat (like Fortnite and Valorant) block Linux." }
    } }
    Component { id: pUpdate; Page { id: up
        property int n: -1; property bool work: false; property string note: ""; property string err: ""; property string ver: ""; property string news: ""; property bool restart: false
        // Looking needs no password: it only reads which Nexos is the newest on GitHub
        function look() { Sys.run(["nexos-updates", "new"], (c, o) => { up.ver = o.trim(); if (up.ver) Sys.run(["nexos-updates", "notes"], (c2, t) => { up.news = t.trim() }) }) }
        Component.onCompleted: look()
        function check() { up.note = "Checking…"; up.work = true; up.err = ""; up.look(); Sys.run(["pkexec", "/usr/libexec/nexos-helper", "check"], (c, o) => { up.work = false; up.note = ""; if (c) { up.err = c === 126 ? "" : c === 127 ? "Nexos couldn't ask for your password. Sign out and in again, then try once more." : "Couldn't check. Are you online?" } else up.n = parseInt(o.trim().split("\n").pop()) || 0 }) }
        function install() {
            const v = up.ver; up.work = true; up.err = ""; up.note = "Starting…"
            Sys.stream(["sh", "-c", "pkexec /usr/libexec/nexos-helper update || exit; flatpak update --user -y --noninteractive || true"], t => { const l = t.split("\n").filter(x => x.trim()); if (l.length) up.note = l[l.length - 1].slice(0, 80) },
                c => { up.work = false; up.note = ""; if (c) { up.err = c === 126 ? "" : c === 127 ? "Nexos couldn't ask for your password. Sign out and in again, then try once more." : "The update didn't finish. Check your internet and try again."; return } up.n = 0; if (v) { up.ver = ""; up.restart = true } })
        }
        RowLayout { spacing: 16; AppIcon { icon: "nexos"; s: 72 } ColumnLayout { spacing: 4
            Txt { text: up.restart ? "Almost done" : up.ver ? "Nexos " + up.ver + " is ready" : up.n === 0 ? "Nexos is up to date" : up.n > 0 ? up.n + (up.n === 1 ? " update is ready" : " updates are ready") : "Nexos " + Sys.version; font.pixelSize: 18; font.weight: Font.Bold }
            Txt { color: up.err ? Theme.bad : Theme.sub; textFormat: Text.PlainText; text: up.err || up.note || (up.restart ? "Restart to start using the new version." : up.ver ? "You have " + Sys.version + "." : "Security fixes and new versions of the system and your apps"); Layout.maximumWidth: 420 } } }
        RowLayout { spacing: 10
            Btn { visible: up.restart; primary: true; text: "Restart…"; onClicked: Sys.run(["nexos", "msg", "power"]) }
            Btn { visible: !up.restart; text: "Check for updates"; enabled: !up.work; onClicked: up.check() }
            Btn { visible: !up.restart && (up.n > 0 || up.ver !== ""); primary: true; text: "Update now"; enabled: !up.work; onClicked: up.install() }
            Spinner { visible: up.work } }
        Bar { visible: up.work; busy: true; Layout.fillWidth: true }
        ColumnLayout { visible: up.ver !== "" && up.news !== ""; spacing: 8; Layout.fillWidth: true
            Head { text: "What's new in " + up.ver }
            Txt { Layout.fillWidth: true; Layout.leftMargin: 4; textFormat: Text.PlainText; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.3; text: up.news } }
        Undo { busy: up.work }
        Card { Sw { text: "Tell me about new versions"; key: "updateAlerts"; last: true } }
        Hint { text: "New versions of Nexos come from github.com/andpersan/nexos. The rest comes from Debian and Flathub." }
        Hint { visible: Sys.live; text: "You're running from the live disc, so updates are forgotten when you shut down. Install Nexos to keep them." }
    } }
    Component { id: pKeys; Page {
        Repeater { model: [["Everyday", [["Search", "Super Space"], ["All apps", "Super A"], ["Nesu", "Super N"], ["Files", "Super E"], ["Terminal", "Super T"], ["Settings", "Super ,"], ["Game Mode on or off", "Super G"], ["Lock the screen", "Super L"]]], ["Windows", [["Switch window", "Alt Tab"], ["See all windows", "Super Tab"], ["Close", "Super Q"], ["Minimize", "Super M"], ["Full screen", "Super F"], ["Left or right half", "Super ← →"], ["Fill the screen", "Super ↑"], ["Show the desktop", "Super D"], ["Next or previous desktop", "Ctrl Super ← →"], ["Move a window from anywhere", "Super + drag"]]], ["Extras", [["Picture of the screen", "Super Shift 3"], ["Picture of part of the screen", "Super Shift 4"], ["Pictures and videos of the screen", "Super Shift 5"], ["Copy text off the screen", "Super Shift 6"], ["Clipboard history", "Super V"], ["Emoji", "Super ."], ["Zoom in", "Super + scroll"], ["Task Manager", "Ctrl Shift Esc"]]]]
            ColumnLayout { id: kg; required property var modelData; spacing: 8; Layout.fillWidth: true; Head { text: kg.modelData[0]; Layout.bottomMargin: 0 } Card { Repeater { model: kg.modelData[1]; Row_ { required property var modelData; required property int index; implicitHeight: 38; text: modelData[0]; last: index === kg.modelData[1].length - 1; Repeater { model: modelData[1].split(" "); Rectangle { required property string modelData; readonly property bool plain: modelData === "+" || modelData === "drag" || modelData === "scroll"; width: Math.max(24, kt.implicitWidth + 14); height: 23; radius: 6; color: plain ? "transparent" : Theme.field; border.width: plain ? 0 : 1; border.color: Theme.line; Txt { id: kt; anchors.centerIn: parent; text: parent.modelData; font.pixelSize: 12; font.weight: Font.Medium } } } } } } } }
        Hint { text: "Super is the key with the Windows or ⌘ sign." }
    } }
    Component { id: pAbout; Page { id: ab
        property var info: ({})
        function get(k, cmd) { Sys.run(["sh", "-c", cmd], (c, o) => { const i = Object.assign({}, ab.info); i[k] = o.trim(); ab.info = i }) }
        Component.onCompleted: { get("cpu", "grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/(R)//g;s/(TM)//g;s/ CPU//;s/@.*//'"); get("ram", "awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{printf \"%.1f GB, %.1f GB in use\", t/1048576, (t-a)/1048576}' /proc/meminfo"); get("gpu", "nexos probe-gl | sed 's/(.*//'"); get("disk", "df -h --output=avail,size / | tail -1 | awk '{print $1\"B free of \"$2\"B\"}'"); get("kernel", "uname -r"); get("host", "hostname"); get("base", ". /etc/os-release; echo \"Debian $(cat /etc/debian_version)\""); get("up", "uptime -p | sed 's/up //'") }
        ColumnLayout { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 8; spacing: 8; Logo { aurora: true; width: 104; height: 104; Layout.alignment: Qt.AlignHCenter; NumberAnimation on draw { from: 0; to: 1; duration: Theme.t(1100); easing.type: Easing.InOutCubic } } Txt { Layout.alignment: Qt.AlignHCenter; text: "Nexos"; font.pixelSize: 28; font.weight: Font.Bold } Txt { Layout.alignment: Qt.AlignHCenter; text: "Version " + Sys.version + (Sys.live ? ", live disc" : ""); color: Theme.sub } }
        Card { Repeater { model: [["Name", "host"], ["Processor", "cpu"], ["Memory", "ram"], ["Graphics", "gpu"], ["Storage", "disk"], ["Built on", "base"], ["Linux kernel", "kernel"], ["Running for", "up"]]; Row_ { required property var modelData; required property int index; implicitHeight: 38; text: modelData[0]; last: index === 7; Txt { text: ab.info[modelData[1]] || "…"; color: Theme.sub; width: Math.min(implicitWidth, 360) } } } }
        RowLayout { Layout.alignment: Qt.AlignHCenter; spacing: 10; Btn { text: "Welcome tour"; onClicked: Sys.spawn(["nexos", "welcome"]) } Btn { text: "Reset all settings"; onClicked: Config.reset() } }
    } }
}
