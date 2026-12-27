import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import Nexos.Native
import "../common"
// The small counter in the corner of a game
Window {
    id: w
    required property var game
    readonly property string at: Config.gameFpsAt || "TL"
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: (at[0] === "T" ? LS.Window.AnchorTop : LS.Window.AnchorBottom) | (at[1] === "L" ? LS.Window.AnchorLeft : LS.Window.AnchorRight)
    LS.Window.margins { top: game.wide ? 10 : 40; left: 10; right: 10; bottom: game.wide ? 10 : 104 }   // next to a window: not on the menu bar or the dock
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-fps"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: r.width + 22; height: 28; color: "transparent"; visible: game.counting
    Component.onCompleted: Sys.inputRegion(w, []); onVisibleChanged: if (visible) Qt.callLater(() => Sys.inputRegion(w, []))
    Loader { id: load; active: w.visible; sourceComponent: Tasks { list: false; interval: 2000 } }
    Rectangle { anchors.fill: parent; radius: 9; color: "#B30B0E16" }
    component V: Txt { height: 28; color: "#FFFFFF"; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) } component L: Txt { height: 28; color: "#A9B2C8"; font.pixelSize: 10; font.weight: Font.DemiBold }
    Row { id: r; x: 11; spacing: 4
        V { text: w.game.fps < 0 ? "–" : Math.round(w.game.fps); color: w.game.fps < 0 ? "#FFFFFF" : w.game.fps >= 50 ? "#62E38A" : w.game.fps >= 28 ? "#FFD24D" : "#FF7B72" } L { text: "FPS" } Item { width: 6; height: 1 }
        V { text: Math.round((load.item ? load.item.now.cpu || 0 : 0) * 100) + "%" } L { text: "CPU" } Item { width: 6; height: 1 }
        V { visible: !!load.item && load.item.now.gpuBusy >= 0; text: load.item ? Math.round((load.item.now.gpuBusy || 0) * 100) + "%" : "" } L { visible: !!load.item && load.item.now.gpuBusy >= 0; text: "GPU" } Item { visible: !!load.item && load.item.now.gpuBusy >= 0; width: 6; height: 1 }
        V { text: Math.round((load.item ? load.item.now.mem || 0 : 0) * 100) + "%" } L { text: "RAM" } Item { visible: !!load.item && load.item.now.temp > 0; width: 6; height: 1 }
        V { visible: !!load.item && load.item.now.temp > 0; text: load.item ? Math.round(load.item.now.temp || 0) + "°" : "" } }
}
