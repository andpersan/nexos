import QtQuick
import QtQuick.Layouts
// A rounded group of setting rows, with thin lines between them
Rectangle {
    id: c
    default property alias rows: col.data
    property string title
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight; radius: 12; color: Theme.card; border.width: 1; border.color: Theme.line
    ColumnLayout { id: col; width: parent.width; spacing: 0 }
}
