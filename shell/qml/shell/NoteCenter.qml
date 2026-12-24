import QtQuick
import "../common"
Item {
    id: c
    property var shell
    property bool on: false
    property real maxH: 700
    width: 332; height: Math.min(maxH, col.height + cal.height + 60)
    opacity: on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.t(150) } }
    transform: Translate { x: c.on ? 0 : 40; Behavior on x { NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutCubic } } }
    Glass { // calendar
        id: cal; width: parent.width; height: 34 + 24 + 6 * 34 + 22; radius: 20
        property date d: new Date()
        MouseArea { anchors.fill: parent }
        Txt { x: 18; y: 12; font.weight: Font.DemiBold; font.pixelSize: 15; text: Sys.fmt(cal.d, "MMMM yyyy") }
        Row { anchors.right: parent.right; anchors.rightMargin: 12; y: 9; spacing: 2
            Repeater { model: [["chevron-left", -1], ["chevron-right", 1]]; Btn { required property var modelData; flat: true; implicitWidth: 28; implicitHeight: 26; icon: modelData[0]; onClicked: cal.d = new Date(cal.d.getFullYear(), cal.d.getMonth() + modelData[1], 1) } } }
        Grid { x: 14; y: 42; columns: 7; readonly property real cw: (cal.width - 28) / 7
            Repeater { model: ["S", "M", "T", "W", "T", "F", "S"]; Txt { required property string modelData; width: parent.cw; height: 22; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.sub; font.pixelSize: 11; font.weight: Font.DemiBold } }
            Repeater { model: 42; Item { id: day; required property int index; width: parent.cw; height: 34
                readonly property date dd: new Date(cal.d.getFullYear(), cal.d.getMonth(), 1 - new Date(cal.d.getFullYear(), cal.d.getMonth(), 1).getDay() + index); readonly property bool now: dd.toDateString() === Sys.now.toDateString(); readonly property bool inM: dd.getMonth() === cal.d.getMonth()
                Rectangle { visible: day.now; width: 30; height: 30; radius: 15; anchors.centerIn: parent; color: Theme.accent }
                Txt { anchors.centerIn: parent; text: day.dd.getDate(); color: day.now ? "#FFFFFF" : Theme.text; opacity: day.inM ? 1 : .32; font.weight: day.now ? Font.Bold : Font.Normal } } } }
    }
    Row { id: hd; anchors.top: cal.bottom; anchors.topMargin: 12; x: 4; width: parent.width - 8; height: 26; visible: c.shell.notes.length > 0
        Glass { radius: 13; width: clr.implicitWidth + 24; height: 26; Txt { id: clr; anchors.centerIn: parent; text: "Clear notifications"; font.pixelSize: 12; font.weight: Font.Medium } MouseArea { anchors.fill: parent; onClicked: { for (const n of c.shell.notes) Notifs.dismiss(n.id); c.shell.notes = [] } } } }
    Flickable { anchors.top: hd.bottom; anchors.topMargin: 8; width: parent.width; height: c.height - y; contentHeight: col.height; clip: true
        Column { id: col; width: parent.width; spacing: 8; Repeater { model: c.shell.notes; Note { required property var modelData; shell: c.shell; note: modelData; width: col.width; onGone: c.shell.notes = c.shell.notes.filter(x => x.id !== modelData.id) } } } }
}
