pragma Singleton
import QtQuick
QtObject {
    readonly property bool dark: Config.dark === true
    readonly property color accent: Config.accent
    readonly property string font: Config.font || "Inter"
    readonly property bool buttonsRight: Config.buttonsSide === "right"
    readonly property string buttons: Config.buttonsStyle || "color"
    readonly property bool solid: !Config.glass || Config.lite
    readonly property bool still: Config.reduceMotion === true
    property string moment: ""              // set by the shell every ten minutes, for wallpapers that change with the time
    readonly property string paperNow: wallpaper.startsWith("living:") ? wallpaper + "@" + moment : wallpaper
    readonly property string wallpaper: Config.wallpaperAuto && dark ? Config.wallpaperDark : Config.wallpaper
    readonly property color bg: dark ? "#1D1F26" : "#F5F6F9"
    readonly property color side: dark ? "#25272F" : "#E9EBF1"
    readonly property color card: dark ? "#2A2D36" : "#FFFFFF"
    readonly property color text: dark ? "#F1F3F8" : "#1C2028"
    readonly property color sub: dark ? "#9DA4B4" : "#6A7182"
    readonly property color line: dark ? "#17FFFFFF" : "#14000000"
    readonly property color hover: dark ? "#14FFFFFF" : "#0D000000"
    readonly property color press: dark ? "#24FFFFFF" : "#1A000000"
    readonly property color field: dark ? "#1A1C23" : "#EEF0F4"
    readonly property color glass: dark ? (solid ? "#F5242730" : "#A61E212A") : (solid ? "#F7F6F8FB" : "#A8F6F8FC")
    readonly property color tile: dark ? (solid ? "#FF323642" : "#2EFFFFFF") : (solid ? "#FFFFFFFF" : "#8CFFFFFF")
    readonly property color edge: dark ? "#2BFFFFFF" : "#80FFFFFF"
    readonly property color rim: dark ? "#66000000" : "#22000000"
    readonly property color good: "#22B573"
    readonly property color bad: "#EB4D4B"
    readonly property color warn: "#EF9A1D"
    readonly property var accents: [["Blue", "#2F7DF6"], ["Mint", "#12A98A"], ["Violet", "#7A5CF5"], ["Coral", "#F2604F"], ["Amber", "#E08A12"], ["Rose", "#E44C8A"], ["Graphite", "#667085"]]
    // Everything that makes up a look. Picking a look sets these, saving one keeps them.
    readonly property var lookKeys: ["dark", "accent", "accentAuto", "wallpaper", "wallpaperDark", "wallpaperAuto", "wallpaperFit", "glass", "dockSide", "dockStyle", "dockSize", "dockGap", "dockMark", "dockMagnify", "dockZoom", "barStyle", "barMenus", "barClock", "buttonsSide", "buttonsStyle", "corners", "shadow", "slimTitles", "font"]
    readonly property var lookBase: ({ dark: false, accent: "#2F7DF6", accentAuto: false, wallpaperAuto: true, wallpaperFit: "fill", glass: true, dockSide: "bottom", dockStyle: "float", dockSize: 54, dockGap: 12, dockMark: "dot", dockMagnify: true, dockZoom: 1.7, barStyle: "glass", barMenus: true, barClock: "right", buttonsSide: "left", buttonsStyle: "color", corners: 12, shadow: "soft", slimTitles: false, font: "Inter" })
    function paper(n) { return "/usr/share/backgrounds/nexos/" + n + ".jpg" }
    readonly property var looks: [
        { name: "Nexos", set: { wallpaper: paper("Flow Light"), wallpaperDark: paper("Flow Dark") } },
        { name: "Midnight", set: { dark: true, accent: "#7A5CF5", wallpaper: paper("Nexus"), wallpaperDark: paper("Nexus"), barStyle: "clear", dockMark: "line" } },
        { name: "Sunset", set: { dark: true, accent: "#F2604F", wallpaper: paper("Sunset"), wallpaperDark: paper("Sunset"), barStyle: "clear" } },
        { name: "Forest", set: { dark: true, accent: "#1F9D6B", wallpaper: paper("Forest"), wallpaperDark: paper("Forest"), dockSide: "left", dockSize: 48 } },
        { name: "Candy", set: { accent: "#E44C8A", wallpaper: paper("Candy"), wallpaperDark: paper("Candy"), corners: 20, dockSize: 60, barStyle: "clear" } },
        { name: "Ocean", set: { accent: "#0E8FB3", wallpaper: paper("Ocean"), wallpaperDark: paper("Ocean"), barClock: "center" } },
        { name: "Mono", set: { dark: true, accent: "#667085", wallpaper: paper("Mono"), wallpaperDark: paper("Mono"), buttonsStyle: "symbols", corners: 6, dockMark: "line", dockSize: 44, barStyle: "solid", dockMagnify: false } },
        { name: "Desk", set: { wallpaper: paper("Ocean"), wallpaperDark: paper("Flow Dark"), dockStyle: "edge", dockSize: 40, dockGap: 10, dockMark: "line", dockMagnify: false, buttonsSide: "right", buttonsStyle: "symbols", corners: 8 } }]
    function useLook(o) { Config.merge(Object.assign({}, lookBase, o)) }
    function readLook() { const v = {}; for (const k of lookKeys) v[k] = Config[k]; return v }
    function emo(s) { return String(s).replace(/\ufe0f(?=\u200d)/g, "") } // joined emoji only join without this invisible sign
    function a(c, o) { return Qt.rgba(c.r, c.g, c.b, o) }
    function t(ms) { return still ? 0 : ms / Math.max(0.3, Config.animSpeed || 1) }
}
