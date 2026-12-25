import QtQuick
import QtQuick.Layouts
Item {
    id: r
    property string text
    property string sub
    property string icon
    property string pic                // an app icon instead of a symbol
    property color tint: "transparent"
    property bool last: false
    property bool link: false
    property bool arrow: link
    signal clicked()
    default property alias tail: box.data
    Layout.fillWidth: true
    implicitHeight: Math.max(46, Math.max(tx.implicitHeight, box.implicitHeight) + 20)
    Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 11; color: r.link && ma.containsMouse ? Theme.hover : "transparent" }
    MouseArea { id: ma; anchors.fill: parent; enabled: r.link; hoverEnabled: r.link; onClicked: r.clicked() }
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
        Rectangle { visible: r.icon; width: 28; height: 28; radius: 8; color: r.tint; Sym { anchors.centerIn: parent; name: r.icon; s: 17; color: r.tint.a > 0 ? "#FFFFFF" : Theme.text } }
        AppIcon { visible: r.pic; s: 28; Layout.preferredWidth: 28; Layout.preferredHeight: 28; icon: r.pic }
        Column { id: tx; Layout.fillWidth: true; spacing: 2
            Txt { width: parent.width; text: r.text }
            Txt { visible: r.sub; width: parent.width; text: r.sub; color: Theme.sub; font.pixelSize: 12; wrapMode: Text.WordWrap; maximumLineCount: 4 } }
        Row { id: box; spacing: 8; Layout.alignment: Qt.AlignVCenter }
        Sym { visible: r.link && r.arrow; name: "chevron-right"; s: 14; color: Theme.sub }
    }
    Rectangle { visible: !r.last; anchors.bottom: parent.bottom; x: r.icon || r.pic ? 54 : 14; width: parent.width - x; height: 1; color: Theme.line }
}
