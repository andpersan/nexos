import QtQuick
// A tiny picture of what a look does to the desktop. o: the settings it would use
Item {
    id: m
    property var o: ({})
    property int radius: 10
    readonly property bool dk: o.dark === true
    readonly property color ac: o.accent || "#2F7DF6"
    readonly property bool vert: o.dockSide === "left" || o.dockSide === "right"
    readonly property bool edge: o.dockStyle === "edge"
    readonly property real u: width / 150
    Pic { anchors.fill: parent; radius: m.radius; source: (dk && m.o.wallpaperAuto !== false ? m.o.wallpaperDark : m.o.wallpaper) || "" }
    Rectangle { visible: m.o.barStyle !== "clear"; x: 1; width: parent.width - 2; height: 7 * m.u; radius: 3; color: m.dk ? "#C916181F" : "#D9F6F7FB" }
    Rectangle { x: parent.width * .24; y: parent.height * .25; width: parent.width * .5; height: parent.height * .42; radius: (m.o.corners ?? 12) / 3 * m.u; color: m.dk ? "#262A35" : "#FFFFFF"
        Row { x: m.o.buttonsSide === "right" ? parent.width - width - 5 * m.u : 5 * m.u; y: 5 * m.u; spacing: 2.5 * m.u; Repeater { model: 3; Rectangle { required property int index; width: 4 * m.u; height: width; radius: width / 2; color: m.o.buttonsStyle === "symbols" || m.o.buttonsStyle === "gray" ? (m.dk ? "#8A90A0" : "#9AA0AE") : ["#FF665C", "#FFBD38", "#33C961"][index] } } }
        Rectangle { x: 6 * m.u; y: 15 * m.u; width: parent.width * .42; height: 5 * m.u; radius: height / 2; color: m.ac } Rectangle { x: 6 * m.u; y: 24 * m.u; width: parent.width * .7; height: 3 * m.u; radius: height / 2; color: m.dk ? "#454B5C" : "#DDE2EB" } }
    Rectangle { visible: m.o.dockStyle !== "clear"; readonly property real t: (m.o.dockSize || 54) / 54 * 11 * m.u; readonly property real n: m.edge ? (m.vert ? m.height - 9 * m.u : m.width - 2) : (m.vert ? m.height * .62 : m.width * .56); readonly property real g: m.edge ? 1 : 3 * m.u
        width: m.vert ? t : n; height: m.vert ? n : t; radius: m.edge ? 2 : t * .32; color: m.dk ? "#B3202430" : "#CCF6F8FC"
        x: m.o.dockSide === "left" ? g : m.o.dockSide === "right" ? m.width - width - g : (m.width - width) / 2; y: m.vert ? (m.height - height) / 2 + 3 * m.u : m.height - height - g
        Grid { anchors.centerIn: parent; columns: m.vert ? 1 : 5; spacing: 2.5 * m.u; Repeater { model: ["#2F7DF6", "#F2604F", "#12A98A", "#E08A12", "#7A5CF5"]; Rectangle { required property string modelData; width: parent.parent.t * .58; height: width; radius: width * .28; color: modelData } } } }
}
