import QtQuick
import "../common"
// Five stars, also half full. With pick on they can be clicked.
Row {
    id: r; property real value: 0; property int s: 14; property bool pick: false; property int over: 0; signal picked(int n); spacing: Math.round(s * .1)
    Repeater { model: 5; Item { id: st; required property int index; width: r.s; height: r.s; readonly property real full: Math.max(0, Math.min(1, (r.over || r.value) - index))
        component G: Text { text: "★"; font.family: "DejaVu Sans"; font.pixelSize: r.s * 1.16; width: r.s; height: r.s; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        G { color: Theme.dark ? "#3DFFFFFF" : "#2B000000" } Item { width: r.s * (st.full > .95 ? 1 : st.full < .05 ? 0 : .18 + st.full * .64); height: r.s; clip: true; G { color: "#F5A623" } }
        MouseArea { anchors.fill: parent; enabled: r.pick; hoverEnabled: r.pick; cursorShape: r.pick ? Qt.PointingHandCursor : Qt.ArrowCursor; onEntered: r.over = st.index + 1; onExited: r.over = 0; onClicked: r.picked(st.index + 1) } } }
}
