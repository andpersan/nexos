import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import "../common"
// Everything a printer can take:   nexos print <files>
AppWindow {
    id: w; width: 940; height: 680; minimumWidth: 780; minimumHeight: 520; title: "Print"
    property var files: []; property string pdf: ""; property int count: 0; property string bad: ""; property bool making: true; property int turn: 0
    property var printers: null; property string printer: ""; property var info: ({}); property bool sending: false; property string err: ""
    property int copies: 1; property string pages: ""; property bool gray: false; property string size: ""; property string sides: ""; property int up: 1; property int quality: 4; property real letters: 11
    readonly property string dir: Sys.env("XDG_RUNTIME_DIR") + "/nexos-print"; readonly property string name: files.length === 1 ? files[0].split("/").pop().replace(/\.html$/, "") : files.length + " files"
    readonly property var look: info[printer] || null
    readonly property bool plain: files.some(f => !/\.(pdf|png|jpe?g|webp|bmp|gif|tiff?|svg)$/i.test(f))
    function clean(l) { return l.map(f => f.startsWith("file://") ? decodeURIComponent(f.slice(7)) : f).filter(f => f && f !== "raise") }
    function open(l) { l = clean(l); if (l.length) { files = l; make() } w.raise(); w.requestActivate() }
    // all files as one stack of pages
    function make() { making = true; bad = ""; count = 0; got = ({}); wait = []; turn++; const t = turn, out = dir + "/" + t + ".pdf"
        Sys.run(["sh", "-c", 'mkdir -p "$1"; chmod 700 "$1"; D=$1 O=$2 P=$3 S=$4; shift 4; rm -f "$D"/*.pdf "$D"/*.png; i=100; for f; do i=$((i+1)); if head -c 1024 "$f" | grep -qa "%PDF-"; then cp -- "$f" "$D/part$i.pdf"; elif [ "$(head -c 2 "$f")" = "%!" ]; then ps2pdf "$f" "$D/part$i.pdf" 2>/dev/null; else nexos to-pdf "$D/part$i.pdf" "$P" "$S" "$f" 2>/dev/null; fi || { echo "bad $f"; exit 1; }; done; if [ $# = 1 ]; then mv "$D/part101.pdf" "$O"; else pdfunite "$D"/part*.pdf "$O" 2>/dev/null || exit 1; rm -f "$D"/part*.pdf; fi; pdfinfo "$O" 2>/dev/null | sed -n "s/^Pages: *//p"', "sh", dir, out, size || (look ? look.size : "") || "Letter", String(Math.round(letters))].concat(files), (c, o) => { if (t !== turn) return; making = false; const n = parseInt(o); if (n > 0) { pdf = out; count = n } else { pdf = ""; bad = o.startsWith("bad ") ? "“" + o.slice(4).trim().split("/").pop() + "” can't be printed. Nexos prints pictures, texts and PDFs." : "This can't be printed." } }) }
    property var got: ({}); property var wait: []; property bool drawing: false
    function need(n) { if (got[n + (gray ? "g" : "")] || wait.indexOf(n) >= 0) return; wait = wait.concat([n]); draw() }
    function draw() { if (drawing || !wait.length || !pdf) return; drawing = true; const n = wait[0], g = gray, t = turn; Sys.run(["pdftoppm", "-f", String(n), "-l", String(n), "-singlefile", "-scale-to", "760", "-png"].concat(g ? ["-gray"] : []).concat([pdf, dir + "/p" + t + "-" + n + (g ? "g" : "")]), () => { drawing = false; if (t === turn) { const o = Object.assign({}, got); o[n + (g ? "g" : "")] = "file://" + dir + "/p" + t + "-" + n + (g ? "g" : "") + ".png"; got = o; wait = wait.filter(x => x !== n) } draw() }) }
    function find() { Sys.run(["nexos-printers", "list"], (c, o) => { try { printers = JSON.parse(o) } catch (e) { printers = [] } if (!printers.some(p => p.name === printer)) { const d = printers.find(p => p.default); printer = d ? d.name : "" } }) }
    onPrinterChanged: { size = ""; if (printer && !info[printer]) { const p = printer; Sys.run(["nexos-printers", "look", p], (c, o) => { try { const i = Object.assign({}, info); i[p] = JSON.parse(o); info = i } catch (e) {} }) } }
    onLookChanged: if (look) { if (!size && look.size) { const s = look.size; size = s; if (s !== "Letter") make() } if (!look.color) gray = false; sides = look.sides && count > 1 ? (sides || "") : "" }
    function valid(t) { return !t.trim() || /^\s*\d+(\s*-\s*\d+)?(\s*,\s*\d+(\s*-\s*\d+)?)*\s*$/.test(t) }
    function go() { sending = true; err = ""; Sys.run(["nexos-printers", "print", printer, pdf, JSON.stringify({ title: name, copies: copies, pages: pages, gray: gray, size: size, sides: sides, up: up, quality: quality })], (c, o) => { sending = false; let r = {}; try { r = JSON.parse(o) } catch (e) {} if (r.ok) { Sys.spawn(["lpoptions", "-d", printer]); w.close() } else err = r.why || "That didn't work." }) }
    Component.onCompleted: { files = clean(Args); if (files.length) make(); else making = false; find() }
    Component.onDestruction: Sys.spawn(["sh", "-c", 'rm -f "$1"/*.png "$1"/*.pdf', "sh", dir])
    Connections { target: Sys; function onMessage(t) { w.open(t.split("\n")) } }
    Timer { interval: 9000; repeat: true; running: w.active && w.printers !== null && !w.printers.length; onTriggered: w.find() }
    FileDialog { id: fd; title: "What do you want to print?"; fileMode: FileDialog.OpenFiles; nameFilters: ["Pictures, texts and PDFs (*.pdf *.png *.jpg *.jpeg *.webp *.bmp *.gif *.tif *.tiff *.svg *.txt *.md *.log *.csv)", "All files (*)"]; onAccepted: w.open(selectedFiles.map(String)) }
    FileDialog { id: sd; title: "Save as PDF"; fileMode: FileDialog.SaveFile; defaultSuffix: "pdf"; nameFilters: ["PDF (*.pdf)"]; currentFolder: "file://" + Sys.home + "/Documents"; onAccepted: Sys.run(["cp", w.pdf, decodeURIComponent(String(selectedFile).slice(7))], c => { w.err = c ? "It couldn't be saved there." : ""; if (!c) { Sys.spawn(["notify-send", "-a", "Print", "-i", "nexos-print", "Saved as PDF", decodeURIComponent(String(selectedFile).split("/").pop())]); w.close() } }) }
    // the pages
    Rectangle { width: parent.width - side.width; height: parent.height; color: Theme.dark ? "#14161B" : "#DDE1E9"
        ListView { id: lv; anchors.fill: parent; topMargin: 56; bottomMargin: 30; spacing: 22; clip: true; model: w.count; cacheBuffer: 900; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
            delegate: Item { id: pg; required property int index; readonly property string pic: w.got[(index + 1) + (w.gray ? "g" : "")] || ""; width: lv.width; height: im.height + 24; Component.onCompleted: w.need(index + 1); Connections { target: w; function onGrayChanged() { w.need(pg.index + 1) } function onPdfChanged() { w.need(pg.index + 1) } }
                Rectangle { anchors.fill: im; anchors.margins: -1; color: "#FFFFFF"; border.width: 1; border.color: "#22000000" } Image { id: im; anchors.horizontalCenter: parent.horizontalCenter; readonly property real ar: implicitWidth > 0 ? implicitHeight / implicitWidth : 1.294; readonly property real most: Math.min(lv.width - 70, 560); width: Math.round(Math.min(most, (lv.height - 90) / ar)); height: Math.round(width * ar); source: pg.pic; cache: false; smooth: true; mipmap: true; asynchronous: true }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; y: im.height + 6; text: (pg.index + 1) + " of " + w.count; font.pixelSize: 11; color: Theme.sub; visible: w.count > 1 } } }
        Column { visible: !w.count; anchors.centerIn: parent; spacing: 12; Spinner { visible: w.making; anchors.horizontalCenter: parent.horizontalCenter; width: 26; height: 26 } AppIcon { visible: !w.making; anchors.horizontalCenter: parent.horizontalCenter; icon: "nexos-print"; width: 84; height: 84 } Txt { visible: !w.making; width: 340; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.25; color: Theme.sub; text: w.bad || "Drop pictures, texts or PDFs here." } Btn { visible: !w.making; anchors.horizontalCenter: parent.horizontalCenter; text: "Choose files…"; onClicked: fd.open() } }
        DropArea { anchors.fill: parent; keys: ["text/uri-list"]; onDropped: d => { if (d.hasUrls) { d.accept(Qt.CopyAction); w.open(d.urls.map(String)) } } } }
    // how
    Rectangle { id: side; anchors.right: parent.right; width: 350; height: parent.height; color: Theme.bg; Rectangle { width: 1; height: parent.height; color: Theme.line }
        Scroll { id: sc; anchors { fill: parent; topMargin: 44; bottomMargin: 76 } pad: 18
            ColumnLayout { width: parent.width; spacing: 12
                RowLayout { Layout.fillWidth: true; spacing: 8; Txt { text: "Printer"; font.pixelSize: 17; font.weight: Font.Bold; Layout.fillWidth: true } Spinner { visible: w.printers === null; width: 16; height: 16 } Btn { flat: true; icon: "control"; onClicked: Sys.spawn(["nexos", "settings", "printers"]) } }
                Card { visible: w.printers !== null && !w.printers.length; Row_ { last: true; text: "No printer found"; sub: Sys.read("/sys/class/dmi/id/product_name").indexOf("VirtualBox") >= 0 ? "Turn it on, and set VirtualBox's network to Bridged Adapter so Nexos can see it." : "Turn it on and connect it to the same Wi-Fi, or plug it in. It shows up here by itself."; Btn { text: "Look again"; onClicked: { w.printers = null; w.find() } } } }
                Card { visible: !!w.printers && w.printers.length > 0
                    Repeater { model: w.printers || []; Row_ { id: pr; required property var modelData; required property int index; readonly property bool on: w.printer === modelData.name; readonly property var i_: w.info[modelData.name]; last: index === w.printers.length - 1; text: modelData.info; sub: i_ ? i_.state + (modelData.place ? ", " + modelData.place : "") : modelData.place || modelData.model; Sym { visible: pr.on; name: "check"; s: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                        MouseArea { parent: pr; anchors.fill: parent; onClicked: w.printer = pr.modelData.name } } } }
                Card { visible: w.count > 0
                    Row_ { text: "Copies"; Btn { implicitWidth: 32; text: "−"; enabled: w.copies > 1; onClicked: w.copies-- } Txt { width: 26; height: 30; horizontalAlignment: Text.AlignHCenter; text: w.copies; font.weight: Font.DemiBold } Btn { implicitWidth: 32; text: "+"; enabled: w.copies < 99; onClicked: w.copies++ } }
                    Row_ { visible: w.count > 1; text: "Pages"; Field { implicitWidth: 130; placeholderText: "All, or 1-3, 5"; text: w.pages; onTextEdited: w.pages = text; color: w.valid(text) ? Theme.text : Theme.bad } }
                    Row_ { visible: !w.look || w.look.color; text: "Black and white"; Toggle { on: w.gray; onToggled: v => w.gray = v } }
                    Row_ { visible: !!w.look && w.look.sides && w.count > 1; text: "Two-sided"; Picker { width: 150; options: [["", "Off"], ["long", "Like a book"], ["short", "Like a notepad"]]; value: w.sides; onPicked: v => w.sides = v } }
                    Row_ { visible: !!w.look && w.look.sizes.length > 0; text: "Paper"; Picker { width: 170; options: w.look ? w.look.sizes : []; value: w.size; onPicked: v => { w.size = v; w.make() } } }
                    Row_ { visible: w.plain; text: "Letters"; Picker { width: 130; options: [[8, "Small"], [11, "Normal"], [14, "Large"], [18, "Very large"]]; value: w.letters; onPicked: v => { w.letters = v; w.make() } } }
                    Row_ { visible: w.count > 1; text: "Pages on one sheet"; Picker { width: 80; options: [[1, "1"], [2, "2"], [4, "4"], [6, "6"], [9, "9"]]; value: w.up; onPicked: v => w.up = v } }
                    Row_ { text: "Quality"; last: true; Picker { width: 130; options: [[3, "Draft"], [4, "Normal"], [5, "Best"]]; value: w.quality; onPicked: v => w.quality = v } } }
                Txt { visible: w.err !== ""; Layout.fillWidth: true; color: Theme.bad; wrapMode: Text.WordWrap; elide: Text.ElideNone; text: w.err } } }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 68; color: Theme.bg; Rectangle { width: parent.width; height: 1; color: Theme.line }
            Btn { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "Save as PDF…"; enabled: w.count > 0; onClicked: { sd.selectedFile = "file://" + Sys.home + "/Documents/" + encodeURIComponent(w.name.replace(/\.[^.]*$/, "")) + ".pdf"; sd.open() } }
            Row { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8; Btn { text: "Cancel"; onClicked: w.close() } Btn { primary: true; text: w.sending ? "Sending…" : "Print"; enabled: w.count > 0 && !!w.printer && !w.sending && !w.making && w.valid(w.pages); onClicked: w.go() } } } }
    Shortcut { sequences: [StandardKey.Cancel, StandardKey.Close]; onActivated: w.close() }
}
