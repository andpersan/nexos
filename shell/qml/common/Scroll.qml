import QtQuick
import QtQuick.Controls.Basic
Flickable {
    id: f; default property alias content: inner.data; property int pad: 24
    contentWidth: width; contentHeight: inner.childrenRect.height + pad * 2; clip: true; boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: f.contentHeight > f.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
    Item { id: inner; x: f.pad; y: f.pad; width: f.width - f.pad * 2; height: childrenRect.height }
}
