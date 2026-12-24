import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import "../common"
AppWindow {
    id: win
    width: 900; height: 640; minimumWidth: 720; minimumHeight: 460; title: "Settings"
    property string page: Args[0] || "look"
    readonly property var pages: [["network", "Network", "wifi", "#2F7DF6"], ["bluetooth", "Bluetooth", "bluetooth", "#2F7DF6"], [],
        ["look", "Appearance", "palette", "#7A5CF5"], ["wallpaper", "Wallpaper", "image", "#12A98A"], ["dock", "Dock & Menu Bar", "dock", "#3B4358"], ["motion", "Animations", "sparkle", "#E44C8A"], ["display", "Displays", "display", "#2F7DF6"], [],
        ["android", "Android Apps", "phone", "#22A565"], ["windows", "Windows Apps", "window", "#3D63E0"], [],
        ["sound", "Sound", "volume", "#EB4D4B"], ["keyboard", "Keyboard", "keyboard", "#667085"], ["mouse", "Mouse & Touchpad", "mouse", "#667085"], ["power", "Power & Lock", "battery", "#22B573"], ["time", "Date & Time", "clock", "#EF9A1D"], [],
        ["update", "Updates", "update", "#667085"], ["shortcuts", "Shortcuts", "book", "#12A98A"], ["about", "About", "info", "#667085"]]
    Connections { target: Sys; function onMessage(t) { if (win.pages.some(p => p[0] === t)) { win.page = t; win.raise(); win.requestActivate() } } }
    Rectangle { id: side; width: 218; height: parent.height; color: Theme.side; Behavior on color { ColorAnimation { duration: 200 } }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }
        MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }
        Flickable { y: 48; width: parent.width; height: parent.height - 48; contentHeight: sc.height + 12; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: sc; x: 10; width: parent.width - 20; spacing: 1
                Repeater { model: win.pages
                    Item { id: si; required property var modelData; width: sc.width; height: modelData.length ? 31 : 11
                        Rectangle { visible: si.modelData.length > 0; anchors.fill: parent; radius: 8; color: win.page === si.modelData[0] ? Theme.accent : sm.containsMouse ? Theme.hover : "transparent"
                            Rectangle { x: 7; width: 21; height: 21; radius: 6; anchors.verticalCenter: parent.verticalCenter; color: si.modelData[3] || "transparent"; Sym { anchors.centerIn: parent; name: si.modelData[2] || ""; s: 14; color: "#FFFFFF" } }
                            Txt { x: 37; height: parent.height; text: si.modelData[1] || ""; font.weight: Font.Medium; color: win.page === si.modelData[0] ? "#FFFFFF" : Theme.text }
                            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: win.page = si.modelData[0] } } } } } } }
    Txt { x: side.width + 26; y: 14; height: 26; font.pixelSize: 19; font.weight: Font.Bold; text: { for (const p of win.pages) if (p[0] === win.page) return p[1]; return "" } }
    Loader { id: ld; x: side.width; y: 48; width: parent.width - x; height: parent.height - y; sourceComponent: ({ network: pNet, bluetooth: pBt, look: pLook, wallpaper: pWall, dock: pDock, motion: pMotion, display: pDisp, android: pAndroid, windows: pWin, sound: pSound, keyboard: pKb, mouse: pMouse, power: pPower, time: pTime, update: pUpdate, shortcuts: pKeys, about: pAbout })[win.page] || pLook
        onLoaded: { fadeIn.restart() } NumberAnimation { id: fadeIn; target: ld; property: "opacity"; from: 0; to: 1; duration: Theme.t(180) } }
    component Page: Scroll { id: pg; pad: 24; default property alias kids: cl.data; ColumnLayout { id: cl; width: parent.width; spacing: 16 } }
    component Hint: Txt { Layout.fillWidth: true; Layout.leftMargin: 4; color: Theme.sub; font.pixelSize: 12; wrapMode: Text.WordWrap; elide: Text.ElideNone }
    component Head: Txt { Layout.leftMargin: 4; Layout.bottomMargin: -8; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12 }
    component Sw: Row_ { id: sw; property string key; Toggle { on: Config[sw.key] === true; onToggled: v => Config.set(sw.key, v) } }

    Component { id: pLook; Page {
        RowLayout { spacing: 16; Layout.fillWidth: true
            Repeater { model: [["Light", false], ["Dark", true]]
                Item { id: lk; required property var modelData; Layout.fillWidth: true; implicitHeight: 142
                    Rectangle { width: parent.width; height: 112; radius: 14; color: "transparent"; border.width: Theme.dark === lk.modelData[1] ? 3 : 1; border.color: Theme.dark === lk.modelData[1] ? Theme.accent : Theme.line
                        Pic { anchors.fill: parent; anchors.margins: Theme.dark === lk.modelData[1] ? 5 : 0; radius: Theme.dark === lk.modelData[1] ? 9 : 14; source: "file://" + (lk.modelData[1] ? Config.wallpaperDark : Config.wallpaper) }
                        Rectangle { x: parent.width * .2; y: 26; width: parent.width * .6; height: 62; radius: 7; color: lk.modelData[1] ? "#262A35" : "#FFFFFF"; Row { x: 7; y: 7; spacing: 4; Repeater { model: ["#FF665C", "#FFBD38", "#33C961"]; Rectangle { required property string modelData; width: 6; height: 6; radius: 3; color: modelData } } } Rectangle { x: 10; y: 24; width: parent.width - 60; height: 5; radius: 2.5; color: lk.modelData[1] ? "#4C5366" : "#D5DBE6" } Rectangle { x: 10; y: 36; width: parent.width - 90; height: 5; radius: 2.5; color: lk.modelData[1] ? "#3E4454" : "#E4E8F0" } } }
                    Txt { y: 119; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: lk.modelData[0]; font.weight: Theme.dark === lk.modelData[1] ? Font.DemiBold : Font.Normal }
                    MouseArea { anchors.fill: parent; onClicked: Config.set("dark", lk.modelData[1]) } } } }
        Card { Row_ { text: "Accent color"; last: true; Repeater { model: Theme.accents; Rectangle { required property var modelData; width: 22; height: 22; radius: 11; color: modelData[1]; border.width: 1; border.color: "#22000000"; Rectangle { visible: String(Config.accent).toLowerCase() === parent.modelData[1].toLowerCase(); width: 8; height: 8; radius: 4; anchors.centerIn: parent; color: "#FFFFFF" } MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: Config.set("accent", modelData[1]) } } } } }
        Card { Sw { text: "Frosted glass"; sub: "Blur what's behind the dock, menus and panels"; key: "glass" }
            Row_ { text: "Light graphics"; sub: "Turns off blur and shadows to save power on slow computers"; last: !Config.liteAuto; Toggle { on: Config.lite; onToggled: v => { Config.set("liteAuto", false); Config.set("lite", v) } } }
            Row_ { visible: !!Config.liteAuto; text: "Chosen automatically"; sub: Sys.env("NEXOS_SOFT") === "1" ? "This computer has no 3D graphics Nexos can use, so light graphics is on." : "Your graphics card is fast enough for every effect."; last: true } }
        Card { Sw { text: "Night light"; sub: "Warmer colors that are easier on your eyes in the evening"; key: "nightLight" } Sw { text: "Interface sounds"; key: "uiSounds"; last: true } }
    } }
    Component { id: pWall; Page {
        Card { Sw { text: "Match light and dark"; sub: "Use a different wallpaper in dark mode"; key: "wallpaperAuto"; last: true } }
        GridLayout { Layout.fillWidth: true; columns: Math.max(2, Math.floor(width / 205)); columnSpacing: 14; rowSpacing: 14
            Repeater { model: Sys.files("/usr/share/backgrounds/nexos", ["*.jpg", "*.png"]).concat(Sys.files(Sys.home + "/Pictures/Wallpapers", ["*.jpg", "*.jpeg", "*.png", "*.webp"]))
                Item { id: wi; required property var modelData; Layout.fillWidth: true; implicitHeight: 138; readonly property string key: Theme.dark && Config.wallpaperAuto ? "wallpaperDark" : "wallpaper"; readonly property bool on: Config[key] === modelData.path
                    Rectangle { width: parent.width; height: 112; radius: 13; color: "transparent"; border.width: wi.on ? 3 : 0; border.color: Theme.accent; Pic { anchors.fill: parent; anchors.margins: wi.on ? 5 : 0; radius: wi.on ? 9 : 13; source: "file://" + wi.modelData.path } }
                    Txt { y: 117; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: wi.modelData.name } MouseArea { anchors.fill: parent; onClicked: Config.set(wi.key, wi.modelData.path) } } } }
        Hint { text: "Want your own? Put pictures in Pictures › Wallpapers and they show up here." }
        Btn { text: "Open that folder"; icon: "folder"; onClicked: Sys.run(["sh", "-c", "mkdir -p \"$HOME/Pictures/Wallpapers\" && xdg-open \"$HOME/Pictures/Wallpapers\""]) }
    } }
    Component { id: pDock; Page {
        Card { Row_ { text: "Size"; Slide { width: 220; value: (Config.dockSize - 36) / 44; onMoved: v => Config.set("dockSize", Math.round(36 + v * 44)) } } Sw { text: "Magnify"; sub: "Icons grow as the pointer passes over them"; key: "dockMagnify" }
            Row_ { text: "How much"; visible: Config.dockMagnify; Slide { width: 220; value: (Config.dockZoom - 1.15) / 1.0; onMoved: v => Config.set("dockZoom", Math.round((1.15 + v) * 20) / 20) } } Sw { text: "Hide automatically"; key: "dockAutohide" } Sw { text: "Click an open app to minimize it"; key: "clickMinimize"; last: true } }
        Hint { text: "Drag icons to rearrange them. Drag one up and off the dock to remove it. Right-click any app to keep it in the dock." }
        Head { text: "Menu bar" }
        Card { Sw { text: "Show the date"; key: "clockDate" } Sw { text: "24-hour clock"; key: "clock24" } Sw { text: "Show seconds"; key: "clockSeconds" } Sw { text: "Battery percentage"; key: "batteryPercent"; last: true } }
    } }
    Component { id: pMotion; Page {
        Card { Row_ { text: "Opening a window"; Picker { options: [["pop", "Pop"], ["zoom", "Zoom"], ["fade", "Fade"], ["fire", "Sparks"], ["none", "None"]]; value: Config.animOpen; onPicked: v => Config.set("animOpen", v) } }
            Row_ { text: "Closing a window"; Picker { options: [["pop", "Pop"], ["zoom", "Zoom"], ["fade", "Fade"], ["fire", "Burn away"], ["none", "None"]]; value: Config.animClose; onPicked: v => Config.set("animClose", v) } }
            Row_ { text: "Minimizing"; last: true; Picker { options: [["genie", "Genie"], ["zoom", "Shrink"], ["none", "None"]]; value: Config.animMinimize; onPicked: v => Config.set("animMinimize", v) } } }
        Card { Row_ { text: "Speed"; sub: Config.animSpeed < .8 ? "Slow and showy" : Config.animSpeed > 1.3 ? "Quick" : "Normal"; Slide { width: 220; value: (Config.animSpeed - .4) / 1.8; onMoved: v => Config.set("animSpeed", Math.round((.4 + v * 1.8) * 20) / 20) } }
            Sw { text: "Wobbly windows"; sub: Config.lite ? "Needs 3D graphics, so it's off on this computer" : "Windows bend like jelly when you drag them"; key: "wobbly"; last: true } }
        Card { Sw { text: "Startup animation"; key: "startupAnimation" } Sw { text: "Startup sound"; key: "startupSound" } Row_ { text: "See it again"; last: true; Btn { text: "Play"; icon: "play"; onClicked: Sys.spawn(["nexos", "msg", "intro"]) } } }
        Card { Sw { text: "Reduce motion"; sub: "Turns almost every animation off"; key: "reduceMotion"; last: true } }
    } }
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
    Component { id: pSound; Page { id: sp
        property var sinks: []; property string def: ""
        function load() { Sys.run(["pactl", "-f", "json", "list", "sinks"], (c, o) => { try { sp.sinks = JSON.parse(o) } catch (e) { sp.sinks = [] } }); Sys.run(["pactl", "get-default-sink"], (c, o) => sp.def = o.trim()) }
        Component.onCompleted: load(); Timer { interval: 4000; repeat: true; running: true; onTriggered: sp.load() }
        Card { Row_ { text: "Volume"; Slide { width: 240; value: Sys.muted ? 0 : Sys.volume / 100; onMoved: v => Sys.setVolume(Math.round(v * 100)); onDone: Sys.sound("volume") } } Row_ { text: "Mute"; last: true; Toggle { on: Sys.muted; onToggled: Sys.toggleMute() } } }
        Head { text: "Play sound through" }
        Card { Repeater { model: sp.sinks; Row_ { required property var modelData; required property int index; text: modelData.description; link: true; arrow: false; last: index === sp.sinks.length - 1; onClicked: Sys.run(["pactl", "set-default-sink", modelData.name], () => sp.load()); Sym { visible: sp.def === modelData.name; name: "check"; s: 15; color: Theme.accent } } } Row_ { visible: sp.sinks.length === 0; text: "No speakers found"; last: true } }
    } }
    Component { id: pKb; Page { id: kp
        readonly property var lays: [["us", "English (US)"], ["gb", "English (UK)"], ["es", "Spanish"], ["latam", "Spanish (Latin America)"], ["fr", "French"], ["ca", "French (Canada)"], ["de", "German"], ["it", "Italian"], ["pt", "Portuguese"], ["br", "Portuguese (Brazil)"], ["pl", "Polish"], ["ru", "Russian"], ["ua", "Ukrainian"], ["tr", "Turkish"], ["se", "Swedish"], ["no", "Norwegian"], ["dk", "Danish"], ["fi", "Finnish"], ["nl", "Dutch"], ["cz", "Czech"], ["gr", "Greek"], ["il", "Hebrew"], ["ara", "Arabic"], ["in", "Hindi"], ["jp", "Japanese"], ["kr", "Korean"]]
        Card { Row_ { text: "Keyboard layout"; last: true; Picker { width: 200; options: kp.lays; value: Config.kbLayout || "us"; onPicked: v => { Config.set("kbLayout", v); Sys.run(["pkexec", "/usr/libexec/nexos-helper", "keyboard", v]) } } } }
        Card { Row_ { text: "Try it"; last: true; Field { width: 260; placeholderText: "Type here" } } }
    } }
    Component { id: pMouse; Page {
        Card { Row_ { text: "Pointer speed"; Slide { width: 220; value: (Config.pointerSpeed + 1) / 2; onMoved: v => Config.set("pointerSpeed", Math.round((v * 2 - 1) * 20) / 20) } } Sw { text: "Natural scrolling with a mouse"; sub: "The page follows the wheel the other way round"; key: "mouseNatural"; last: true } }
        Head { text: "Touchpad" }
        Card { Sw { text: "Tap to click"; key: "tapToClick" } Sw { text: "Natural scrolling"; key: "naturalScroll"; last: true } }
        Card { Sw { text: "Hot corner"; sub: "Push the pointer into the top-left corner to see every window"; key: "hotCorner"; last: true } }
        Hint { text: "Swipe sideways with three fingers to change desktops. Pinch with three fingers to see all windows." }
    } }
    Component { id: pPower; Page { id: pp
        property string prof: ""; property bool auto: false
        Component.onCompleted: { Sys.run(["powerprofilesctl", "get"], (c, o) => pp.prof = c ? "" : o.trim()); Sys.run(["grep", "-c", "initial_session", "/etc/greetd/config.toml"], (c, o) => pp.auto = o.trim() !== "0" && c === 0) }
        Card { visible: Sys.hasBattery; Row_ { icon: "battery"; tint: Theme.good; text: "Battery " + Sys.battery + "%"; sub: Sys.charging ? "Plugged in" : "On battery"; last: true } }
        Card { visible: !!pp.prof; Row_ { text: "Power mode"; last: true; Picker { options: [["power-saver", "Save power"], ["balanced", "Balanced"], ["performance", "Full speed"]]; value: pp.prof; onPicked: v => { pp.prof = v; Sys.run(["powerprofilesctl", "set", v]) } } } }
        Card { Row_ { text: "Turn the screen off after"; Picker { options: [[2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [15, "15 minutes"], [30, "30 minutes"], [0, "Never"]]; value: Config.screenOffAfter; onPicked: v => Config.set("screenOffAfter", v) } }
            Row_ { text: "Lock after"; sub: Sys.live ? "Locking is off on the live disc" : "Takes effect next time you sign in"; Picker { options: [[2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [30, "30 minutes"], [0, "Never"]]; value: Config.lockAfter; onPicked: v => Config.set("lockAfter", v) } }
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
        Card { Sw { text: "Tell me about new versions"; key: "updateAlerts"; last: true } }
        Hint { text: "New versions of Nexos come from github.com/andpersan/nexos. The rest comes from Debian and Flathub." }
        Hint { visible: Sys.live; text: "You're running from the live disc, so updates are forgotten when you shut down. Install Nexos to keep them." }
    } }
    Component { id: pKeys; Page {
        Repeater { model: [["Everyday", [["Search", "Super Space"], ["All apps", "Super A"], ["Files", "Super E"], ["Terminal", "Super T"], ["Settings", "Super ,"], ["Lock the screen", "Super L"]]], ["Windows", [["Switch window", "Alt Tab"], ["See all windows", "Super Tab"], ["Close", "Super Q"], ["Minimize", "Super M"], ["Full screen", "Super F"], ["Left or right half", "Super ← →"], ["Fill the screen", "Super ↑"], ["Show the desktop", "Super D"], ["Next or previous desktop", "Ctrl Super ← →"], ["Move a window from anywhere", "Super + drag"]]], ["Extras", [["Picture of the screen", "Super Shift 3"], ["Picture of part of the screen", "Super Shift 4"], ["Zoom in", "Super + scroll"], ["Stop a stuck app", "Super Alt Esc"]]]]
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
