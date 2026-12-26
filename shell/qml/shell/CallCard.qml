import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
// Shows up when somebody calls, and while you're on the phone
Window {
    id: w
    required property var shell
    readonly property var phone: shell.phone
    readonly property var call: phone.call
    readonly property string st: call.state || ""
    readonly property bool here: call.here === true      // the talking happens on this computer
    property bool away: false                            // put aside, for a call that is on the phone itself
    property var shown: ({})
    property bool keys: false; property bool muted: false; property string typed: ""
    property real on: st !== "" && !away ? 1 : 0
    Behavior on on { NumberAnimation { duration: Theme.t(w.on ? 200 : 380); easing.type: Easing.OutBack; easing.overshoot: .8 } }
    onStChanged: { if (st) { shown = call; if (st === "ringing" || st === "dialing") { away = false; typed = ""; keys = false; muted = false; if (here) Sys.run(["playerctl", "-a", "pause"]) } } else { away = false; if (muted) mute(false) } }
    onCallChanged: if (st) shown = call
    function mute(v) { muted = v; Sys.run(["pactl", "set-source-mute", "@DEFAULT_SOURCE@", v ? "1" : "0"]) }
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop
    LS.Window.margins.top: 30
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-call"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: 400; height: 400; color: "transparent"; visible: on > .01
    function region() { Sys.inputRegion(w, [Qt.rect(box.x, box.y, box.width, box.height)]) }
    onVisibleChanged: if (visible) region()
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: w.st === "ringing" && w.here; onTriggered: Sys.sound("ring") }
    property int secs: 0
    Timer { interval: 500; repeat: true; triggeredOnStart: true; running: w.st === "active" && w.visible; onTriggered: w.secs = w.call.since ? Math.max(0, Math.floor((Date.now() - w.call.since) / 1000)) : 0 }
    function clock(s) { return (s >= 3600 ? Math.floor(s / 3600) + ":" + ("0" + Math.floor(s % 3600 / 60)).slice(-2) : Math.floor(s / 60)) + ":" + ("0" + s % 60).slice(-2) }
    component Round: Rectangle { id: r; property string sym; property color tone: Theme.tile; property color ink: "#FFFFFF"; property string label; signal hit(); width: 46; height: 46; radius: 23; color: rm.pressed ? Qt.darker(tone, 1.2) : tone; scale: rm.pressed ? .94 : 1; Behavior on scale { NumberAnimation { duration: 90 } } Sym { anchors.centerIn: parent; name: r.sym; s: 21; color: r.ink } MouseArea { id: rm; anchors.fill: parent; onClicked: r.hit() } Accessible.role: Accessible.Button; Accessible.name: r.label }
    Glass {
        id: box; width: 380; x: 10; y: 10 - (1 - w.on) * 110; opacity: Math.min(1, w.on * 1.3); radius: 24; height: 74 + (w.keys ? 214 : 0); onHeightChanged: w.region(); clip: true
        color: Theme.dark ? "#E01E212A" : "#EBF6F8FC"
        Behavior on height { NumberAnimation { duration: Theme.t(200); easing.type: Easing.OutCubic } }
        Face { x: 14; y: 14; s: 46; who: w.shown.name || "" }
        Column { x: 72; y: 17; width: 380 - 72 - acts.width - 24; spacing: 2
            Txt { width: parent.width; text: w.shown.name || w.pretty(w.shown.n || "") || "Unknown number"; font.pixelSize: 16; font.weight: Font.DemiBold }
            Txt { width: parent.width; color: w.st === "active" ? Theme.good : Theme.sub; font.pixelSize: 12; text: w.typed && w.keys ? w.typed : w.st === "ringing" ? (w.here ? "is calling you" : "Answer it on your phone") : w.st === "dialing" ? "Calling…" : w.st === "held" ? "On hold" : w.st === "active" ? (w.here ? w.clock(w.secs) : "Talking on your phone") : "Call ended" } }
        Row { id: acts; anchors.right: parent.right; anchors.rightMargin: 14; y: 14; spacing: 9
            Round { visible: w.st === "active" && w.here; sym: "keypad"; label: "Keypad"; tone: w.keys ? Theme.accent : (Theme.dark ? "#33FFFFFF" : "#1F000000"); ink: w.keys ? "#FFFFFF" : Theme.text; onHit: w.keys = !w.keys }
            Round { visible: (w.st === "active" || w.st === "dialing") && w.here; sym: "mic"; label: "Mute"; tone: w.muted ? Theme.bad : (Theme.dark ? "#33FFFFFF" : "#1F000000"); ink: w.muted ? "#FFFFFF" : Theme.text; onHit: w.mute(!w.muted) }
            Round { visible: w.st === "ringing" && w.here; sym: "call"; label: "Answer"; tone: "#25B36B"; onHit: w.phone.answer() }
            Round { visible: w.here || w.st === ""; sym: "hangup"; label: "Hang up"; tone: Theme.bad; onHit: w.phone.hangup() }
            Round { visible: !w.here && w.st === "ringing"; sym: "volume-mute"; label: "Silence"; tone: Theme.dark ? "#33FFFFFF" : "#1F000000"; ink: Theme.text; onHit: { w.phone.send({ c: "mute" }); w.away = true } }
            Round { visible: !w.here && w.st === "active"; sym: "close"; label: "Hide"; tone: Theme.dark ? "#33FFFFFF" : "#1F000000"; ink: Theme.text; onHit: w.away = true } }
        Grid { visible: w.keys; x: 60; y: 78; columns: 3; columnSpacing: 10; rowSpacing: 7
            Repeater { model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]; Rectangle { id: kk; required property string modelData; width: 80; height: 42; radius: 12; color: km.pressed ? Theme.press : Theme.tile; Txt { anchors.centerIn: parent; text: kk.modelData; font.pixelSize: 18; font.weight: Font.Medium } MouseArea { id: km; anchors.fill: parent; onClicked: { w.typed += kk.modelData; w.phone.send({ c: "tone", k: kk.modelData }) } } } } }
    }
    function pretty(n) { const d = n.replace(/\D/g, "").replace(/^1(?=\d{10}$)/, ""); return d.length === 10 ? "(" + d.slice(0, 3) + ") " + d.slice(3, 6) + "-" + d.slice(6) : n }
}
