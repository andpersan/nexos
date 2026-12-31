import QtQuick
import QtQuick.Controls.Basic
import Qt.labs.folderlistmodel
import Nexos.Native
import "../common"
// Notes are ordinary files in Documents › Notes, so any other program can read them too.
AppWindow {
    id: w; width: 940; height: 640; minimumWidth: 660; minimumHeight: 420; title: "Notes"
    readonly property string dir: tool.folder()
    property var all: []                       // { path, title, text, t }
    property string open_: ""; property bool plain: false; property bool dirty: false; property bool loading: false
    Keep { id: pins; path: Sys.home + "/.local/share/nexos/notes.json"; base: ({ pins: [] }) }
    NoteTool { id: tool; document: ta.textDocument }
    FolderListModel { id: fm; folder: "file://" + w.dir; showDirs: false; nameFilters: ["*.html", "*.txt", "*.md"]; sortField: FolderListModel.Time; onStatusChanged: if (status === FolderListModel.Ready) again.restart(); onCountChanged: again.restart() }
    Connections { target: fm; function onDataChanged() { again.restart() } }
    Timer { id: again; interval: 120; onTriggered: w.scan() }
    property var seen: ({})                    // path -> [time, peek], so that only changed notes are read again
    function scan() { const l = [], s = {}; for (let i = 0; i < fm.count; i++) { const p = String(fm.get(i, "filePath")), t = +fm.get(i, "fileModified"); const c = seen[p] && seen[p][0] === t ? seen[p][1] : tool.peek(p); s[p] = [t, c]; l.push({ path: p, title: c.title || p.split("/").pop().replace(/\.[^.]*$/, ""), text: c.text || "", t: t }) } seen = s; all = l
        if (open_ && !dirty && ta.stamp && seen[open_] && seen[open_][0] !== ta.stamp && plain) load(open_)
        if (!open_ && l.length && !w.fresh) load(sorted()[0].path) }
    property bool fresh: false
    function sorted() { return all.slice().sort((a, b) => (pins.value.pins.indexOf(b.path) >= 0) - (pins.value.pins.indexOf(a.path) >= 0) || b.t - a.t) }
    readonly property var shown: { pins.value; const q = find.text.trim().toLowerCase(), l = sorted(); return q ? l.filter(n => (n.title + " " + n.text).toLowerCase().indexOf(q) >= 0) : l }
    function load(p) { if (p === open_ && !plain) return; keep(); loading = true; tool.quiet = true; open_ = p; fresh = false; plain = !/\.html$/.test(p); const t = Sys.read(p); if (plain) { ta.textFormat = TextEdit.PlainText; ta.text = t } else { ta.textFormat = TextEdit.RichText; ta.text = t } ta.stamp = seen[p] ? seen[p][0] : 0; dirty = false; loading = false; tool.quiet = false; fl.contentY = 0; ta.cursorPosition = 0; state_() }
    function start() { keep(); loading = true; open_ = ""; fresh = true; plain = false; tool.quiet = true; ta.textFormat = TextEdit.RichText; ta.text = ""; tool.style("title", 0, 0); dirty = false; loading = false; tool.quiet = false; ta.forceActiveFocus(); state_() }
    function keep() { saver.stop(); if (!dirty) return; const body = tool.plain(); dirty = false; if (!body.trim()) { if (open_) Sys.run(["gio", "trash", open_]); return }
        const p = plain ? open_ : tool.nameFor(body.split("\n").find(l => l.trim()) || "", open_), old = open_; if (!Sys.write(p, plain ? ta.text : tool.html())) return
        if (old && old !== p) { Sys.run(["rm", "-f", old]); if (pins.value.pins.indexOf(old) >= 0) pins.put({ pins: pins.value.pins.map(x => x === old ? p : x) }) } if (open_ !== p) open_ = p; fresh = false; again.restart() }
    Timer { id: saver; interval: 900; onTriggered: w.keep() }
    onClosing: keep()
    function print_() { keep(); if (open_) Sys.spawn(["nexos", "print", open_]) }
    Shortcut { sequences: [StandardKey.Print]; onActivated: w.print_() }
    function drop(p) { if (p === open_) { saver.stop(); dirty = false; open_ = "" } Sys.run(["gio", "trash", p], () => again.restart()) }
    function pin(p) { const l = pins.value.pins; pins.put({ pins: l.indexOf(p) >= 0 ? l.filter(x => x !== p) : l.concat([p]) }) }
    function when(t) { const d = new Date(t), n = Sys.now; return d.toDateString() === n.toDateString() ? Sys.fmt(d, Config.clock24 ? "HH:mm" : "h:mm AP") : n - d < 5184e5 ? Sys.fmt(d, "dddd") : Sys.fmt(d, "MMM d") }
    property var now: ({})
    function state_() { now = plain ? {} : tool.at(ta.selectionEnd > ta.selectionStart ? ta.selectionEnd : ta.cursorPosition) }
    function style(k) { tool.style(k, ta.selectionStart, ta.selectionEnd); dirty = true; saver.restart(); state_(); ta.forceActiveFocus() }
    Connections { target: Sys; function onMessage(t) { if (t === "new") w.start() } }
    Component.onCompleted: if (Args[0] === "new") start()

    Rectangle { id: side; width: 262; height: parent.height; color: Theme.side; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Btn { anchors.right: parent.right; anchors.rightMargin: 12; y: 9; flat: true; implicitWidth: 34; icon: "edit"; onClicked: w.start() }
        Field { id: find; x: 12; y: 48; width: parent.width - 24; icon: "search"; placeholderText: "Search" }
        ListView { id: lv; y: 90; width: parent.width - 1; height: parent.height - 90; clip: true; model: w.shown; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
            delegate: Item { id: n; required property var modelData; readonly property bool on: w.open_ === modelData.path; readonly property bool pinned: pins.value.pins.indexOf(modelData.path) >= 0; width: ListView.view.width; height: 64; HoverHandler { id: nh }
                Rectangle { anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; anchors.bottomMargin: 2; radius: 10; color: n.on ? Theme.accent : nh.hovered ? Theme.hover : "transparent" }
                Sym { visible: n.pinned; x: 18; y: 13; name: "pin"; s: 13; color: n.on ? "#FFFFFF" : Theme.accent } Txt { x: n.pinned ? 36 : 20; y: 11; width: parent.width - x - 20; text: n.modelData.title; font.weight: Font.DemiBold; color: n.on ? "#FFFFFF" : Theme.text }
                Txt { x: 20; y: 33; width: parent.width - 40; font.pixelSize: 12; color: n.on ? "#D9FFFFFF" : Theme.sub; text: w.when(n.modelData.t) + "   " + n.modelData.text.replace(/\s+/g, " ").slice(0, 80) }
                MouseArea { anchors.fill: parent; onClicked: w.load(n.modelData.path) }
                Row { visible: nh.hovered; anchors.right: parent.right; anchors.rightMargin: 14; y: 6; Repeater { model: ["pin", "trash"]; Rectangle { id: b; required property string modelData; width: 26; height: 26; radius: 8; color: bm.containsMouse ? (n.on ? "#33FFFFFF" : Theme.press) : n.on ? Theme.accent : Theme.side; Sym { anchors.centerIn: parent; name: b.modelData; s: 14; color: n.on ? "#FFFFFF" : Theme.sub } MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: b.modelData === "pin" ? w.pin(n.modelData.path) : w.drop(n.modelData.path) } } } } }
            Txt { visible: lv.count === 0; x: 20; y: 12; width: parent.width - 40; wrapMode: Text.WordWrap; maximumLineCount: 3; color: Theme.sub; text: find.text ? "Nothing found." : "No notes yet. Just start writing." } } }

    Item { x: side.width; width: parent.width - x; height: parent.height
        Item { id: bar; width: parent.width; height: 50; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
            Row { x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 2; visible: !w.plain
                component T: Rectangle { id: t; property string k; property string l; property string sym; property string tip; width: l.length > 2 ? lt.implicitWidth + 18 : 32; height: 30; radius: 8; readonly property bool on: w.now[k] === true; color: on ? Theme.a(Theme.accent, .18) : tm.containsMouse ? Theme.hover : "transparent"; Txt { id: lt; visible: !!t.l; anchors.centerIn: parent; text: t.l; color: t.on ? Theme.accent : Theme.text; font.weight: t.k === "bold" || t.k === "title" ? Font.Bold : Font.DemiBold; font.italic: t.k === "italic"; font.underline: t.k === "underline"; font.strikeout: t.k === "strike"; font.pixelSize: t.k === "title" ? 14 : 13 } Sym { visible: !!t.sym; anchors.centerIn: parent; name: t.sym; s: 17; color: t.on ? Theme.accent : Theme.text } MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: w.style(t.k) } Accessible.name: tip }
                component Gap: Item { width: 12; height: 30; Rectangle { anchors.centerIn: parent; width: 1; height: 20; color: Theme.line } }
                T { k: "title"; l: "Title" } T { k: "head"; l: "Heading" } T { k: "body"; l: "Text" } Gap {} T { k: "bold"; l: "B" } T { k: "italic"; l: "I" } T { k: "underline"; l: "U" } T { k: "strike"; l: "S" } T { k: "mark"; sym: "marker"; tip: "Highlight" } Gap {} T { k: "check"; sym: "checklist"; tip: "Checklist" } T { k: "bullet"; sym: "list"; tip: "List" } T { k: "number"; l: "1." } }
            Btn { anchors.right: parent.right; anchors.rightMargin: 12 + w.endPad; anchors.verticalCenter: parent.verticalCenter; flat: true; implicitWidth: 34; icon: "printer"; enabled: w.open_ !== "" || w.dirty; onClicked: w.print_() }
            Txt { visible: w.plain; x: 24; anchors.verticalCenter: parent.verticalCenter; color: Theme.sub; text: "A plain text file" } }
        Flickable { id: fl; y: 50; width: parent.width; height: parent.height - 50; contentHeight: ta.height + 40; clip: true; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
            function follow(r) { if (contentY > r.y) contentY = Math.max(0, r.y - 10); else if (contentY + height < r.y + r.height + 30) contentY = r.y + r.height + 30 - height }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: { ta.forceActiveFocus(); ta.cursorPosition = ta.length } }
            TextEdit { id: ta; property double stamp: 0; x: Math.max(28, (fl.width - 720) / 2); y: 20; width: fl.width - 2 * x; height: Math.max(implicitHeight, 60); font.family: Theme.font; font.pixelSize: 15; color: Theme.text; selectionColor: Theme.accent; selectedTextColor: "#FFFFFF"; wrapMode: TextEdit.Wrap; selectByMouse: true; textFormat: TextEdit.RichText; persistentSelection: true
                onTextChanged: if (!w.loading) { w.dirty = true; saver.restart() } onCursorPositionChanged: w.state_(); onSelectionStartChanged: w.state_(); onSelectionEndChanged: w.state_(); onCursorRectangleChanged: fl.follow(Qt.rect(0, cursorRectangle.y + 20, 1, cursorRectangle.height)); onLinkActivated: l => Sys.spawn(["xdg-open", l])
                Keys.onReturnPressed: e => { if (!w.plain && tool.leave(cursorPosition)) { w.dirty = true; saver.restart(); w.state_() } else e.accepted = false }
                Keys.onPressed: e => { if (w.plain || !(e.modifiers & Qt.ControlModifier)) return; const k = ({ [Qt.Key_B]: "bold", [Qt.Key_I]: "italic", [Qt.Key_U]: "underline" })[e.key]; if (k) { w.style(k); e.accepted = true } }
                Text { visible: ta.length === 0; font.family: Theme.font; font.pixelSize: 22; font.weight: Font.Bold; color: Theme.a(Theme.sub, .7); text: "New note" } } } }
    Shortcut { sequences: [StandardKey.New]; onActivated: w.start() } Shortcut { sequences: [StandardKey.Find]; onActivated: find.forceActiveFocus() }
}
