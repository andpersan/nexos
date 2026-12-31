import QtQuick
import QtQuick.Controls.Basic
TextField {
    id: f
    property string icon
    font.family: Theme.font; font.pixelSize: 13; color: Theme.text; placeholderTextColor: Theme.sub; selectionColor: Theme.accent; selectedTextColor: "#FFFFFF"
    implicitHeight: 32; leftPadding: icon ? 32 : 11; rightPadding: 11; selectByMouse: true; verticalAlignment: TextInput.AlignVCenter
    topPadding: Math.max(0, contentHeight - Math.ceil(font.pixelSize * 1.22)) - 24; bottomPadding: -24 // tall letters from other languages stay in the middle
    background: Rectangle { radius: 8; color: Theme.field; border.width: f.activeFocus ? 2 : 1; border.color: f.activeFocus ? Theme.accent : Theme.line
        Sym { visible: f.icon; name: f.icon; s: 15; x: 10; color: Theme.sub; anchors.verticalCenter: parent.verticalCenter } }
}
