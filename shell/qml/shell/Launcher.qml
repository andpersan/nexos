import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    required property var shell
    property real on: 0
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-launcher"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityExclusive
    width: Screen.width; height: Screen.height; color: "transparent"; visible: shell.launcher || on > 0.01
    Connections { target: w.shell; function onLauncherChanged() { if (w.shell.launcher) { q.text = ""; pages.currentIndex = 0; w.on = 1; q.forceActiveFocus() } else w.on = 0 } }
    onVisibleChanged: if (visible) q.forceActiveFocus()
    Behavior on on { NumberAnimation { duration: Theme.t(300); easing.type: Easing.OutCubic } }
    readonly property var apps: { const l = q.text ? Apps.search(q.text, 60) : Apps.list; return l.filter(a => a.id !== "nexos-launcher") }
    readonly property int cols: Math.max(4, Math.min(7, Math.floor((width - 160) / 150)))
    readonly property int rows: Math.max(3, Math.min(5, Math.floor((height - 230) / 138)))
    readonly property int per: cols * rows
    Image { anchors.fill: parent; visible: Theme.solid; source: Theme.solid && w.visible ? "file://" + (Config.wallpaperAuto && Theme.dark ? Config.wallpaperDark : Config.wallpaper) : ""; sourceSize.width: 160; fillMode: Image.PreserveAspectCrop; smooth: true; opacity: w.on }
    Rectangle { anchors.fill: parent; color: Theme.solid ? "#73080C18" : "#59080C18"; opacity: w.on }
    MouseArea { anchors.fill: parent; onClicked: w.shell.launcher = false; onWheel: e => { const n = pages.currentIndex + (e.angleDelta.y + e.angleDelta.x < 0 ? 1 : -1); if (n >= 0 && n < pages.count && !wheelT.running) { pages.currentIndex = n; wheelT.restart() } } Timer { id: wheelT; interval: 260 } }
    Item {
        anchors.fill: parent; opacity: w.on; scale: 1.14 - .14 * w.on
        TextField { id: q; width: 280; height: 34; anchors.horizontalCenter: parent.horizontalCenter; y: 52; color: "#FFFFFF"; font.family: Theme.font; font.pixelSize: 14; placeholderText: "Search apps"; placeholderTextColor: "#B3FFFFFF"; leftPadding: 36; topPadding: Math.max(0, contentHeight - Math.ceil(font.pixelSize * 1.22)) - 24; bottomPadding: -24; verticalAlignment: TextInput.AlignVCenter
            background: Rectangle { radius: 10; color: "#2EFFFFFF"; border.width: 1; border.color: "#33FFFFFF"; Sym { name: "search"; s: 16; x: 11; anchors.verticalCenter: parent.verticalCenter; color: "#D9FFFFFF" } }
            Keys.onEscapePressed: { if (text) text = ""; else w.shell.launcher = false }
            Keys.onReturnPressed: if (w.apps.length) { w.shell.launcher = false; w.shell.start(w.apps[0].id) }
            Keys.onPressed: e => { if (e.key === Qt.Key_PageDown || (e.key === Qt.Key_Right && !text)) { pages.incrementCurrentIndex(); e.accepted = true } else if (e.key === Qt.Key_PageUp || (e.key === Qt.Key_Left && !text)) { pages.decrementCurrentIndex(); e.accepted = true } } }
        ListView {
            id: pages; y: 118; width: parent.width; height: parent.height - 190; orientation: ListView.Horizontal; snapMode: ListView.SnapOneItem; highlightRangeMode: ListView.StrictlyEnforceRange; highlightMoveDuration: Theme.t(380); model: Math.ceil(w.apps.length / w.per); interactive: count > 1
            delegate: Item {
                id: pg; required property int index; width: pages.width; height: pages.height
                Grid { anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top; columns: w.cols; readonly property real cw: Math.min(170, (w.width - 140) / w.cols); readonly property real ch: Math.min(150, pages.height / w.rows)
                    Repeater { model: w.apps.slice(pg.index * w.per, (pg.index + 1) * w.per)
                        Item { id: a; required property var modelData; required property int index; width: parent.cw; height: parent.ch
                            AppIcon { id: ai; s: 74; anchors.horizontalCenter: parent.horizontalCenter; y: 10; icon: a.modelData.icon; scale: am.pressed ? .9 : am.containsMouse ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: 120 } } }
                            Text { anchors.top: ai.bottom; anchors.topMargin: 9; width: parent.width - 12; x: 6; horizontalAlignment: Text.AlignHCenter; text: a.modelData.name; color: "#FFFFFF"; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium; elide: Text.ElideRight; style: Text.Raised; styleColor: "#59000000" }
                            Rectangle { visible: a.modelData.kind !== "App"; anchors.right: ai.right; anchors.bottom: ai.bottom; anchors.margins: -3; width: 24; height: 24; radius: 12; color: a.modelData.kind === "Android" ? "#2FAE6B" : "#3D63E0"; border.width: 2; border.color: "#FFFFFF"; Sym { anchors.centerIn: parent; name: a.modelData.kind === "Android" ? "phone" : "window"; s: 13; color: "#FFFFFF" } }
                            MouseArea { id: am; anchors.fill: parent; anchors.margins: 8; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: e => { if (e.button === Qt.RightButton) { ctx.app = a.modelData; ctx.popup(a, e.x, e.y); return } w.shell.launcher = false; w.shell.start(a.modelData.id) } } } } }
            }
        }
        Txt { visible: w.apps.length === 0; anchors.centerIn: parent; color: "#FFFFFF"; font.pixelSize: 18; text: "No apps match “" + q.text + "”" }
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 58; spacing: 12; visible: pages.count > 1
            Repeater { model: pages.count; Rectangle { required property int index; width: 8; height: 8; radius: 4; color: "#FFFFFF"; opacity: index === pages.currentIndex ? 1 : .35; MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: pages.currentIndex = index } } } }
        Menu { id: ctx; property var app: ({}); width: 210; padding: 5
            background: Rectangle { radius: 11; color: Theme.card; border.width: 1; border.color: "#33000000" }
            component Mi: MenuItem { id: mi; implicitHeight: 28; contentItem: Txt { text: mi.text; leftPadding: 8; color: mi.highlighted ? "#FFFFFF" : Theme.text } background: Rectangle { radius: 6; color: mi.highlighted ? Theme.accent : "transparent" } }
            Mi { text: "Open"; onTriggered: { w.shell.launcher = false; w.shell.start(ctx.app.id) } }
            Mi { text: Config.dockApps.indexOf(ctx.app.id) >= 0 ? "Remove from Dock" : "Keep in Dock"; onTriggered: w.shell.popups.pin(ctx.app.id) }
            Mi { text: "Uninstall…"; onTriggered: { w.shell.launcher = false; Sys.spawn(["nexos", "open", "--remove", ctx.app.id]) } } }
    }
}
