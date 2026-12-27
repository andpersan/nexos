import QtQuick
import QtQuick.Layouts
import Nexos.Native
import "../common"
// Which app was in front for how long, and the limits for children
Scroll {
    id: v; pad: 24
    readonly property string dir: Sys.home + "/.local/share/nexos/usage"
    property int back: 0                 // weeks ago
    property int sel: -1                 // the chosen day, or -1 for the whole week
    property var days: []                // seven of them: { key, date, sum, d }
    property var kids: []
    function key(t) { return Qt.formatDate(t, "yyyy-MM-dd") }
    function load() { const l = [], t = new Date(); t.setHours(12, 0, 0, 0); t.setDate(t.getDate() - (t.getDay() + 6) % 7 - back * 7); for (let i = 0; i < 7; i++) { const x = new Date(t.getTime() + i * 86400000); let d = null; try { d = JSON.parse(Sys.read(dir + "/" + key(x) + ".json")) } catch (e) {} let s = 0; if (d && d.apps) for (const k in d.apps) s += d.apps[k]; else d = null; l.push({ key: key(x), date: x, sum: s, d: d }) } days = l }
    onBackChanged: { sel = -1; load() } Component.onCompleted: { load(); const t = key(new Date()); sel = days.findIndex(d => d.key === t); Sys.run(["sh", "-c", "for f in /var/lib/nexos/limits/*.json; do [ -r \"$f\" ] || continue; u=$(basename \"$f\" .json); echo \"$u|$(getent passwd \"$u\" | cut -d: -f5 | cut -d, -f1)|$(jq -c . \"$f\")|$(cat \"/var/lib/nexos/time/$u.json\" 2>/dev/null)\"; done"], (c, o) => { kids = o.trim().split("\n").filter(x => x).map(l => { const p = l.split("|"), j = x => { try { return JSON.parse(x) } catch (e) { return null } }; return { user: p[0], name: p[1] || p[0], rules: j(p[2]) || {}, time: j(p.slice(3).join("|")) } }) }) }
    Timer { interval: 30000; repeat: true; running: v.visible; onTriggered: v.load() }
    function span(s) { const m = Math.round(s / 60); return m < 1 ? (s > 0 ? "< 1 min" : "0 min") : m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "") }
    readonly property real most: Math.max(3600, ...days.map(d => d.sum)); readonly property int past: { const t = key(new Date()); return days.filter(d => d.key <= t).length }
    readonly property real total: sel >= 0 && days[sel] ? days[sel].sum : days.reduce((a, d) => a + d.sum, 0)
    readonly property var apps: { const s = {}, n = {}; for (const d of sel >= 0 ? [days[sel]] : days) if (d && d.d) for (const k in d.d.apps) { s[k] = (s[k] || 0) + d.d.apps[k]; n[k] = (d.d.names || {})[k] || k } return Object.keys(s).map(k => ({ id: k, name: Apps.get(k).name || n[k], icon: Apps.get(k).icon || "", sec: s[k] })).sort((a, b) => b.sec - a.sec).filter(a => a.sec >= 30).slice(0, 12) }
    component Hd: Txt { Layout.leftMargin: 4; Layout.bottomMargin: -8; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12 }
    ColumnLayout { width: parent.width; spacing: 16
        Rectangle { visible: Config.usage !== false; Layout.fillWidth: true; implicitHeight: 262; radius: 14; color: Theme.card; border.width: 1; border.color: Theme.line
            Txt { x: 20; y: 16; text: v.sel >= 0 && v.days[v.sel] ? (v.days[v.sel].key === v.key(new Date()) ? "Today" : Qt.formatDate(v.days[v.sel].date, "dddd, MMMM d")) : v.back === 0 ? "This week" : v.back === 1 ? "Last week" : "Week of " + (v.days[0] ? Qt.formatDate(v.days[0].date, "MMMM d") : ""); color: Theme.sub; font.weight: Font.DemiBold }
            Txt { x: 20; y: 36; text: v.span(v.total); font.pixelSize: 28; font.weight: Font.Bold } Txt { visible: v.sel < 0 && v.total > 0; x: 20; y: 72; color: Theme.sub; font.pixelSize: 12; text: "About " + v.span(v.total / Math.max(1, v.past)) + " a day" }
            Row { anchors.right: parent.right; anchors.rightMargin: 14; y: 14; spacing: 6; Btn { icon: "chevron-left"; implicitWidth: 32; onClicked: v.back++ } Btn { icon: "chevron-right"; implicitWidth: 32; enabled: v.back > 0; onClicked: v.back-- } Btn { text: "Week"; visible: v.sel >= 0; onClicked: v.sel = -1 } }
            // one color, thin bars, the scale on the left
            Item { id: ch; x: 20; y: 100; width: parent.width - 40; height: 142; readonly property real peak: Math.ceil(v.most / 3600 / 2) * 2 * 3600; readonly property real h: 112
                Repeater { model: 3; Item { required property int index; width: ch.width; height: 1; y: ch.h * index / 2; Rectangle { width: parent.width - 34; height: 1; color: Theme.line } Txt { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: Theme.sub; font.pixelSize: 10; text: Math.round(ch.peak * (1 - index / 2) / 3600) + " h" } } }
                Row { width: parent.width - 34; height: parent.height; Repeater { model: v.days; Item { id: b; required property var modelData; required property int index; readonly property bool on: v.sel === index; readonly property bool today: modelData.key === v.key(new Date()); width: (ch.width - 34) / 7; height: ch.height
                    Rectangle { id: br; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(26, parent.width * .5); height: Math.max(b.modelData.sum > 0 ? 3 : 0, ch.h * b.modelData.sum / ch.peak); y: ch.h - height; topLeftRadius: Math.min(4, height); topRightRadius: topLeftRadius; color: v.sel < 0 || b.on ? Theme.accent : Theme.a(Theme.accent, bm.containsMouse ? .6 : .35); Behavior on height { NumberAnimation { duration: Theme.t(350); easing.type: Easing.OutCubic } } Behavior on color { ColorAnimation { duration: 120 } } }
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; y: ch.h + 8; text: Qt.formatDate(b.modelData.date, "ddd"); font.pixelSize: 12; font.weight: b.today ? Font.Bold : Font.Normal; color: b.on || b.today ? Theme.text : Theme.sub }
                    Rectangle { visible: bm.containsMouse; z: 5; anchors.horizontalCenter: parent.horizontalCenter; y: Math.max(-8, br.y - 30); width: tl.implicitWidth + 18; height: 24; radius: 7; color: "#F0262B36"; Txt { id: tl; anchors.centerIn: parent; text: v.span(b.modelData.sum); color: "#FFFFFF"; font.pixelSize: 12 } } MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: v.sel = b.on ? -1 : b.index } } } } } }
        Hd { visible: Config.usage !== false && v.apps.length > 0; text: "Apps" }
        Card { visible: Config.usage !== false && v.apps.length > 0; Repeater { model: v.apps; Item { id: ar; required property var modelData; required property int index; Layout.fillWidth: true; implicitHeight: 46; AppIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; s: 28; icon: ar.modelData.icon || "application-x-executable" } Txt { x: 54; y: 7; width: parent.width - 170; text: ar.modelData.name } Rectangle { x: 54; y: 29; width: parent.width - 170; height: 5; radius: 2.5; color: Theme.hover; Rectangle { height: 5; radius: 2.5; width: Math.max(5, parent.width * ar.modelData.sec / v.apps[0].sec); color: Theme.accent } } Txt { anchors.right: parent.right; anchors.rightMargin: 16; height: parent.height; text: v.span(ar.modelData.sec); color: Theme.sub } Rectangle { visible: ar.index < v.apps.length - 1; anchors.bottom: parent.bottom; x: 54; width: parent.width - x; height: 1; color: Theme.line } } } }
        Repeater { model: v.kids; Limits { required property var modelData; kid: modelData; page: v } }
        Card { Row_ { text: "Keep track of screen time"; sub: "Only on this computer, for a bit more than a year"; last: true; Toggle { on: Config.usage !== false; onToggled: x => Config.set("usage", x) } } }
        Card { visible: !v.kids.length && Sys.user !== "guest"; Row_ { icon: "users"; tint: "#12A98A"; text: "Limits for children"; sub: "Add a child under Users, then set their time and bedtime here"; last: true; Btn { text: "Users"; onClicked: Sys.run(["nexos", "settings", "people"]) } } } }
}
