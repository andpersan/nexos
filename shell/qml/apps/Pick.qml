import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
// Point at a window to take its picture. The windows come as arguments, the one in front first; the answer is printed the way grim wants it.
QtObject {
    id: k
    readonly property var list: Args.map(l => { const m = l.match(/^(-?\d+),(-?\d+) (\d+)x(\d+) (\d+) (\S+) ?(.*)$/); return m ? { x: +m[1], y: +m[2], w: +m[3], h: +m[4], id: +m[5], out: m[6], t: m[7] } : null }).filter(x => x)
    property var hit: null; property bool shut: false
    function find(o, x, y) { hit = list.find(v => v.out === o && x >= v.x && y >= v.y && x < v.x + v.w && y < v.y + v.h) || null }
    function take(s) { if (!hit || shut) return; shut = true; Sys.wm("window-rules/focus-view", { id: hit.id })   // only the part on this screen can be in the picture
        const x = Math.max(0, hit.x), y = Math.max(0, hit.y), w = Math.min(s.width, hit.x + hit.w) - x, h = Math.min(s.height, hit.y + hit.h) - y; Sys.print((x + s.virtualX) + "," + (y + s.virtualY) + " " + w + "x" + h); bye.start() }
    property Timer bye: Timer { interval: 150; onTriggered: Qt.quit() }
    readonly property Instantiator wins: Instantiator { model: Qt.application.screens
        delegate: Window { id: w; required property var modelData; screen: modelData; visible: !k.shut; color: "transparent"; width: modelData.width; height: modelData.height; readonly property var on: k.hit && k.hit.out === modelData.name ? k.hit : null
            LS.Window.layer: LS.Window.LayerOverlay; LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight; LS.Window.exclusionZone: -1; LS.Window.scope: "nexos-pick"; LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityExclusive
            Item { anchors.fill: parent; focus: true; Component.onCompleted: forceActiveFocus(); Keys.onEscapePressed: Qt.quit()
                component Dim: Rectangle { color: "#730A1020" }
                Dim { width: parent.width; height: w.on ? Math.max(0, w.on.y) : parent.height } Dim { visible: !!w.on; y: w.on ? w.on.y + w.on.h : 0; width: parent.width; height: Math.max(0, parent.height - y) }
                Dim { visible: !!w.on; y: w.on ? w.on.y : 0; height: w.on ? w.on.h : 0; width: w.on ? Math.max(0, w.on.x) : 0 } Dim { visible: !!w.on; x: w.on ? w.on.x + w.on.w : 0; y: w.on ? w.on.y : 0; height: w.on ? w.on.h : 0; width: Math.max(0, parent.width - x) }
                Rectangle { visible: !!w.on; x: w.on ? w.on.x - 1 : 0; y: w.on ? w.on.y - 1 : 0; width: w.on ? w.on.w + 2 : 0; height: w.on ? w.on.h + 2 : 0; radius: 13; color: Theme.a(Theme.accent, .14); border.width: 3; border.color: Theme.accent
                    Rectangle { anchors.centerIn: parent; width: Math.min(parent.width - 20, nm.implicitWidth + 34); height: 36; radius: 18; color: "#E6262B36"; Txt { id: nm; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 26); color: "#FFFFFF"; font.weight: Font.DemiBold; text: w.on ? w.on.t : "" } } }
                Rectangle { visible: !w.on; anchors.centerIn: parent; width: ht.implicitWidth + 40; height: 40; radius: 20; color: "#E6262B36"; Txt { id: ht; anchors.centerIn: parent; color: "#FFFFFF"; font.weight: Font.Medium; text: "Click a window. Esc to cancel" } }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.CrossCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onPositionChanged: e => k.find(w.modelData.name, e.x, e.y)
                    onClicked: e => { if (e.button === Qt.RightButton) { Qt.quit(); return } k.find(w.modelData.name, e.x, e.y); k.take(w.modelData) } } } } }
}
