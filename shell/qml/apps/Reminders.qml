import QtQuick
import QtQuick.Controls.Basic
import Nexos.Native
import "../common"
import "../common/cal.js" as Cal
import "../shell/nesu.js" as Mind
// Things to do, in lists, with a nudge at the right time. Nesu writes in the same place.
AppWindow {
    id: w; width: 860; height: 600; minimumWidth: 640; minimumHeight: 420; title: "Reminders"
    property string at: "today"             // today, planned, all, done or a list's id
    property string pick: ""                // the one whose details are open
    readonly property bool h24: Config.clock24 === true
    Keep { id: db; path: Sys.home + "/.local/share/nexos/reminders.json"; base: Cal.LISTS() }
    readonly property var lists: db.value.lists
    readonly property var items: db.value.items
    readonly property var cur: lists.find(l => l.id === at) || null
    function put(items_, lists_) { db.put({ lists: lists_ || lists, items: items_ || items }) }
    function set(id, o) { put(items.map(i => i.id === id ? Object.assign({}, i, o) : i)) }
    readonly property double eod: +Cal.plus(Cal.start(Sys.now), 1)
    function sel(k) { const open = items.filter(i => !i.done); return k === "today" ? open.filter(i => i.at && i.at < eod) : k === "planned" ? open.filter(i => i.at) : k === "all" ? open : k === "done" ? items.filter(i => i.done) : open.filter(i => i.list === k) }
    readonly property var shown: { const l = sel(at).slice(); return at === "done" ? l.sort((a, b) => b.done - a.done).slice(0, 200) : at === "today" || at === "planned" ? l.sort((a, b) => a.at - b.at) : l }
    function tick(i) { if (i.done) { set(i.id, { done: 0 }); return } if (i.rep && i.at) { set(i.id, { at: Cal.next(i.at, i.rep, Math.max(i.at, Date.now())) || i.at }); if (Config.uiSounds !== false) Sys.sound("text"); return } gone = gone.concat([i.id]); fade.restart() }
    property var gone: []                   // just ticked: they stay a moment, so a slip can be undone
    Timer { id: fade; interval: 900; onTriggered: { const g = w.gone; w.gone = []; w.put(w.items.map(i => g.indexOf(i.id) >= 0 ? Object.assign({}, i, { done: Date.now() }) : i)) } }
    onClosing: if (fade.running) { fade.stop(); fade.triggered() }
    function add(t) { t = t.trim(); if (!t) return; const m = Mind.moment(Mind.norm(t), new Date(), "reminder"), ok = m && !m.past; let k = ok ? Mind.what(t.replace(/^remind me (?:to |about )?/i, ""), Object.assign({}, m, { rest: m.rest.replace(/^remind me (?:to |about )?/, "") })) : Mind.cap(t); if (!k) k = Mind.cap(t)
        const list = cur ? cur.id : (lists[0] || { id: "todo" }).id, a = ok ? +m.at : at === "today" ? +new Date(eod - 1) : 0, x = { id: Cal.uid(), list: list, text: k, at: a, rep: ok && m.rep ? { f: "w", n: 1, days: m.rep } : null, done: 0 }; if (!ok && at === "today") { const n = new Date(); x.at = +new Date(n.getFullYear(), n.getMonth(), n.getDate(), Math.min(23, Math.max(n.getHours() + 1, 18))) } put(items.concat([x])) }
    function due(i) { const d = new Date(i.at), n = Cal.between(Sys.now, d); return (n === 0 ? "Today" : n === 1 ? "Tomorrow" : n === -1 ? "Yesterday" : Sys.fmt(d, Math.abs(n) < 7 ? "dddd" : "MMM d")) + ", " + Sys.fmt(d, h24 ? "HH:mm" : "h:mm AP") + (i.rep ? " · " + Cal.repText(i.rep) : "") }
    function tintOf(i) { return (lists.find(l => l.id === i.list) || { color: "#2F7DF6" }).color }

    Rectangle { id: side; width: 224; height: parent.height; color: Theme.side; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Grid { id: tiles; x: 12; y: 50; columns: 2; spacing: 8
            Repeater { model: [["today", "Today", "sun", "#2F7DF6"], ["planned", "Planned", "calendar", "#EB4D4B"], ["all", "All", "list", "#667085"], ["done", "Done", "check", "#22A565"]]
                Rectangle { id: ti; required property var modelData; readonly property bool on: w.at === modelData[0]; width: 96; height: 62; radius: 12; color: on ? modelData[3] : tm.containsMouse ? Theme.hover : Theme.card; border.width: on ? 0 : 1; border.color: Theme.line
                    Rectangle { x: 9; y: 8; width: 24; height: 24; radius: 12; color: ti.on ? "#33FFFFFF" : ti.modelData[3]; Sym { anchors.centerIn: parent; name: ti.modelData[2]; s: 14; color: "#FFFFFF" } }
                    Txt { visible: ti.modelData[0] !== "done"; anchors.right: parent.right; anchors.rightMargin: 11; y: 8; text: w.sel(ti.modelData[0]).length; font.pixelSize: 19; font.weight: Font.Bold; color: ti.on ? "#FFFFFF" : Theme.text } Txt { x: 10; y: 38; text: ti.modelData[1]; font.pixelSize: 12; font.weight: Font.DemiBold; color: ti.on ? "#FFFFFF" : Theme.sub }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: w.at = ti.modelData[0] } } } }
        Txt { x: 16; y: 194; text: "My lists"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.sub }
        Flickable { x: 8; y: 216; width: parent.width - 16; height: parent.height - y - 52; contentHeight: lc.height; clip: true
            Column { id: lc; width: parent.width; spacing: 1
                Repeater { model: w.lists; Rectangle { id: li; required property var modelData; readonly property bool on: w.at === modelData.id; width: lc.width; height: 34; radius: 8; color: on ? Theme.accent : lm.containsMouse || le.containsMouse ? Theme.hover : "transparent"
                    Rectangle { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: li.modelData.color; Sym { anchors.centerIn: parent; name: li.modelData.id === "shop" ? "list" : "checklist"; s: 12; color: "#FFFFFF" } } Txt { x: 36; width: parent.width - 80; height: parent.height; text: li.modelData.name; font.weight: Font.Medium; color: li.on ? "#FFFFFF" : Theme.text }
                    MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: w.at = li.modelData.id }
                    Txt { visible: !le.visible; anchors.right: parent.right; anchors.rightMargin: 12; height: parent.height; text: w.sel(li.modelData.id).length || ""; color: li.on ? "#D9FFFFFF" : Theme.sub; font.pixelSize: 12 }
                    Sym { visible: le.visible; anchors.right: parent.right; anchors.rightMargin: 11; anchors.verticalCenter: parent.verticalCenter; name: "edit"; s: 13; color: li.on ? "#FFFFFF" : Theme.sub } MouseArea { id: le; visible: lm.containsMouse || containsMouse; anchors.right: parent.right; width: 34; height: parent.height; hoverEnabled: true; onClicked: lp.show(li.modelData) } } } } }
        Btn { x: 10; width: parent.width - 20; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; flat: true; icon: "plus"; text: "New list"; onClicked: lp.show({ id: "", name: "", color: Cal.COLORS[w.lists.length % Cal.COLORS.length] }) } }

    Item { x: side.width; width: parent.width - x; height: parent.height
        Txt { id: tt; x: 24; y: 18; text: w.cur ? w.cur.name : ({ today: "Today", planned: "Planned", all: "All", done: "Done" })[w.at] || "Reminders"; font.pixelSize: 25; font.weight: Font.Bold; color: w.cur ? w.cur.color : Theme.text }
        Btn { visible: w.at === "done" && w.shown.length > 0; anchors.right: parent.right; anchors.rightMargin: 18 + w.endPad; y: 20; text: "Clear"; onClicked: w.put(w.items.filter(i => !i.done)) }
        ListView { id: lv; x: 14; y: 66; width: parent.width - 28; height: parent.height - 66 - 62; clip: true; model: w.shown; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle { id: it; required property var modelData; readonly property bool off: !!modelData.done || w.gone.indexOf(modelData.id) >= 0; readonly property bool open: w.pick === modelData.id; width: ListView.view.width; height: rowc.height; radius: 10; color: open ? Theme.card : hv.hovered ? Theme.hover : "transparent"; border.width: open ? 1 : 0; border.color: Theme.line
                HoverHandler { id: hv }
                Column { id: rowc; width: parent.width
                    Item { width: parent.width; height: it.modelData.at ? 52 : 42
                        Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 21; height: 21; radius: 10.5; color: it.off ? w.tintOf(it.modelData) : "transparent"; border.width: 2; border.color: it.off ? w.tintOf(it.modelData) : cm.containsMouse ? w.tintOf(it.modelData) : Theme.a(Theme.sub, .6); Sym { visible: it.off; anchors.centerIn: parent; name: "check"; s: 13; color: "#FFFFFF" } MouseArea { id: cm; anchors.fill: parent; anchors.margins: -9; hoverEnabled: true; onClicked: { if (w.gone.indexOf(it.modelData.id) >= 0) w.gone = w.gone.filter(x => x !== it.modelData.id); else w.tick(it.modelData) } } }
                        TextInput { id: ed; x: 46; y: it.modelData.at ? 9 : 12; width: parent.width - 46 - 76; clip: true; text: it.modelData.text; font.family: Theme.font; font.pixelSize: 14; font.strikeout: it.off; color: it.off ? Theme.sub : Theme.text; selectByMouse: true; selectionColor: Theme.accent; onEditingFinished: if (text.trim() && text !== it.modelData.text) w.set(it.modelData.id, { text: text.trim() }); onActiveFocusChanged: if (activeFocus) w.pick = it.modelData.id }
                        Txt { visible: !!it.modelData.at; x: 46; y: 28; width: parent.width - 120; text: it.modelData.at ? w.due(it.modelData) : ""; font.pixelSize: 12; color: !it.off && it.modelData.at < Date.now() ? Theme.bad : Theme.sub }
                        Row { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; visible: hv.hovered || it.open; Btn { flat: true; implicitWidth: 30; implicitHeight: 28; icon: "clock"; onClicked: w.pick = it.open ? "" : it.modelData.id } Btn { flat: true; implicitWidth: 30; implicitHeight: 28; icon: "trash"; onClicked: w.put(w.items.filter(x => x.id !== it.modelData.id)) } } }
                    // ---- when, how often, which list
                    Loader { active: it.open; width: parent.width; height: active && item ? item.height : 0; sourceComponent: Component { Item { width: it.width; height: 86
                        readonly property var i: it.modelData; readonly property date a: new Date(i.at || 0); function to(d) { w.set(i.id, { at: +d }) } function day(n, h) { const d = Cal.plus(Cal.start(new Date()), n); d.setHours(h); return d }
                        Row { x: 46; y: 4; spacing: 6; Repeater { model: [["No time", 0], ["This evening", 18], ["Tomorrow", 33], ["Next week", 24 * ((8 - new Date().getDay()) % 7 || 7) + 9]]; Btn { required property var modelData; implicitHeight: 27; text: modelData[0]; onClicked: { if (!modelData[1]) { w.set(i.id, { at: 0, rep: null }); return } parent.parent.to(parent.parent.day(Math.floor(modelData[1] / 24), modelData[1] % 24)) } } } }
                        Row { x: 46; y: 44; spacing: 6
                            Picker { width: 128; value: i.at ? Cal.key(a) : ""; options: { const l = i.at ? [] : [["", "Day"]], s = i.at && a < Cal.start(new Date()) ? [[Cal.key(a), Sys.fmt(a, "ddd, MMM d")]] : []; for (let k = 0; k < 60; k++) { const d = Cal.plus(Cal.start(new Date()), k); l.push([Cal.key(d), k === 0 ? "Today" : k === 1 ? "Tomorrow" : Sys.fmt(d, "ddd, MMM d")]) } return s.concat(l) } onPicked: v => { if (!v) return; const d = Cal.day(v); if (i.at) d.setHours(a.getHours(), a.getMinutes()); else d.setHours(9); parent.parent.to(d) } }
                            Picker { width: 104; visible: !!i.at; value: a.getHours() * 60 + a.getMinutes(); options: { const l = [], c = a.getHours() * 60 + a.getMinutes(); for (let k = 0; k < 1440; k += 15) l.push(k); if (l.indexOf(c) < 0) { l.push(c); l.sort((x, y) => x - y) } return l.map(k => [k, Sys.fmt(new Date(2000, 0, 1, Math.floor(k / 60), k % 60), w.h24 ? "HH:mm" : "h:mm AP")]) } onPicked: v => parent.parent.to(new Date(a.getFullYear(), a.getMonth(), a.getDate(), Math.floor(v / 60), v % 60)) }
                            Picker { width: 128; visible: !!i.at; value: i.rep ? JSON.stringify(i.rep) : ""; options: [["", "Once"], ['{"f":"d","n":1}', "Every day"], ['{"f":"w","n":1,"days":[1,2,3,4,5]}', "Every weekday"], ['{"f":"w","n":1}', "Every week"], ['{"f":"m","n":1}', "Every month"], ['{"f":"y","n":1}', "Every year"]].concat(i.rep && ['{"f":"d","n":1}', '{"f":"w","n":1,"days":[1,2,3,4,5]}', '{"f":"w","n":1}', '{"f":"m","n":1}', '{"f":"y","n":1}'].indexOf(JSON.stringify(i.rep)) < 0 ? [[JSON.stringify(i.rep), Cal.repText(i.rep)]] : []); onPicked: v => w.set(i.id, { rep: v ? JSON.parse(v) : null }) }
                            Picker { width: 118; value: i.list; options: w.lists.map(l => [l.id, l.name]); onPicked: v => w.set(i.id, { list: v }) } } } } } } }
            Txt { visible: lv.count === 0; anchors.centerIn: parent; color: Theme.sub; font.pixelSize: 14; text: w.at === "today" ? "Nothing left for today." : w.at === "done" ? "Nothing's done yet." : "Nothing here." } }
        Field { id: nf; visible: w.at !== "done"; x: 18; width: parent.width - 36; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; implicitHeight: 38; font.pixelSize: 14; icon: "plus"; placeholderText: w.at === "shop" ? "Add something to buy" : "Add: Take out the trash tomorrow at 6 pm"; onAccepted: { w.add(text); text = "" } } }

    Popup { id: lp; property var l: ({}); function show(x) { l = x; ln.text = x.name; open(); ln.forceActiveFocus() } anchors.centerIn: Overlay.overlay; modal: true; width: 340; padding: 20; background: Rectangle { radius: 16; color: Theme.card; border.width: 1; border.color: Theme.line }
        contentItem: Column { spacing: 14; Txt { text: lp.l.id ? "List" : "New list"; font.pixelSize: 16; font.weight: Font.Bold } Field { id: ln; width: 300; placeholderText: "Name"; onAccepted: lp.save() }
            Row { spacing: 9; Repeater { model: Cal.COLORS; Rectangle { required property string modelData; width: 26; height: 26; radius: 13; color: modelData; border.width: lp.l.color === modelData ? 3 : 0; border.color: Theme.dark ? "#FFFFFF" : "#40000000"; MouseArea { anchors.fill: parent; onClicked: lp.l = Object.assign({}, lp.l, { color: parent.modelData }) } } } }
            Row { spacing: 8; Btn { primary: true; text: "Save"; enabled: ln.text.trim() !== ""; onClicked: lp.save() } Btn { text: "Cancel"; onClicked: lp.close() } Btn { visible: !!lp.l.id && w.lists.length > 1; text: "Delete"; onClicked: { const id = lp.l.id; w.at = "all"; w.put(w.items.filter(i => i.list !== id), w.lists.filter(l => l.id !== id)); lp.close() } } } }
        function save() { if (!ln.text.trim()) return; const n = Object.assign({}, l, { name: ln.text.trim() }); if (n.id) w.put(null, w.lists.map(x => x.id === n.id ? n : x)); else { n.id = Cal.uid(); w.put(null, w.lists.concat([n])); w.at = n.id } close() } }
    Shortcut { sequences: [StandardKey.New]; onActivated: nf.forceActiveFocus() } Shortcut { sequences: ["Escape"]; onActivated: w.pick = "" }
}
