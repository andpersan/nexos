import QtQuick
import QtQuick.Controls.Basic
import Nexos.Native
import "../common"
// Every emoji, letter and sign, with search. A click types it where you were.
Sheet {
    id: w
    property var groups: []
    property string group: ""
    property int sel: 0
    property point at: Qt.point(-1, -1)      // where the pointer is: only when it moves does it choose
    property string hover: ""
    property string kind: "latin"            // which letters and signs
    readonly property var kinds: [["latin", "é", "Letters with accents"], ["punct", "«»", "Punctuation"], ["money", "€", "Money"], ["arrows", "→", "Arrows"], ["math", "√", "Math"], ["numbers", "½", "Numbers and fractions"], ["fancy", "𝓐", "Fancy letters"], ["shapes", "★", "Shapes and stars"], ["greek", "Ω", "Greek"], ["cyrillic", "Я", "Cyrillic"]]
    property bool all: false                 // the big list is only read when it's needed
    Loader { id: cl; active: w.all; sourceComponent: Chars {} }
    readonly property var chars: cl.item
    Timer { running: true; interval: 260; onTriggered: w.all = true }
    function look(e) { for (const g of groups) for (const x of g[1]) if (x[0] === e) return x; return chars ? chars.entry(e) : [e, "", e, ""] }
    onGroupChanged: if (group === "Signs") all = true
    readonly property var recent: Config.emojiRecent || []
    onShown: { groups = JSON.parse(Sys.read(":/emoji.json")); group = recent.length ? "Recent" : groups[0][0]; q.forceActiveFocus() }
    readonly property var hits: {
        const s = q.text.trim().toLowerCase(); if (!groups.length) return []
        if (!s) return group === "Recent" ? recent.map(look) : group === "Signs" ? (chars ? chars.take(kind, 5000) : []) : (groups.find(g => g[0] === group) || [0, []])[1]
        const ws = s.split(/\s+/), a = [], b = [], best = [], good = [], w1 = new RegExp("(^|[^a-z])" + s.replace(/[^a-z0-9 ]/g, ".") + "($|[^a-z])"); for (const g of groups) for (const x of g[1]) { const n = x[1].toLowerCase(), all = n + " " + x[2]; if (!ws.every(k => all.indexOf(k) >= 0)) continue; (w1.test(n) ? best : w1.test(all) ? good : n.startsWith(s) || (" " + n).indexOf(" " + s) >= 0 ? a : b).push(x) } const e = best.concat(good, a, b).slice(0, 180), had = new Set(e.map(x => x[0].replace("\ufe0f", ""))), c = chars ? chars.find(s, 240).filter(x => !had.has(x[0])) : []; return s.length === 1 ? c.concat(e) : best.concat(c.slice(0, 9), good, c.slice(9, 18), a, b, c.slice(18)).slice(0, 400) }
    onHitsChanged: { sel = 0; at = Qt.point(-1, -1); gv.positionViewAtBeginning() }
    function use(x) { if (!x) return; Config.set("emojiRecent", [x[0]].concat(recent.filter(e => e !== x[0])).slice(0, 36)); const s = shell; close(() => x[0] < " " ? Sys.copy(x[0]) : s.typeText(x[0])) }
    panel.width: 9 * 46 + 24; panel.height: 430
    Sym { x: 18; y: 17; name: "search"; s: 20; color: Theme.sub }
    TextField { id: q; x: 46; y: 6; width: parent.width - 60; height: 44; font.family: Theme.font; font.pixelSize: 17; color: Theme.text; placeholderText: "Search emoji, letters and signs"; placeholderTextColor: Theme.sub; selectionColor: Theme.accent; background: null; topPadding: Math.max(0, contentHeight - Math.ceil(font.pixelSize * 1.22)) - 24; bottomPadding: -24; verticalAlignment: TextInput.AlignVCenter
        function go(n) { w.sel = Math.max(0, Math.min(w.hits.length - 1, w.sel + n)); gv.positionViewAtIndex(w.sel, GridView.Contain) }
        Keys.onReturnPressed: w.use(w.hits[w.sel]); Keys.onDownPressed: go(9); Keys.onUpPressed: go(-9); Keys.onLeftPressed: e => { if (text) e.accepted = false; else go(-1) } Keys.onRightPressed: e => { if (text && cursorPosition < text.length) e.accepted = false; else go(1) } Keys.onTabPressed: { const l = tabs.model, i = l.findIndex(t => t[0] === w.group); w.group = l[(i + 1) % l.length][0] } }
    Rectangle { y: 55; x: 12; width: parent.width - 24; height: 1; color: Theme.line }
    GridView {
        id: gv; readonly property bool signs: w.group === "Signs" && !q.text; x: 12; y: signs ? 98 : 62; width: 9 * 46; height: signs ? 240 : 276; clip: true; cellWidth: 46; cellHeight: 46; model: w.hits; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 100; ScrollBar.vertical: ScrollBar {}
        delegate: Item { id: c; required property var modelData; required property int index; width: 46; height: 46
            Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 10; color: w.sel === c.index ? Theme.press : "transparent" }
            Text { visible: !sign || !c.modelData[3]; anchors.centerIn: parent; readonly property bool sign: c.modelData.length > 3; text: sign ? c.modelData[2] : Theme.emo(c.modelData[0]); textFormat: Text.PlainText; color: Theme.text; font.family: sign ? Theme.font : "Noto Color Emoji"; font.pixelSize: sign ? 23 : 27; scale: (m.pressed ? .85 : 1) * Math.min(1, 40 / Math.max(1, implicitWidth)) }
            Txt { visible: c.modelData.length > 3 && !!c.modelData[3]; anchors.centerIn: parent; text: c.modelData[3] || ""; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.sub }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onPositionChanged: m => { const p = mapToItem(null, m.x, m.y); if (w.at.x >= 0 && (p.x !== w.at.x || p.y !== w.at.y)) w.sel = c.index; w.at = p } onClicked: w.use(c.modelData) } } }
    Row { visible: gv.signs; x: 12; y: 62; spacing: 2
        Repeater { model: w.kinds.concat([["all", "•••", "All characters"]])
            Rectangle { id: kd; required property var modelData; width: 36; height: 30; radius: 9; color: w.kind === modelData[0] ? Theme.accent : km.containsMouse ? Theme.hover : "transparent"; Txt { anchors.centerIn: parent; text: kd.modelData[1]; font.pixelSize: 15; color: w.kind === kd.modelData[0] ? "#FFFFFF" : Theme.text } MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; onContainsMouseChanged: w.hover = containsMouse ? kd.modelData[2] : ""; onClicked: { if (kd.modelData[0] === "all") { const s = shell; w.close(() => s.start("nexos-characters")) } else w.kind = kd.modelData[0]; q.forceActiveFocus() } } Accessible.name: modelData[2] } } }
    Txt { visible: w.hits.length === 0 && (w.all || !!q.text); x: 0; y: 180; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Nothing found."; color: Theme.sub }
    Txt { x: 18; y: 344; width: parent.width - 36; text: { if (w.hover) return w.hover; const x = w.hits[w.sel]; if (!x) return ""; if (x[1]) return x[1][0].toUpperCase() + x[1].slice(1); const i = w.chars ? w.chars.info(w.chars.code(x[0])) : null; return i ? i.name + (i.meaning ? ": " + i.meaning : "") : "" } color: Theme.sub; font.pixelSize: 12 }
    Rectangle { y: 368; x: 12; width: parent.width - 24; height: 1; color: Theme.line }
    Row { x: 12; y: 376; spacing: 1
        Repeater { id: tabs; model: (w.recent.length ? [["Recent", "🕘"]] : []).concat(w.groups.map((g, i) => [g[0], ["😀", "👋", "🐻", "🍔", "🚗", "⚽", "💡", "❤️", "🏁"][i]]), [["Signs", "é", 1]])
            Rectangle { id: t; required property var modelData; width: (w.panel.width - 24) / tabs.count - 1; height: 42; radius: 10; color: w.group === modelData[0] && !q.text ? Theme.press : tm.containsMouse ? Theme.hover : "transparent"; Text { anchors.centerIn: parent; text: t.modelData[1]; font.family: t.modelData[2] ? Theme.font : "Noto Color Emoji"; color: Theme.text; font.weight: Font.DemiBold; font.pixelSize: 21; opacity: w.group === t.modelData[0] ? 1 : .75 } MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { q.text = ""; w.group = t.modelData[0]; q.forceActiveFocus() } } Accessible.name: modelData[2] ? "Letters and signs" : modelData[0] } } }
}
