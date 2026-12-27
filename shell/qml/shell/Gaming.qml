import QtQuick
import Nexos.Native
import "../common"
// Game Mode: while a game is in front, everything else steps back.
QtObject {
    id: g
    required property var shell
    property bool on: false
    property var off: ({})              // games it was switched off for, until they close
    property string app: ""             // the game it's on for
    property bool forced: false         // switched on by hand
    property real fps: -1
    readonly property bool wide: !!shell.win && shell.win.fullscreen
    function isGame(win) {
        if (!win) return false; const a = win.appId, id = Apps.idForWindow(a), i = Apps.get(id), has = (l, x) => (l || []).indexOf(x) >= 0
        if (/^(steam_app_\d+|gamescope|minecraft.*|net-minecraft.*|com-mojang.*|net\.minecraft.*)$/i.test(a)) return true
        if (!id || has(Config.gamesHide, id)) return false
        return has(Config.gamesAdd, id) || (/(^|;)Game(;|$)/.test(i.categories || "") && !/^(com\.valvesoftware\.Steam|com\.heroicgameslauncher\.hgl|net\.lutris\.Lutris|com\.usebottles\.bottles|io\.itch\.itch|org\.prismlauncher\.PrismLauncher|nexos-games|nexos-maker)$/.test(id)) }
    readonly property bool front: isGame(shell.win)
    readonly property bool want: forced || (Config.gameMode !== false && front && !off[shell.win ? shell.win.appId : ""])
    onWantChanged: { wait.interval = want ? 1200 : 4000; wait.restart() }   // switching to a chat for a moment doesn't end it
    readonly property Timer wait: Timer { onTriggered: if (g.want !== g.on) g.turn(g.want) }
    property string profile: ""         // the power mode to go back to
    function turn(v) {
        on = v; app = v && shell.win ? shell.win.appId : ""
        if (v) { shell.live("flash", { icon: "game", title: "Game Mode", sub: "On", flash: true, keep: 3 })
            if (Config.gameSpeed !== false && (!Sys.hasBattery || Sys.charging)) Sys.run(["powerprofilesctl", "get"], (c, o) => { if (!c && g.on && o.trim() !== "performance") { g.profile = o.trim(); Sys.run(["powerprofilesctl", "set", "performance"]) } }) }
        else { forced = false; if (profile) { Sys.run(["powerprofilesctl", "set", profile]); profile = "" } }
        Sys.wm("nexos/awake", { on: v })
        if (!Sys.live) Sys.run(["nexos-idle"].concat(v ? ["game"] : []))
    }
    function hand(x) { // on, off, or the other way round
        const v = x === "on" ? true : x === "off" ? false : !on; wait.stop(); forced = v && !front; const o = Object.assign({}, off); if (shell.win) { if (v) delete o[shell.win.appId]; else if (front) o[shell.win.appId] = 1 } off = o; if (v !== on) turn(v) }
    readonly property Connections gone: Connections { target: Windows; function onListChanged() { const o = {}; for (const k in g.off) if (Windows.list.some(x => x.appId === k)) o[k] = 1; if (Object.keys(o).length !== Object.keys(g.off).length) g.off = o } }
    // ---- frames per second
    readonly property bool counting: on && Config.gameFps === true
    onCountingChanged: fps = -1
    readonly property Timer count: Timer { interval: 1000; repeat: true; running: g.counting; triggeredOnStart: true; onTriggered: Sys.wm("nexos/fps", {}, r => g.fps = r && r.fps !== undefined && g.isGame({ appId: r.app || "" }) ? r.fps : -1) }
    readonly property Fps meter: Fps { game: g }
    Component.onCompleted: Sys.wm("nexos/awake", { on: false })   // in case the shell was started again in the middle of a game
    Component.onDestruction: if (profile) Sys.spawn(["powerprofilesctl", "set", profile])
}
