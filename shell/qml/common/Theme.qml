pragma Singleton
import QtQuick
QtObject {
    readonly property bool dark: Config.dark === true
    readonly property color accent: Config.accent
    readonly property bool solid: !Config.glass || Config.lite
    readonly property bool still: Config.reduceMotion === true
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
    function a(c, o) { return Qt.rgba(c.r, c.g, c.b, o) }
    function t(ms) { return still ? 0 : ms / Math.max(0.3, Config.animSpeed || 1) }
}
