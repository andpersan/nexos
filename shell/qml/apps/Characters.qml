import QtQuick
import QtQuick.Controls.Basic
import Nexos.Native
import "../common"
// Every letter and sign there is: look it up, copy it, or put a few together
AppWindow {
    id: w; width: 1000; height: 660; minimumWidth: 780; minimumHeight: 480; title: "Characters"
    property string group: "latin"; property int code: -1; property bool copied: false
    readonly property var fav: Config.charsFav || []
    readonly property var i: code < 0 ? null : ch.info(code)
    readonly property var near: { const t = q.text.trim().toLowerCase(); return t.length < 3 ? [] : ch.groups.filter(g => (" " + (g.name + " " + g.also).toLowerCase().replace(/[():]/g, " ")).indexOf(" " + t) >= 0).slice(0, 4) }
    readonly property var like: code < 0 ? [] : ch.like(code)
    function open(t) { t = String(t || "").trim(); if (ch.groups.some(g => g.id === t)) { q.text = ""; go(t) } else if (t && t !== "raise") { q.text = t; q.forceActiveFocus() } }
    function go(g) { group = g; q.text = ""; if (g !== "fav") { ch.group = g; code = ch.at(0) } else code = fav.length ? ch.code(fav[0]) : -1; grid.currentIndex = 0; grid.positionViewAtBeginning(); const n = gl.model.findIndex(x => x.id === g); if (n > 3) gl.positionViewAtIndex(n, ListView.Contain); else gl.positionViewAtBeginning() }
    function copy(t) { if (!t) return; Sys.copy(t); copied = true; ct.restart() }
    function add() { if (code < 0) return; line.insert(line.cursorPosition, ch.text(code)) }
    function star() { if (!i) return; const t = i.text; Config.set("charsFav", fav.indexOf(t) >= 0 ? fav.filter(x => x !== t) : fav.concat([t])) }
    function show(c) { const r = ch.rowOf(c); code = c; if (r >= 0 && group !== "fav") { grid.currentIndex = r; grid.positionViewAtIndex(r, GridView.Contain) } }
    Timer { id: ct; interval: 1300; onTriggered: w.copied = false }
    Chars { id: ch; group: "latin"; query: q.text; onQueryChanged: { grid.currentIndex = 0; grid.positionViewAtBeginning() } }
    Component.onCompleted: { code = ch.at(0); open(Args.join(" ")); if (!q.text) grid.forceActiveFocus() }
    Connections { target: Sys; function onMessage(t) { w.open(t) } }
    Shortcut { sequences: [StandardKey.Find]; onActivated: { q.forceActiveFocus(); q.selectAll() } }

    Rectangle { id: side; width: 256; height: parent.height; color: Theme.side; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Field { id: q; x: 12; y: 46; width: parent.width - 25; icon: "search"; placeholderText: "Name, meaning or number"; Keys.onDownPressed: grid.forceActiveFocus(); Keys.onReturnPressed: { grid.forceActiveFocus(); if (!ch.count && w.near.length) w.go(w.near[0].id); else w.add() } Keys.onEscapePressed: text = ""; onTextChanged: { if (text && w.group === "fav") w.group = ch.group; Qt.callLater(() => { if (q.text.trim()) w.code = ch.at(0) }) } }
        ListView { id: gl; y: 88; width: parent.width - 1; height: parent.height - 88; clip: true; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {} bottomMargin: 10; model: { const l = [{ id: "fav", name: "Favorites", look: "★" }]; let was = ""; for (const g of ch.groups) { if (g.section !== was) l.push({ id: "", name: was = g.section, look: "" }); l.push(g) } return l }
            delegate: Item { id: g; required property var modelData; readonly property bool on: w.group === modelData.id && !q.text; width: gl.width; height: 30
                Txt { visible: !g.modelData.id; x: 20; y: 8; height: 20; text: g.modelData.name; color: Theme.sub; font.pixelSize: 11; font.weight: Font.DemiBold }
                Rectangle { anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; radius: 8; color: g.on ? Theme.accent : gm.containsMouse ? Theme.hover : "transparent" }
                Text { visible: !!g.modelData.id; x: 14; width: 28; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: g.modelData.look; font.family: g.modelData.id === "emoji" ? "Noto Color Emoji" : Theme.font; font.pixelSize: 15; color: g.on ? "#FFFFFF" : Theme.text; clip: true; textFormat: Text.PlainText }
                Txt { visible: !!g.modelData.id; x: 46; width: parent.width - 102; height: parent.height; text: g.modelData.name; color: g.on ? "#FFFFFF" : Theme.text; font.weight: Font.Medium } Txt { anchors.right: parent.right; anchors.rightMargin: 20; height: parent.height; text: !g.modelData.id ? "" : Number(g.modelData.id === "fav" ? w.fav.length : g.modelData.n).toLocaleString(Qt.locale("en_US"), "f", 0); font.pixelSize: 11; color: g.on ? "#D9FFFFFF" : Theme.sub }
                MouseArea { id: gm; anchors.fill: parent; enabled: !!g.modelData.id; hoverEnabled: true; onClicked: { w.go(g.modelData.id); grid.forceActiveFocus() } } } } }

    Item { id: mid; x: side.width; width: parent.width - x - panel.width; height: parent.height
        Txt { x: 22; y: 12; height: 28; width: parent.width - 40; font.pixelSize: 19; font.weight: Font.Bold; text: q.text.trim() ? "“" + q.text.trim() + "”" : w.group === "fav" ? "Favorites" : (ch.groups.find(g => g.id === w.group) || { name: "" }).name }
        GridView { id: grid; readonly property int n: Math.max(1, Math.floor((parent.width - 38) / 54)); x: 14; y: w.near.length ? 88 : 50; width: parent.width - 28; height: parent.height - y - 62; clip: true; cellWidth: Math.floor((parent.width - 38) / n); cellHeight: 54; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 200; ScrollBar.vertical: ScrollBar {}
            model: w.group === "fav" && !q.text ? w.fav.map(t => { const x = ch.info(ch.code(t)); return { code: x.code, look: x.look, tag: x.tag, emoji: x.emoji } }) : ch
            Keys.onReturnPressed: w.add(); Keys.onEscapePressed: q.text = ""; Keys.onPressed: e => { if (e.matches(StandardKey.Copy)) { w.copy(w.i ? w.i.text : ""); e.accepted = true } else if (e.key === Qt.Key_Home) { currentIndex = 0; e.accepted = true } else if (e.key === Qt.Key_End) { currentIndex = count - 1; e.accepted = true } else if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) { const n = grid.n * Math.floor(height / 54); currentIndex = Math.max(0, Math.min(count - 1, currentIndex + (e.key === Qt.Key_PageDown ? n : -n))); e.accepted = true } else if (e.text > " " && !(e.modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.AltModifier))) { const t = e.text; q.forceActiveFocus(); q.text = t; e.accepted = true } }
            onCurrentIndexChanged: if (activeFocus && currentItem) w.code = currentItem.c
            delegate: Item { id: d; required property int index; required property var model; readonly property var m: model.modelData || model; readonly property int c: m.code; readonly property bool on: w.code === c; width: grid.cellWidth; height: 54
                Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 11; color: d.on ? Theme.accent : dm.containsMouse ? Theme.hover : "transparent"; border.width: d.on ? 0 : 1; border.color: Theme.line }
                Text { visible: !d.m.tag; anchors.centerIn: parent; text: d.m.look; textFormat: Text.PlainText; color: d.on ? "#FFFFFF" : Theme.text; font.family: d.m.emoji ? "Noto Color Emoji" : Theme.font; font.pixelSize: 24; width: Math.min(implicitWidth, 50); clip: implicitWidth > 50; scale: implicitWidth > 46 ? 46 / implicitWidth : 1 }
                Txt { visible: !!d.m.tag; anchors.centerIn: parent; text: d.m.tag; font.pixelSize: d.m.tag.length > 5 ? 9 : 11; font.weight: Font.DemiBold; color: d.on ? "#FFFFFF" : Theme.sub }
                MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: { grid.forceActiveFocus(); grid.currentIndex = d.index; w.code = d.c } onDoubleClicked: w.add() } } }
        Row { visible: w.near.length > 0; x: 18; y: 48; spacing: 6; Repeater { model: w.near; Btn { required property var modelData; implicitHeight: 32; text: modelData.look + "   " + modelData.name; onClicked: { w.go(modelData.id); grid.forceActiveFocus() } } } }
        Txt { visible: grid.count === 0; y: 180; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.sub; text: w.near.length ? "" : w.group === "fav" && !q.text ? "Press the star to keep a character here." : "Nothing found." }
        Rectangle { y: parent.height - 62; width: parent.width; height: 1; color: Theme.line }
        Field { id: line; x: 16; y: parent.height - 47; width: parent.width - 32 - cp.width - 8; font.pixelSize: 15; placeholderText: "Double-click characters to put them together here"; onAccepted: w.copy(text) }
        Btn { id: cp; anchors.right: parent.right; anchors.rightMargin: 16; y: parent.height - 46; enabled: !!line.text; text: "Copy text"; onClicked: w.copy(line.text) } }

    Rectangle { id: panel; anchors.right: parent.right; width: 264; height: parent.height; color: Theme.side; Rectangle { width: 1; height: parent.height; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Flickable { visible: !!w.i; y: 44; width: parent.width; height: parent.height - 44; contentHeight: col.height + 24; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: col; x: 18; width: parent.width - 36; spacing: 12
                Rectangle { width: parent.width; height: 158; radius: 14; color: Theme.card; border.width: 1; border.color: Theme.line; clip: true
                    Text { visible: !!w.i && !w.i.tag; anchors.centerIn: parent; text: w.i ? w.i.look : ""; textFormat: Text.PlainText; color: Theme.text; font.family: w.i && w.i.emoji ? "Noto Color Emoji" : Theme.font; font.pixelSize: 88; scale: Math.min(1, 200 / Math.max(1, implicitWidth), 140 / Math.max(1, implicitHeight)) }
                    Txt { visible: !!w.i && !!w.i.tag; anchors.centerIn: parent; text: w.i ? w.i.tag : ""; font.pixelSize: 30; font.weight: Font.DemiBold; color: Theme.sub } }
                Txt { width: parent.width; text: w.i ? w.i.name : ""; font.pixelSize: 15; font.weight: Font.DemiBold; wrapMode: Text.WordWrap; maximumLineCount: 4 }
                Txt { visible: !!text; width: parent.width; text: w.i ? [w.i.reading, w.i.meaning].filter(x => x).join(": ") : ""; wrapMode: Text.WordWrap; maximumLineCount: 5 }
                Row { width: parent.width; spacing: 8; Btn { width: parent.width - 42; primary: true; icon: w.copied ? "check" : "clip"; text: w.copied ? "Copied" : "Copy"; onClicked: w.copy(w.i.text) } Btn { width: 34; icon: "star"; readonly property bool on: !!w.i && w.fav.indexOf(w.i.text) >= 0; color: on ? "#EF9A1D" : (Theme.dark ? "#1FFFFFFF" : "#FFFFFF"); onClicked: w.star(); Accessible.name: "Favorite" } }
                Column { visible: w.like.length > 1; width: parent.width; spacing: 6; Txt { text: "Same letter"; color: Theme.sub; font.pixelSize: 11; font.weight: Font.DemiBold }
                    Flow { width: parent.width; spacing: 4; Repeater { model: w.like.slice(0, 48); Rectangle { id: lk; required property int modelData; width: 34; height: 34; radius: 9; color: w.code === modelData ? Theme.accent : lm.containsMouse ? Theme.hover : Theme.card; border.width: 1; border.color: Theme.line; Txt { anchors.centerIn: parent; text: ch.text(lk.modelData); font.pixelSize: 17; color: w.code === lk.modelData ? "#FFFFFF" : Theme.text } MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: w.code = lk.modelData; onDoubleClicked: w.add() } } } } }
                Column { width: parent.width; spacing: 5
                    component Fact: Item { id: f; property string k; property string v; visible: !!v; width: parent.width; height: Math.max(17, fv.height); Txt { text: f.k; color: Theme.sub; font.pixelSize: 12 } Txt { id: fv; x: 74; width: parent.width - x; text: f.v; font.pixelSize: 12; wrapMode: Text.WordWrap; maximumLineCount: 2 } }
                    Fact { k: "Number"; v: w.i ? w.i.number : "" } Fact { k: "Part of"; v: w.i ? w.i.block : "" } Fact { k: "Web pages"; v: w.i ? w.i.html : "" } } } } }
}
