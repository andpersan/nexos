import QtQuick
import QtQuick.Controls.Basic
import "../common"
// What you copied before. Return or a click pastes it again.
Sheet {
    id: w
    readonly property string dir: Sys.env("XDG_RUNTIME_DIR") + "/nexos-clips"
    readonly property string kept: Sys.home + "/.local/share/nexos/clips"
    property var all: []
    property int sel: 0
    property point at: Qt.point(-1, -1)      // where the pointer is: only when it moves does it choose
    function load() {
        const get = (d, pin) => Sys.files(d, ["*.txt", "*.png"]).map(f => ({ path: f.path, id: Number(f.name) || 0, pin: pin, img: /png$/.test(f.path), text: /txt$/.test(f.path) ? Sys.read(f.path).slice(0, 4000) : "" }))
        all = get(kept, true).sort((a, b) => b.id - a.id).concat(get(dir, false).sort((a, b) => b.id - a.id)) }
    readonly property var hits: { const s = q.text.trim().toLowerCase(); return s ? all.filter(x => x.img ? "picture image".indexOf(s) >= 0 : x.text.toLowerCase().indexOf(s) >= 0) : all }
    onHitsChanged: { sel = Math.max(0, Math.min(sel, hits.length - 1)); at = Qt.point(-1, -1) }
    onShown: { load(); q.forceActiveFocus() }
    function use(x) { if (!x) return; const s = shell; close(() => s.pasteFile(x.path, x.img)) }
    function pin(x) { Sys.run(["sh", "-c", "mkdir -p \"$1\" && mv \"$2\" \"$1/\"", "sh", x.pin ? dir : kept, x.path], () => w.load()) }
    function drop(x) { Sys.run(["rm", "-f", x.path], () => w.load()) }
    function ago(id) { const m = Math.floor((Date.now() - id) / 60000); return m < 1 ? "Now" : m < 60 ? m + " min ago" : m < 1440 ? Math.floor(m / 60) + " h ago" : Math.floor(m / 1440) + " d ago" }
    panel.width: 460; panel.height: Math.min(560, height - 100)
    Sym { x: 18; y: 17; name: "clip"; s: 21; color: Theme.sub }
    TextField { id: q; x: 46; y: 6; width: parent.width - 130; height: 44; font.family: Theme.font; font.pixelSize: 17; color: Theme.text; placeholderText: "Clipboard history"; placeholderTextColor: Theme.sub; selectionColor: Theme.accent; background: null; topPadding: Math.max(0, contentHeight - Math.ceil(font.pixelSize * 1.22)) - 24; bottomPadding: -24; verticalAlignment: TextInput.AlignVCenter
        Keys.onReturnPressed: w.use(w.hits[w.sel]); Keys.onDownPressed: { w.sel = Math.min(w.hits.length - 1, w.sel + 1); lv.positionViewAtIndex(w.sel, ListView.Contain) } Keys.onUpPressed: { w.sel = Math.max(0, w.sel - 1); lv.positionViewAtIndex(w.sel, ListView.Contain) } Keys.onDeletePressed: e => { if (!text && w.hits[w.sel]) w.drop(w.hits[w.sel]); else e.accepted = false } }
    Btn { visible: w.all.some(x => !x.pin); anchors.right: parent.right; anchors.rightMargin: 12; y: 13; flat: true; text: "Clear"; onClicked: Sys.run(["sh", "-c", "rm -f \"$1\"/*.txt \"$1\"/*.png", "sh", w.dir], () => w.load()) }
    Rectangle { y: 55; x: 12; width: parent.width - 24; height: 1; color: Theme.line }
    ListView {
        id: lv; x: 8; y: 62; width: parent.width - 16; height: parent.height - 70; clip: true; spacing: 3; model: w.hits; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
        delegate: Rectangle { id: r; required property var modelData; required property int index; readonly property bool on: w.sel === index; width: ListView.view.width; height: modelData.img ? 96 : Math.min(74, tx.implicitHeight + 34); radius: 11; color: on ? Theme.accent : "transparent"
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onPositionChanged: m => { const p = mapToItem(null, m.x, m.y); if (w.at.x >= 0 && (p.x !== w.at.x || p.y !== w.at.y)) w.sel = r.index; w.at = p } onClicked: w.use(r.modelData) }
            Image { visible: r.modelData.img; x: 12; y: 10; height: 62; width: Math.min(300, implicitWidth * 62 / Math.max(1, implicitHeight)); fillMode: Image.PreserveAspectCrop; asynchronous: true; source: r.modelData.img ? "file://" + r.modelData.path : ""; sourceSize.height: 140 }
            Txt { id: tx; visible: !r.modelData.img; x: 12; y: 9; width: parent.width - 90; text: r.modelData.text.trim().replace(/[ \t]+/g, " "); wrapMode: Text.Wrap; maximumLineCount: 2; color: r.on ? "#FFFFFF" : Theme.text }
            Txt { x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: (r.modelData.pin ? "Pinned · " : "") + w.ago(r.modelData.id) + (r.modelData.img ? "" : r.modelData.text.length > 130 ? " · " + r.modelData.text.length + " letters" : ""); font.pixelSize: 11; color: r.on ? "#D9FFFFFF" : Theme.sub }
            Row { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 4; visible: r.on || r.modelData.pin
                Repeater { model: ["pin", "trash"]; Rectangle { required property string modelData; visible: modelData === "pin" || r.on; width: 28; height: 28; radius: 14; color: im.containsMouse ? (r.on ? "#33FFFFFF" : Theme.hover) : "transparent"; Sym { anchors.centerIn: parent; name: parent.modelData; s: 16; color: r.on ? "#FFFFFF" : Theme.accent } MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; onClicked: parent.modelData === "pin" ? w.pin(r.modelData) : w.drop(r.modelData) } } } } }
        Txt { visible: lv.count === 0; anchors.centerIn: parent; width: parent.width - 80; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 5; lineHeight: 1.25; color: Theme.sub; text: q.text ? "Nothing found." : Config.clipHistory === false ? "Clipboard history is off. You can turn it on in Settings › Keyboard." : "Things you copy show up here. They're forgotten when you sign out, except for what you pin. Passwords are never kept." } }
}
