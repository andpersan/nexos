import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import Nexos.Native
import "../common"
// The screen saver, one window per screen. Any key or a push of the mouse ends it.
Window {
    id: w
    required property var shell
    readonly property string kind: shell.saverKind
    readonly property bool main: screen && screen.name === Qt.application.screens[0].name
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-saver"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityExclusive
    width: screen.width; height: screen.height; visible: true; color: "transparent"
    property bool armed: false
    readonly property bool soft: Sys.env("NEXOS_SOFT") === "1" || Sys.env("NEXOS_FALLBACK") !== ""
    property bool asleep: false     // after 20 minutes nobody is watching: black, and nothing moves
    Timer { interval: 1200000; running: true; onTriggered: w.asleep = true }
    Timer { interval: 700; running: true; onTriggered: w.armed = true }
    Item {
        id: all; anchors.fill: parent; focus: true; opacity: 0; Component.onCompleted: { opacity = 1; forceActiveFocus() } Behavior on opacity { NumberAnimation { duration: Theme.t(700) } }
        Keys.onPressed: e => { e.accepted = true; w.shell.saver(false) }
        Rectangle { anchors.fill: parent; color: "#04060E" }
        SaverArt { visible: ["flow", "stars", "strings"].indexOf(w.kind) >= 0; anchors.fill: parent; kind: w.kind; running: visible && !w.asleep; fps: Theme.still ? 5 : w.soft ? 10 : w.kind === "flow" ? 15 : 24 }
        // The Nexos sign, drifting
        Item { id: mk; visible: w.kind === "mark"; anchors.fill: parent; property real vx: 1.5; property real vy: 1.1; property int hue: 0
            Logo { id: lg; width: Math.min(190, w.height / 5); height: width; x: w.width * .3; y: w.height * .3; aurora: true; draw: 1 }
            Txt { anchors.top: lg.bottom; anchors.horizontalCenter: lg.horizontalCenter; anchors.topMargin: 6; text: Sys.fmt(Sys.now, Config.clock24 ? "HH:mm" : "h:mm"); color: "#8FA3C8"; font.pixelSize: 22; font.weight: Font.DemiBold }
            Timer { interval: w.soft ? 66 : 40; repeat: true; running: mk.visible && !w.asleep; onTriggered: { lg.x += mk.vx; lg.y += mk.vy; if (lg.x < 0 || lg.x > w.width - lg.width) { mk.vx = -mk.vx; lg.x = Math.max(0, Math.min(w.width - lg.width, lg.x)) } if (lg.y < 0 || lg.y > w.height - lg.height - 40) { mk.vy = -mk.vy; lg.y = Math.max(0, Math.min(w.height - lg.height - 40, lg.y)) } } } }
        // A big clock that never stays in one spot for long
        Item { visible: w.kind === "clock"; anchors.fill: parent
            Column { id: ck; property real px: .5; property real py: .42; x: (parent.width - width) * px; y: (parent.height - height) * py; spacing: -4
                Text { text: Sys.fmt(Sys.now, Config.clock24 ? "HH:mm" : "h:mm"); font.family: Theme.font; font.pixelSize: Math.min(w.height / 3.4, w.width / 5); font.weight: Font.DemiBold; font.letterSpacing: -4; color: "#F2F6FF"; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: Sys.fmt(Sys.now, "dddd, MMMM d"); font.family: Theme.font; font.pixelSize: w.height / 26; color: "#9DB4DC"; anchors.horizontalCenter: parent.horizontalCenter }
                Timer { interval: 60000; repeat: true; running: w.kind === "clock" && !w.asleep; onTriggered: { ck.px = .15 + Math.random() * .7; ck.py = .15 + Math.random() * .65 } } Behavior on px { NumberAnimation { duration: 1600; easing.type: Easing.InOutQuad } } Behavior on py { NumberAnimation { duration: 1600; easing.type: Easing.InOutQuad } } } }
        // Your pictures
        Item { id: ph; visible: w.kind === "photos"; anchors.fill: parent; property var list: []; property int i: 0; property bool flip: false
            Component.onCompleted: if (w.kind === "photos") Sys.run(["sh", "-c", "find \"$HOME/Pictures\" -maxdepth 4 -type f -size +60k -not -path '*/Screenshots/*' -not -path '*/.*' | grep -iE '\\.(jpe?g|png|webp)$' | shuf -n 200"], (c, o) => { let l = o.split("\n").filter(x => x); if (!l.length) l = Sys.files("/usr/share/backgrounds/nexos", ["*.jpg"]).map(f => f.path).sort(() => Math.random() - .5); list = l; next() })
            function next() { if (!list.length) return; const n = flip ? p1 : p2; flip = !flip; n.source = "file://" + list[i]; i = (i + 1) % list.length }
            component Shot: Image { anchors.fill: parent; fillMode: Image.PreserveAspectFit; asynchronous: true; autoTransform: true; sourceSize.width: w.width; sourceSize.height: w.height; opacity: 0; Behavior on opacity { NumberAnimation { duration: Theme.t(1100) } } }
            Shot { id: p1; onStatusChanged: if (status === Image.Ready) { opacity = 1; p2.opacity = 0 } else if (status === Image.Error) ph.next() } Shot { id: p2; onStatusChanged: if (status === Image.Ready) { opacity = 1; p1.opacity = 0 } else if (status === Image.Error) ph.next() }
            Timer { interval: 7000; repeat: true; running: ph.visible && ph.list.length > 0 && !w.asleep; onTriggered: ph.next() } }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: w.asleep ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 2500 } } }
        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.BlankCursor; acceptedButtons: Qt.AllButtons; property real sx: -1; property real sy: -1; onPressed: w.shell.saver(false); onWheel: w.shell.saver(false)
            onPositionChanged: e => { if (sx < 0 || !w.armed) { sx = e.x; sy = e.y } else if (Math.abs(e.x - sx) + Math.abs(e.y - sy) > 12) w.shell.saver(false) } }
    }
}
