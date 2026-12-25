import QtQuick
import "../common"
Glass {
    id: n
    property var note: ({})
    property var shell
    signal gone()
    radius: 16; height: Math.max(66, tx.height + 26 + (acts.visible ? 38 : 0))
    readonly property var app: note.desktop ? Apps.get(note.desktop) : ({})
    AppIcon { x: 13; y: 13; s: 40; icon: n.note.image ? String(n.note.image).replace("file://", "") : n.note.icon ? String(n.note.icon).replace("file://", "") : n.app.icon || "nexos" }
    Column { id: tx; x: 64; y: 12; width: parent.width - 80; spacing: 2
        Txt { width: parent.width - 34; text: n.note.summary || n.note.app || ""; font.weight: Font.DemiBold }
        Text { width: parent.width; visible: !!n.note.body; text: n.note.body || ""; textFormat: Text.StyledText; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; color: Theme.dark ? "#D5D9E3" : "#3B414F"; font.family: Theme.font; font.pixelSize: 13; linkColor: Theme.accent; onLinkActivated: l => Sys.spawn(["xdg-open", l]) } }
    HoverHandler { id: hh }
    MouseArea { anchors.fill: parent; z: -1; onClicked: { if ((n.note.actions || []).some(a => a.key === "default")) Notifs.invoke(n.note.id, "default"); n.gone() } }
    Row { id: acts; visible: (n.note.actions || []).filter(a => a.key !== "default").length > 0; anchors.bottom: parent.bottom; anchors.bottomMargin: 11; x: 64; spacing: 8
        Repeater { model: (n.note.actions || []).filter(a => a.key !== "default").slice(0, 3); Btn { required property var modelData; implicitHeight: 26; text: modelData.label; onClicked: { Notifs.invoke(n.note.id, modelData.key); n.gone() } } } }
    Rectangle { visible: hh.hovered; width: 20; height: 20; radius: 10; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 9; color: Theme.press; Sym { anchors.centerIn: parent; name: "close"; s: 11 } MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: { Notifs.dismiss(n.note.id); n.gone() } } }
}
