import QtQuick
import QtQuick.Controls.Basic
import "../common"
// Pick an emoji
Popup {
    id: w; property var groups: []; property string group: ""; signal picked(string e); modal: true; anchors.centerIn: Overlay.overlay; width: 440; height: 430; padding: 14
    background: Rectangle { radius: 18; color: Theme.card; border.width: 1; border.color: Theme.line } onOpened: { if (!groups.length) { groups = JSON.parse(Sys.read(":/emoji.json")); group = groups[0][0] } q.text = ""; q.forceActiveFocus() }
    readonly property var hits: { const s = q.text.trim().toLowerCase(); if (!groups.length) return []; if (!s) return (groups.find(g => g[0] === group) || [0, []])[1]; const r = []; for (const g of groups) for (const x of g[1]) if ((x[1] + " " + x[2]).toLowerCase().indexOf(s) >= 0) r.push(x); return r.slice(0, 120) }
    contentItem: Column { spacing: 10; Field { id: q; width: 412; icon: "search"; placeholderText: "Fox, coin, rocket…" }
        GridView { width: 412; height: 300; clip: true; cellWidth: 51; cellHeight: 50; model: w.hits; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {} delegate: Item { id: c; required property var modelData; width: 51; height: 50; Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 10; color: m.containsMouse ? Theme.press : "transparent" } Text { anchors.centerIn: parent; text: Theme.emo(c.modelData[0]); font.family: "Noto Color Emoji"; font.pixelSize: 29 } MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { w.close(); w.picked(c.modelData[0]) } } } }
        Row { spacing: 4; visible: !q.text; Repeater { model: w.groups; Rectangle { required property var modelData; width: 41; height: 34; radius: 9; color: w.group === modelData[0] ? Theme.press : "transparent"; Text { anchors.centerIn: parent; text: Theme.emo(parent.modelData[1][0][0]); font.family: "Noto Color Emoji"; font.pixelSize: 19 } MouseArea { anchors.fill: parent; onClicked: w.group = parent.modelData[0] } } } } }
}
