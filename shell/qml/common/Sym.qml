import QtQuick
Image {
    property string name
    property color color: Theme.text
    property int s: 18
    width: s; height: s; sourceSize: Qt.size(s * 2, s * 2); smooth: true; mipmap: true
    function h(v) { return ("0" + Math.round(v * 255).toString(16)).slice(-2) }
    opacity: color.a
    source: name ? "image://sym/" + name + "/" + h(color.r) + h(color.g) + h(color.b) : ""
}
