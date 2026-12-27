import QtQuick
import QtQuick.Window
import Nexos.Native
import "../common"
// Plays something made with App Maker:  nexos play <file> [folder for what it saves] [id]
Window {
    id: w; visible: true; color: "#0B0E1A"; readonly property string file: Args[0] || ""; readonly property string box: Args[1] || ""; property var proj: null; property var over: null; property string msg: ""
    readonly property real z: proj ? Math.min(1.35, Screen.width * .8 / (proj.w || 960), Screen.height * .74 / (proj.h || 540)) : 1; width: proj ? (proj.w || 960) * z : 960; height: (proj ? (proj.h || 540) * z : 540) + 38; title: proj ? proj.name : "App Maker"; flags: Qt.Window | Qt.FramelessWindowHint
    Component.onCompleted: { const p = st.open(file); if (!p.maker) { msg = "This file can't be opened."; return } proj = p; if (box) st.memory = Sys.read(box + "/save.json") || "{}"; st.project = p; st.sound = Config.makerSound !== false; st.play(0) }
    function again() { over = null; st.play(0) }
    Pad { id: pad; onPressed: k => { if (w.over) { if (k === "a" || k === "start") w.again(); return } st.press(({ a: "space", start: "enter", b: "b", x: "x", y: "y" })[k] || k) } onReleased: k => st.release(({ a: "space", start: "enter" })[k] || k) }
    Shortcut { sequence: "F11"; onActivated: w.full() } Shortcut { sequence: "Escape"; onActivated: if (w.visibility === Window.FullScreen) w.full() }
    function full() { w.visibility = w.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
    readonly property bool big: visibility === Window.FullScreen
    Rectangle { id: bar; visible: !w.big; width: parent.width; height: 38; color: Theme.dark ? "#1D212C" : "#F2F4F8"; MouseArea { anchors.fill: parent; onPressed: w.startSystemMove(); onDoubleClicked: w.full() } Txt { anchors.centerIn: parent; text: w.title; font.weight: Font.DemiBold }
        Row { x: Theme.buttonsRight ? parent.width - width - 14 : 14; anchors.verticalCenter: parent.verticalCenter; spacing: 8; Repeater { model: 3; Rectangle { id: tb; required property int index; width: 13; height: 13; radius: 6.5; color: ["#FF665C", "#FFBD38", "#33C961"][index]; border.width: 1; border.color: "#20000000"; MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: tb.index === 0 ? w.close() : tb.index === 1 ? w.showMinimized() : w.full() } } } }
        Row { x: Theme.buttonsRight ? 10 : parent.width - width - 10; anchors.verticalCenter: parent.verticalCenter; spacing: 2; Btn { flat: true; implicitWidth: 32; implicitHeight: 28; icon: "restart"; onClicked: w.again() } Btn { flat: true; implicitWidth: 32; implicitHeight: 28; icon: st.sound ? "volume" : "volume-mute"; onClicked: { st.sound = !st.sound; Config.set("makerSound", st.sound); st.forceActiveFocus() } } } }
    Stage { id: st; y: w.big ? 0 : 38; width: parent.width; height: parent.height - y; focus: true; onEnded: (won, text) => w.over = { won: won, text: text }; onRemembered: sv.restart(); Timer { id: sv; interval: 400; onTriggered: if (w.box) Sys.write(w.box + "/save.json", st.memory) } }
    onClosing: { if (box && st.memory !== "{}") Sys.write(box + "/save.json", st.memory); st.stop() }
    Rectangle { visible: !!w.over; anchors.fill: st; color: "#99070A16"; opacity: visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 } } MouseArea { anchors.fill: parent }
        Column { anchors.centerIn: parent; spacing: 16; scale: w.over ? 1 : .8; Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } } Text { anchors.horizontalCenter: parent.horizontalCenter; text: w.over && w.over.won ? "🏆" : "💫"; font.family: "Noto Color Emoji"; font.pixelSize: 64 } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: w.over ? w.over.text : ""; color: "#FFFFFF"; font.pixelSize: 30; font.weight: Font.Bold } Btn { anchors.horizontalCenter: parent.horizontalCenter; primary: true; implicitHeight: 42; implicitWidth: 160; text: "Play again"; onClicked: w.again() } } }
    Txt { visible: w.msg !== ""; anchors.centerIn: parent; color: "#FFFFFF"; text: w.msg; font.pixelSize: 16 }
}
