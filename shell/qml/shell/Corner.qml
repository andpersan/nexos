import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
// A screen corner that does something when the pointer rests in it. Our own, because the window manager's version doesn't notice the mouse of a virtual machine.
Window {
    id: w
    required property var shell
    required property string at          // TL, TR, BL or BR
    readonly property string act: Config["corner" + at] || "none"
    readonly property bool top: at[0] === "T"
    readonly property bool left: at[1] === "L"
    LS.Window.layer: LS.Window.LayerTop
    LS.Window.anchors: (top ? LS.Window.AnchorTop : LS.Window.AnchorBottom) | (left ? LS.Window.AnchorLeft : LS.Window.AnchorRight)
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-corner"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: 3; height: 3; color: "transparent"; visible: act !== "none" && shell.ready
    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: rest.restart(); onExited: rest.stop(); onClicked: { rest.stop(); if (w.at === "TL") w.shell.toggle("logo", 8) } }
    Timer { id: rest; interval: Config.cornerWait === undefined ? 320 : Math.max(1, Config.cornerWait); onTriggered: { w.shell.glow(w.at); w.shell.corner(w.act) } }
}
