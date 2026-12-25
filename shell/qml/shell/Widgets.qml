import QtQuick
import Nexos.Native
import "../common"
// Little things that live on the desktop. Drag them anywhere, right-click one to remove it.
Item {
    id: g
    required property var shell
    readonly property var list: Config.widgets || []
    function put(i, o) { const l = list.map(x => Object.assign({}, x)); if (o) l[i] = Object.assign(l[i], o); else l.splice(i, 1); Config.set("widgets", l) }
    readonly property bool busy: list.some(x => x.t === "system")
    Loader { id: load; active: g.busy; sourceComponent: Tasks { list: false; interval: 3000 } }
    Repeater { model: g.list
        Item { id: h; required property var modelData; required property int index
            readonly property bool bare: modelData.t === "clock"
            width: ld.item ? ld.item.width : 0; height: ld.item ? ld.item.height : 0
            // kept as a share of the screen, so that it's still in place on another one
            x: Math.max(8, Math.min(g.width - width - 8, modelData.x * g.width)); y: Math.max(38, Math.min(g.height - height - 8, modelData.y * g.height)); z: dg.active ? 9 : 0
            Rectangle { visible: !h.bare; anchors.fill: parent; radius: 20; color: Config.widgetGlass === false ? Theme.card : Theme.dark ? "#B81B1E27" : "#C7FAFBFD"; border.width: 1; border.color: Theme.dark ? "#24FFFFFF" : "#66FFFFFF" }
            Loader { id: ld; sourceComponent: ({ clock: cClock, analog: cAnalog, calendar: cCal, system: cSys, note: cNote })[h.modelData.t] }
            DragHandler { id: dg; cursorShape: Qt.ClosedHandCursor; onActiveChanged: if (!active) g.put(h.index, { x: h.x / g.width, y: h.y / g.height }) }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: p => { const m = h.mapToItem(g, p.position.x, p.position.y); g.shell.toggle("widget", m.x, { x: m.x, y: m.y, i: h.index }) } } } }
    Component { id: cClock; Column { width: 330; spacing: -4
        readonly property color fg: Sys.lightTop(Theme.wallpaper) < .62 || Theme.dark ? "#FFFFFF" : "#1B2333"
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.fmt(Sys.now, Config.clock24 ? "HH:mm" : "h:mm"); color: parent.fg; font.family: Theme.font; font.pixelSize: 96; font.weight: Font.Bold }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.fmt(Sys.now, "dddd, MMMM d"); color: Theme.a(parent.fg, .86); font.family: Theme.font; font.pixelSize: 21; font.weight: Font.Medium } } }
    Component { id: cAnalog; Item { width: 176; height: 176; id: an; readonly property date t: Sys.now
        Repeater { model: 12; Item { required property int index; anchors.centerIn: parent; width: 1; height: 148; rotation: index * 30; Rectangle { x: -1; width: index % 3 ? 2 : 3; height: index % 3 ? 6 : 11; radius: 1.5; color: index % 3 ? Theme.sub : Theme.text; antialiasing: true } } }
        component Hand: Item { property real w_: 4; property real len: 40; property color c: Theme.text; anchors.centerIn: parent; width: 1; height: 1; Rectangle { x: -parent.w_ / 2; y: -parent.len; width: parent.w_; height: parent.len + 9; radius: parent.w_ / 2; color: parent.c; antialiasing: true } }
        Hand { w_: 6; len: 40; rotation: (an.t.getHours() % 12 + an.t.getMinutes() / 60) * 30 }
        Hand { w_: 4; len: 60; rotation: an.t.getMinutes() * 6; c: Theme.accent }
        Rectangle { anchors.centerIn: parent; width: 11; height: 11; radius: 5.5; color: Theme.accent } } }
    Component { id: cCal; Item { id: ca; width: 252; height: 40 + 22 + rows * 30 + 14; readonly property date t: Sys.now; readonly property int y0: t.getFullYear(); readonly property int m0: t.getMonth(); readonly property int first: new Date(y0, m0, 1).getDay(); readonly property int days: new Date(y0, m0 + 1, 0).getDate(); readonly property int rows: Math.ceil((first + days) / 7)
        Txt { x: 18; y: 12; text: Sys.fmt(ca.t, "MMMM"); font.pixelSize: 15; font.weight: Font.Bold; color: Theme.accent }
        Grid { x: 14; y: 38; columns: 7
            Repeater { model: ["S", "M", "T", "W", "T", "F", "S"]; Txt { required property string modelData; width: 32; height: 22; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.sub } }
            Repeater { model: ca.first + ca.days; Item { required property int index; readonly property int n: index - ca.first + 1; width: 32; height: 30; Rectangle { visible: parent.n === ca.t.getDate(); anchors.centerIn: parent; width: 27; height: 27; radius: 13.5; color: Theme.accent } Txt { visible: parent.n > 0; anchors.centerIn: parent; text: parent.n; color: parent.n === ca.t.getDate() ? "#FFFFFF" : Theme.text; font.weight: parent.n === ca.t.getDate() ? Font.Bold : Font.Normal } } } } } }
    Component { id: cSys; Item { width: 252; height: 150; id: sy; readonly property var n: load.item ? load.item.now : ({}); readonly property var p: load.item ? load.item.past : ({})
        component Line: Item { property string k; property real v: 0; property string t; property var h: []; width: 216; height: 50; Txt { text: parent.k; font.weight: Font.DemiBold } Txt { anchors.right: parent.right; text: parent.t; color: Theme.sub } Graph { y: 22; width: parent.width; height: 28; line: 1.7; max: 1; points: 40; color: Theme.accent; values: parent.h } }
        Column { x: 18; y: 16; spacing: 17; Line { k: "Processor"; t: Math.round((sy.n.cpu || 0) * 100) + "%"; h: sy.p.cpu || [] } Line { k: "Memory"; t: ((sy.n.memUsed || 0) / 1073741824).toFixed(1) + " GB"; h: sy.p.mem || [] } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton; onDoubleClicked: Sys.spawn(["nexos", "monitor", "perf"]) } } }
    Component { id: cNote; Item { width: 220; height: Math.max(120, nt.height + 34); Rectangle { anchors.fill: parent; radius: 20; color: "#FFE58A" } Text { id: nt; x: 18; y: 16; width: parent.width - 36; text: Config.widgetNote || "Write something in Settings › Widgets"; wrapMode: Text.Wrap; color: "#4A3B08"; textFormat: Text.PlainText; font.family: Theme.font; font.pixelSize: 15; lineHeight: 1.2; opacity: Config.widgetNote ? 1 : .6; maximumLineCount: 14; elide: Text.ElideRight }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton; onDoubleClicked: g.shell.settings("widgets") } } }
}
