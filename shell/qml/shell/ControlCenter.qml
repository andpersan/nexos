import QtQuick
import QtQuick.Layouts
import "../common"
Glass {
    id: c
    property var shell
    property bool on: false
    property var media: null
    property bool bt: false
    property bool android: false
    width: 332; height: g.implicitHeight + 24; radius: 22
    opacity: on ? 1 : 0; scale: on ? 1 : .94; transformOrigin: Item.TopRight
    Behavior on opacity { NumberAnimation { duration: Theme.t(150) } }
    Behavior on scale { NumberAnimation { duration: Theme.t(230); easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
    function refresh() {
        Sys.run(["bluetoothctl", "show"], (r, o) => c.bt = o.indexOf("Powered: yes") >= 0)
        Sys.run(["waydroid", "status"], (r, o) => c.android = /Session:\s*RUNNING/.test(o))
        Sys.run(["playerctl", "metadata", "--format", "{{status}}\n{{title}}\n{{artist}}\n{{mpris:artUrl}}"], (r, o) => { const l = o.split("\n"); c.media = r === 0 && l[1] ? { play: l[0] === "Playing", title: l[1], artist: l[2], art: l[3] } : null })
    }
    onOnChanged: if (on) refresh()
    Timer { interval: 2500; repeat: true; running: c.on; onTriggered: c.refresh() }
    MouseArea { anchors.fill: parent }
    component Tile: Rectangle { radius: 15; color: Theme.tile; border.width: 1; border.color: Theme.dark ? "#14FFFFFF" : "#14000000" }
    component Knob: Item { id: k; property string sym; property string t; property string s; property bool on: false; signal hit(); signal more(); Layout.fillWidth: true; implicitHeight: 40
        Rectangle { id: kc; width: 34; height: 34; radius: 17; anchors.verticalCenter: parent.verticalCenter; color: k.on ? Theme.accent : (Theme.dark ? "#3DFFFFFF" : "#1F000000"); Behavior on color { ColorAnimation { duration: 150 } } scale: km.pressed ? .9 : 1; Behavior on scale { NumberAnimation { duration: 100 } }
            Sym { anchors.centerIn: parent; name: k.sym; s: 18; color: k.on ? "#FFFFFF" : Theme.text } MouseArea { id: km; anchors.fill: parent; onClicked: k.hit() } }
        Column { anchors.left: kc.right; anchors.leftMargin: 9; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; Txt { width: parent.width; text: k.t; font.weight: Font.DemiBold; font.pixelSize: 13 } Txt { width: parent.width; visible: k.s; text: k.s; font.pixelSize: 11; color: Theme.sub } }
        MouseArea { anchors.fill: parent; anchors.leftMargin: 40; onClicked: k.more() } }
    ColumnLayout {
        id: g; x: 12; y: 12; width: parent.width - 24; spacing: 10
        RowLayout { spacing: 10; Layout.fillWidth: true
            Tile { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: k1.implicitHeight + 20
                ColumnLayout { id: k1; x: 10; y: 10; width: parent.width - 20; spacing: 8
                    Knob { sym: Sys.net.type === "ethernet" ? "ethernet" : "wifi"; t: Sys.net.type === "ethernet" ? "Network" : "Wi-Fi"; on: Sys.net.type !== "none"; s: Sys.net.type === "none" ? "Not connected" : Sys.net.name || ""; onHit: Sys.run(["sh", "-c", "[ \"$(nmcli radio wifi)\" = enabled ] && nmcli radio wifi off || nmcli radio wifi on"]); onMore: c.shell.settings("network") }
                    Knob { sym: "bluetooth"; t: "Bluetooth"; s: c.bt ? "On" : "Off"; on: c.bt; onHit: { c.bt = !c.bt; Sys.run(["bluetoothctl", "power", c.bt ? "on" : "off"]) } onMore: c.shell.settings("bluetooth") }
                    Knob { sym: "phone"; t: "Android"; s: c.android ? "Running" : "Stopped"; on: c.android; onHit: { Sys.spawn(["nexos-android", c.android ? "stop" : "start"]); c.android = !c.android } onMore: c.shell.settings("android") } } }
            ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 1; spacing: 10
                Tile { Layout.fillWidth: true; Layout.fillHeight: true; Knob { x: 10; width: parent.width - 20; height: parent.height; sym: "moon"; t: "Focus"; s: c.shell.dnd ? "Quiet" : "Off"; on: c.shell.dnd; onHit: Config.set("dnd", !c.shell.dnd); onMore: hit() } }
                Tile { Layout.fillWidth: true; Layout.fillHeight: true; Knob { x: 10; width: parent.width - 20; height: parent.height; sym: "palette"; t: "Dark Mode"; on: Theme.dark; s: Theme.dark ? "On" : "Off"; onHit: Config.set("dark", !Theme.dark); onMore: hit() } } } }
        Tile { visible: c.shell.gaming || c.shell.game.front; Layout.fillWidth: true; implicitHeight: 54; Knob { x: 10; width: parent.width - 20; height: parent.height; sym: "game"; t: "Game Mode"; s: c.shell.gaming ? "On" : "Off"; on: c.shell.gaming; onHit: c.shell.game.hand(); onMore: hit() } Rectangle { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 28; radius: 14; color: Config.gameFps ? Theme.accent : (Theme.dark ? "#3DFFFFFF" : "#1F000000"); Txt { anchors.centerIn: parent; text: "FPS"; font.pixelSize: 11; font.weight: Font.Bold; color: Config.gameFps ? "#FFFFFF" : Theme.text } MouseArea { anchors.fill: parent; onClicked: Config.set("gameFps", !Config.gameFps) } } }
        Tile { visible: Sys.hasBrightness; Layout.fillWidth: true; implicitHeight: 62; Txt { x: 12; y: 8; text: "Display"; font.weight: Font.DemiBold; font.pixelSize: 12 } Slide { fat: true; icon: "sun"; x: 10; y: 27; width: parent.width - 20; value: Sys.brightness / 100; onMoved: v => Sys.setBrightness(Math.round(v * 100)) } }
        Tile { Layout.fillWidth: true; implicitHeight: 62; Txt { x: 12; y: 8; text: "Sound"; font.weight: Font.DemiBold; font.pixelSize: 12 } Slide { fat: true; icon: Sys.muted || Sys.volume === 0 ? "volume-mute" : "volume"; x: 10; y: 27; width: parent.width - 20; value: Sys.muted ? 0 : Sys.volume / 100; onMoved: v => Sys.setVolume(Math.round(v * 100)); onDone: if (Config.uiSounds) Sys.sound("volume") } }
        Tile { visible: !!c.media; Layout.fillWidth: true; implicitHeight: 64
            Rectangle { x: 10; y: 10; width: 44; height: 44; radius: 9; color: Theme.accent; clip: true; Sym { anchors.centerIn: parent; name: "music"; color: "#FFFFFF"; s: 22 } Image { anchors.fill: parent; source: c.media && c.media.art ? c.media.art : ""; fillMode: Image.PreserveAspectCrop } }
            Column { x: 64; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 170; Txt { width: parent.width; text: c.media ? c.media.title : ""; font.weight: Font.DemiBold; font.pixelSize: 13 } Txt { width: parent.width; text: c.media && c.media.artist ? c.media.artist : ""; font.pixelSize: 11; color: Theme.sub } }
            Row { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                Repeater { model: ["prev", c.media && c.media.play ? "pause" : "play", "next"]; Sym { required property string modelData; name: modelData; s: 18; MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Sys.run(["playerctl", modelData === "prev" ? "previous" : modelData === "next" ? "next" : "play-pause"], () => c.refresh()) } } } } }
        RowLayout { spacing: 10; Layout.fillWidth: true
            Repeater { model: [["moon", "Night Light", "night"], ["image", "Screenshot", "shot"], ["lock", "Lock", "lock"], ["power", "Power", "power"]]
                Tile { required property var modelData; Layout.fillWidth: true; implicitHeight: 58; color: modelData[2] === "night" && Config.nightLight ? Theme.warn : q.pressed ? Theme.press : Theme.tile
                    readonly property color fg: modelData[2] === "night" && Config.nightLight ? "#FFFFFF" : Theme.text
                    Sym { anchors.horizontalCenter: parent.horizontalCenter; y: 10; name: modelData[0]; s: 20; color: parent.fg } Txt { y: 34; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[1] || ""; font.pixelSize: 11; font.weight: Font.Medium; color: parent.fg }
                    MouseArea { id: q; anchors.fill: parent; onClicked: { const a = modelData[2]; if (a === "night") { Config.set("nightLight", !Config.nightLight); return } c.shell.popup = ""; if (a === "shot") c.shell.sheet("shotbar"); else if (a === "lock") c.shell.lock(); else c.shell.power = "shutdown" } } } } }
    }
}
