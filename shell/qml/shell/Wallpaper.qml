import QtQuick
import QtQuick.Window
import Qt.labs.folderlistmodel
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    required property var shell
    LS.Window.layer: LS.Window.LayerBackground
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-wallpaper"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: screen.width; height: screen.height; visible: true; color: "#0A1020"
    readonly property string path: Theme.paperNow
    readonly property bool plain: path[0] === "#"
    property bool flip: false
    onPathChanged: if (path[0] === "#") { a.source = ""; b.source = ""; a.opacity = 0; b.opacity = 0 } else { const n = flip ? a : b, s = src(); if (n.source == s) n.source = ""; n.source = s }
    function src() { return path.startsWith("living:") ? "image://pic/0/" + Math.round(width * screen.devicePixelRatio) + "/" + Math.round(height * screen.devicePixelRatio) + "/" + encodeURIComponent(path) : "file://" + path }
    Component.onCompleted: if (path[0] !== "#") a.source = src()
    readonly property int fit: ({ fit: Image.PreserveAspectFit, stretch: Image.Stretch, center: Image.Pad, tile: Image.Tile })[Config.wallpaperFit] ?? Image.PreserveAspectCrop
    Image { visible: w.plain; anchors.fill: parent; source: w.plain ? "image://pic/0/" + w.width + "/" + w.height + "/" + encodeURIComponent(w.path) : "" }
    Item {
        anchors.fill: parent; scale: w.shell.ready ? 1 : 1.12
        Behavior on scale { NumberAnimation { duration: Theme.t(1500); easing.type: Easing.OutExpo } }
        component Pic: Image { anchors.fill: parent; fillMode: w.fit; asynchronous: true; sourceSize.width: w.fit === Image.Pad || w.fit === Image.Tile ? undefined : w.screen.width * w.screen.devicePixelRatio; opacity: 0; Behavior on opacity { NumberAnimation { duration: Theme.t(700); easing.type: Easing.InOutQuad } } }
        Pic { id: a; onStatusChanged: if (status === Image.Ready) { w.flip = false; opacity = 1; z = 1; b.z = 0; clear.restart() } }
        Pic { id: b; onStatusChanged: if (status === Image.Ready) { w.flip = true; opacity = 1; z = 1; a.z = 0; clear.restart() } }
        Timer { id: clear; interval: 900; onTriggered: { const o = w.flip ? a : b; o.opacity = 0; o.source = "" } }
    }
    WallFx { anchors.fill: parent; calm: !w.shell.ready || w.shell.saving || w.shell.nesu.locked || Windows.list.some(x => !x.minimized && (x.maximized || x.fullscreen)) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => { icons.sel = ""; if (e.button === Qt.RightButton) w.shell.toggle("desktop", e.x, { x: e.x, y: e.y }); else w.shell.closeAll() } }
    Widgets { anchors.fill: parent; visible: Qt.application.screens.length < 2 || w.screen.name === Qt.application.screens[0].name; shell: w.shell; opacity: w.shell.ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 600 } } }
    Flow { // files on the desktop, top to bottom starting at the right
        id: icons; property string sel: ""
        anchors { top: parent.top; right: parent.right; bottom: parent.bottom; topMargin: 44; rightMargin: 16 + (w.shell.dock && w.shell.dock.side === "right" ? w.shell.dock.bar + 10 : 0); bottomMargin: w.shell.dock && w.shell.dock.vert ? 20 : Config.dockSize + 40 }
        flow: Flow.TopToBottom; layoutDirection: Qt.RightToLeft; spacing: 6
        opacity: w.shell.ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 600 } }
        Repeater {
            model: FolderListModel { folder: "file://" + Sys.home + "/Desktop"; showDirs: true; showDotAndDotDot: false }
            Item {
                id: it; required property string fileName; required property string filePath; required property bool fileIsDir; required property string fileSuffix
                width: 96; height: 100
                readonly property var app: fileSuffix === "desktop" ? Apps.get(fileName.slice(0, -8)) : ({})
                readonly property bool on: icons.sel === filePath
                Rectangle { width: 70; height: 66; radius: 10; anchors.horizontalCenter: parent.horizontalCenter; color: it.on ? "#40FFFFFF" : "transparent"
                    AppIcon { anchors.centerIn: parent; s: 58; icon: it.fileIsDir ? "folder" : it.app.icon ? it.app.icon : /^(png|jpe?g|webp|gif|svg|bmp)$/i.test(it.fileSuffix) ? it.filePath : ({ pdf: "application-pdf", txt: "text-x-generic", md: "text-x-generic", mp3: "audio-x-generic", mp4: "video-x-generic", zip: "package-x-generic", apk: "application-vnd.android.package-archive", exe: "application-x-executable", deb: "package-x-generic" })[it.fileSuffix.toLowerCase()] || "unknown" } }
                Rectangle { y: 69; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(96, tt.implicitWidth + 10); height: tt.height + 3; radius: 5; color: it.on ? Theme.accent : "transparent"
                    Text { id: tt; anchors.centerIn: parent; width: Math.min(implicitWidth, 88); text: it.app.name || it.fileName; color: "#FFFFFF"; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideMiddle; style: Text.Raised; styleColor: "#80000000" } }
                MouseArea { anchors.fill: parent; onClicked: icons.sel = it.filePath; onDoubleClicked: { if (it.app.id) w.shell.start(it.app.id); else Sys.spawn(["xdg-open", it.filePath]) } }
            }
        }
    }
}
