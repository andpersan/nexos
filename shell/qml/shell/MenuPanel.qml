import QtQuick
import "../common"
// One drop-down menu. items: [{t, k, act, check, off, bold} or {sep:true}]
Glass {
    id: p
    property var items: []
    property var shell
    property bool up: false
    radius: 11; width: 40; height: col.height + 10
    function need() { let n = 150; for (const i of items) if (i.t) { tm.text = i.t; let x = tm.advanceWidth + 44; if (i.k) { tm.text = i.k; x += tm.advanceWidth + 26 } n = Math.max(n, x) } return Math.min(360, n) }
    TextMetrics { id: tm; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
    onItemsChanged: width = need(); Component.onCompleted: width = need()
    transformOrigin: up ? Item.Bottom : Item.TopLeft
    MouseArea { anchors.fill: parent }
    Column {
        id: col; x: 5; y: 5; width: parent.width - 10
        Repeater {
            model: p.items
            Item {
                id: r; required property var modelData; width: col.width; height: modelData.sep ? 11 : 25
                Rectangle { visible: !!r.modelData.sep; x: 9; width: parent.width - 18; y: 5; height: 1; color: Theme.dark ? "#2EFFFFFF" : "#22000000" }
                Rectangle { visible: !r.modelData.sep; anchors.fill: parent; radius: 6; readonly property bool hot: m.containsMouse && !r.modelData.off; color: hot ? Theme.accent : "transparent"
                    Sym { visible: !!r.modelData.check; name: "check"; s: 13; x: 6; anchors.verticalCenter: parent.verticalCenter; color: t.color }
                    Txt { id: t; x: 23; height: parent.height; width: parent.width - 34 - k.width; text: r.modelData.t || ""; font.weight: r.modelData.bold ? Font.DemiBold : Font.Normal; color: parent.hot ? "#FFFFFF" : Theme.text; opacity: r.modelData.off ? .4 : 1 }
                    Txt { id: k; anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; text: r.modelData.k || ""; color: parent.hot ? "#D9FFFFFF" : Theme.sub }
                    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: if (!r.modelData.off) { const a = r.modelData.act; p.shell.popup = ""; if (a) a() } } }
            }
        }
    }
}
