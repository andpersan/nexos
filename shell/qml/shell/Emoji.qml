import QtQuick
import QtQuick.Controls.Basic
import "../common"
// Every emoji, with search. A click types it where you were.
Sheet {
    id: w
    property var groups: []
    property string group: ""
    property int sel: 0
    property var hover: null
    readonly property var recent: Config.emojiRecent || []
    onShown: { groups = JSON.parse(Sys.read(":/emoji.json")); group = recent.length ? "Recent" : groups[0][0]; q.forceActiveFocus() }
    readonly property var hits: {
        const s = q.text.trim().toLowerCase(); if (!groups.length) return []
        if (!s) return group === "Recent" ? recent.map(e => { for (const g of groups) for (const x of g[1]) if (x[0] === e) return x; return [e, "", ""] }) : (groups.find(g => g[0] === group) || [0, []])[1]
        const ws = s.split(/\s+/), a = [], b = []; for (const g of groups) for (const x of g[1]) { const n = x[1].toLowerCase(), all = n + " " + x[2]; if (!ws.every(k => all.indexOf(k) >= 0)) continue; (n.startsWith(s) || (" " + n).indexOf(" " + s) >= 0 ? a : b).push(x) } return a.concat(b).slice(0, 180) }
    onHitsChanged: { sel = 0; gv.positionViewAtBeginning() }
    function use(x) { if (!x) return; Config.set("emojiRecent", [x[0]].concat(recent.filter(e => e !== x[0])).slice(0, 36)); const s = shell; close(() => s.typeText(x[0])) }
    panel.width: 9 * 46 + 24; panel.height: 430
    Sym { x: 18; y: 17; name: "search"; s: 20; color: Theme.sub }
    TextField { id: q; x: 46; y: 6; width: parent.width - 60; height: 44; font.family: Theme.font; font.pixelSize: 17; color: Theme.text; placeholderText: "Search emoji"; placeholderTextColor: Theme.sub; selectionColor: Theme.accent; background: null; verticalAlignment: TextInput.AlignVCenter
        function go(n) { w.sel = Math.max(0, Math.min(w.hits.length - 1, w.sel + n)); gv.positionViewAtIndex(w.sel, GridView.Contain) }
        Keys.onReturnPressed: w.use(w.hits[w.sel]); Keys.onDownPressed: go(9); Keys.onUpPressed: go(-9); Keys.onLeftPressed: e => { if (text) e.accepted = false; else go(-1) } Keys.onRightPressed: e => { if (text && cursorPosition < text.length) e.accepted = false; else go(1) } Keys.onTabPressed: { const l = tabs.model, i = l.findIndex(t => t[0] === w.group); w.group = l[(i + 1) % l.length][0] } }
    Rectangle { y: 55; x: 12; width: parent.width - 24; height: 1; color: Theme.line }
    GridView {
        id: gv; x: 12; y: 62; width: 9 * 46; height: 276; clip: true; cellWidth: 46; cellHeight: 46; model: w.hits; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 100; ScrollBar.vertical: ScrollBar {}
        delegate: Item { id: c; required property var modelData; required property int index; width: 46; height: 46
            Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 10; color: w.sel === c.index ? Theme.press : "transparent" }
            Text { anchors.centerIn: parent; text: Theme.emo(c.modelData[0]); font.family: "Noto Color Emoji"; font.pixelSize: 27; scale: m.pressed ? .85 : 1 }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onPositionChanged: w.sel = c.index; onClicked: w.use(c.modelData) } } }
    Txt { visible: w.hits.length === 0; x: 0; y: 180; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Nothing found."; color: Theme.sub }
    Txt { x: 18; y: 344; width: parent.width - 36; text: { const x = w.hits[w.sel]; return x ? x[1][0].toUpperCase() + x[1].slice(1) : "" } color: Theme.sub; font.pixelSize: 12 }
    Rectangle { y: 368; x: 12; width: parent.width - 24; height: 1; color: Theme.line }
    Row { x: 12; y: 376; spacing: 1
        Repeater { id: tabs; model: (w.recent.length ? [["Recent", "🕘"]] : []).concat(w.groups.map((g, i) => [g[0], ["😀", "👋", "🐻", "🍔", "🚗", "⚽", "💡", "❤️", "🏁"][i]]))
            Rectangle { id: t; required property var modelData; width: (w.panel.width - 24) / tabs.count - 1; height: 42; radius: 10; color: w.group === modelData[0] && !q.text ? Theme.press : tm.containsMouse ? Theme.hover : "transparent"; Text { anchors.centerIn: parent; text: t.modelData[1]; font.family: "Noto Color Emoji"; font.pixelSize: 21; opacity: w.group === t.modelData[0] ? 1 : .75 } MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { q.text = ""; w.group = t.modelData[0]; q.forceActiveFocus() } } Accessible.name: modelData[0] } } }
}
