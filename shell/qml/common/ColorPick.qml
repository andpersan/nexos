import QtQuick
import QtQuick.Controls.Basic
// Choose any color. fit: keeps it dark enough for white text
Popup {
    id: p
    property string value: "#2F7DF6"
    property bool fit: false
    signal picked(string c)
    property real h: 0; property real s: 1; property real v: 1
    function begin(c) { value = c; const q = Qt.color(c); h = Math.max(0, q.hsvHue); s = q.hsvSaturation; v = q.hsvValue; hex.text = String(q).toUpperCase(); open() }
    function send() { const c = String(Qt.hsva(h, s, v, 1)).toUpperCase(); value = fit ? Sys.fitAccent(c) : c; hex.text = value; picked(value) }
    width: 252; padding: 14; margins: 10
    background: Rectangle { radius: 14; color: Theme.card; border.width: 1; border.color: Theme.dark ? "#33FFFFFF" : "#26000000" }
    contentItem: Column { spacing: 12
        Rectangle { id: sv; width: parent.width; height: 140; radius: 8; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#FFFFFF" } GradientStop { position: 1; color: Qt.hsva(p.h, 1, 1, 1) } }
            Rectangle { anchors.fill: parent; radius: 8; gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: 1; color: "#FF000000" } } }
            Rectangle { x: p.s * sv.width - 8; y: (1 - p.v) * sv.height - 8; width: 16; height: 16; radius: 8; color: Qt.hsva(p.h, p.s, p.v, 1); border.width: 2; border.color: "#FFFFFF" }
            MouseArea { anchors.fill: parent; preventStealing: true; function go(e) { p.s = Math.max(0, Math.min(1, e.x / width)); p.v = 1 - Math.max(0, Math.min(1, e.y / height)); p.send() } onPressed: e => go(e); onPositionChanged: e => go(e) } }
        Rectangle { id: hu; width: parent.width; height: 14; radius: 7; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#FF0000" } GradientStop { position: .167; color: "#FFFF00" } GradientStop { position: .333; color: "#00FF00" } GradientStop { position: .5; color: "#00FFFF" } GradientStop { position: .667; color: "#0000FF" } GradientStop { position: .833; color: "#FF00FF" } GradientStop { position: 1; color: "#FF0000" } }
            Rectangle { x: p.h * (hu.width - 18); y: -2; width: 18; height: 18; radius: 9; color: Qt.hsva(p.h, 1, 1, 1); border.width: 2; border.color: "#FFFFFF" }
            MouseArea { anchors.fill: parent; anchors.margins: -5; preventStealing: true; function go(e) { p.h = Math.max(0, Math.min(.999, (e.x - 5) / hu.width)); if (p.s < .05) p.s = .8; if (p.v < .2) p.v = .9; p.send() } onPressed: e => go(e); onPositionChanged: e => go(e) } }
        Row { spacing: 10; Rectangle { width: 32; height: 32; radius: 8; color: p.value; border.width: 1; border.color: Theme.line } Field { id: hex; width: p.width - 28 - 42; onEditingFinished: if (/^#?[0-9a-f]{6}$/i.test(text.trim())) { const c = "#" + text.trim().replace("#", ""), q = Qt.color(c); p.h = Math.max(0, q.hsvHue); p.s = q.hsvSaturation; p.v = q.hsvValue; p.send() } } } }
}
