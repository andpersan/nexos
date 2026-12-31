import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import Nexos.Native
import "../common"
// Copy the text out of a picture:   nexos textin [file]
AppWindow {
    id: w; width: 1040; height: 680; minimumWidth: 760; minimumHeight: 440; title: "Copy Text"
    property string file: ""; property string note: ""; property bool getting: false; property int turn: 0
    readonly property var names: [["afr", "Afrikaans"], ["ara", "Arabic"], ["ben", "Bengali"], ["bul", "Bulgarian"], ["cat", "Catalan"], ["chi-sim", "Chinese (simplified)"], ["chi-tra", "Chinese (traditional)"], ["hrv", "Croatian"], ["ces", "Czech"], ["dan", "Danish"], ["nld", "Dutch"], ["eng", "English"], ["est", "Estonian"], ["fin", "Finnish"], ["fra", "French"], ["deu", "German"], ["ell", "Greek"], ["heb", "Hebrew"], ["hin", "Hindi"], ["hun", "Hungarian"], ["isl", "Icelandic"], ["ind", "Indonesian"], ["ita", "Italian"], ["jpn", "Japanese"], ["kor", "Korean"], ["lav", "Latvian"], ["lit", "Lithuanian"], ["msa", "Malay"], ["nor", "Norwegian"], ["fas", "Persian"], ["pol", "Polish"], ["por", "Portuguese"], ["ron", "Romanian"], ["rus", "Russian"], ["srp", "Serbian"], ["slk", "Slovak"], ["slv", "Slovenian"], ["spa", "Spanish"], ["swe", "Swedish"], ["tam", "Tamil"], ["tha", "Thai"], ["tur", "Turkish"], ["ukr", "Ukrainian"], ["urd", "Urdu"], ["vie", "Vietnamese"]]
    readonly property string lang: { const l = Config.readLang || "eng"; return rd.langs.indexOf(l.replace("-", "_")) >= 0 ? l : "eng" }
    readonly property var links: { const s = rd.text, o = []; const rx = /\bhttps?:\/\/[^\s"'”’<>]+|\bwww\.[^\s"'”’<>]+|\b[\w.+-]+@[\w-]+\.[\w.-]+\b/g; for (let m; (m = rx.exec(s));) { const t = m[0].replace(/[.,;:!?)\]]+$/, ""); if (t.length > 6 && !o.some(x => x[0] === t)) o.push([t, t.indexOf("@") > 0 && !/^https?:/.test(t) ? "mailto:" + t : /^www/.test(t) ? "https://" + t : t]) } return o.slice(0, 6) }
    function open(f) { if (!f || f === "raise") { w.raise(); w.requestActivate(); return } file = f.startsWith("file://") ? decodeURIComponent(f.slice(7)) : f; turn++; w.raise(); w.requestActivate() }
    function say(t) { note = t; nt.restart() }
    function copy() { const t = rd.selection || rd.text; if (!t) return; Sys.copy(t); say(rd.selection ? "Copied what you selected" : "Copied all of it") }
    function pickLang(l) {
        if (rd.langs.indexOf(l.replace("-", "_")) >= 0) { Config.set("readLang", l); return }
        getting = true; Sys.run(["pkexec", "/usr/libexec/nexos-helper", "pkg-install", "tesseract-ocr-" + l], c => { getting = false; rd.findLangs(); if (rd.langs.indexOf(l.replace("-", "_")) >= 0) Config.set("readLang", l); else if (c !== 126) say("That language couldn't be downloaded.") }) }
    Component.onCompleted: if (Args[0]) open(Args[0])
    Connections { target: Sys; function onMessage(t) { w.open(t) } }
    Timer { id: nt; interval: 2600; onTriggered: w.note = "" }
    Reader { id: rd; file: w.file; lang: w.lang.replace("-", "_") }
    FileDialog { id: fd; title: "A picture with text in it"; nameFilters: ["Pictures (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.tif *.tiff)"]; onAccepted: w.open(String(selectedFile)) }
    DropArea { anchors.fill: parent; keys: ["text/uri-list"]; onDropped: d => { if (d.hasUrls) { d.accept(Qt.CopyAction); w.open(String(d.urls[0])) } } }
    Rectangle { width: parent.width; height: 56; color: Theme.side; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Row { x: Theme.buttonsRight ? 14 : 92; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Btn { icon: "area"; text: "From the screen"; onClicked: { w.showMinimized(); go.start() } } Btn { icon: "image"; text: "From a picture…"; onClicked: fd.open() } }
        Row { anchors.right: parent.right; anchors.rightMargin: 14 + w.endPad; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Spinner { visible: w.getting || rd.busy; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter }
            Picker { anchors.verticalCenter: parent.verticalCenter; enabled: !w.getting; options: w.names.map(n => rd.langs.indexOf(n[0].replace("-", "_")) >= 0 ? n : [n[0], n[1] + "  (download)"]).sort((a, b) => /load\)$/.test(a[1]) - /load\)$/.test(b[1])); value: w.lang; onPicked: v => w.pickLang(v) }
            Btn { primary: true; text: rd.selection ? "Copy selection" : "Copy all"; enabled: rd.text !== ""; onClicked: w.copy() } } }
    Timer { id: go; interval: 450; onTriggered: Sys.run(["nexos-screenshot", "text", "window"], () => { w.show(); w.raise(); w.requestActivate() }) }
    // the picture
    Rectangle { id: stage; y: 56; width: parent.width - side.width; height: parent.height - 56; color: Theme.dark ? "#14161B" : "#DDE1E9"; clip: true
        Column { visible: w.file === ""; anchors.centerIn: parent; spacing: 12; AppIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: "nexos-text-from"; width: 84; height: 84 } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Copy text out of pictures"; font.pixelSize: 18; font.weight: Font.Bold } Txt { width: 360; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; elide: Text.ElideNone; color: Theme.sub; lineHeight: 1.25; text: "Drop a picture here, or press Super, Shift and 6 anywhere to take the text right off the screen. It all happens on this computer." } }
        Item { id: view; visible: w.file !== ""; anchors.fill: parent; anchors.margins: 18; readonly property real k: rd.size.width > 0 ? Math.min(width / rd.size.width, height / rd.size.height, 2) : 1; readonly property real ox: (width - rd.size.width * k) / 2; readonly property real oy: (height - rd.size.height * k) / 2
            Image { x: view.ox; y: view.oy; width: rd.size.width * view.k; height: rd.size.height * view.k; autoTransform: true; asynchronous: true; cache: false; smooth: true; mipmap: true; source: w.file ? "file://" + encodeURI(w.file).replace(/#/g, "%23").replace(/\?/g, "%3F") + "?" + w.turn : "" }
            Repeater { model: rd.lines; Rectangle { required property rect modelData; x: view.ox + modelData.x * view.k - 2; y: view.oy + modelData.y * view.k - 2; width: modelData.width * view.k + 4; height: modelData.height * view.k + 4; radius: 3; color: "#182F7DF6" } }
            Repeater { model: rd.marked; Rectangle { required property rect modelData; x: view.ox + modelData.x * view.k - 2; y: view.oy + modelData.y * view.k - 2; width: modelData.width * view.k + 4; height: modelData.height * view.k + 4; radius: 3; color: Qt.alpha(Theme.accent, .42) } }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; property int n: 0; property real at: 0; cursorShape: rd.text !== "" && rd.over(pt(mouseX, mouseY)) ? Qt.IBeamCursor : Qt.ArrowCursor
                function pt(x, y) { return Qt.point((x - view.ox) / view.k, (y - view.oy) / view.k) }
                onPressed: m => { const t = Date.now(); n = t - at < 380 ? n + 1 : 1; at = t; rd.press(pt(m.x, m.y), n) } onPositionChanged: m => { if (pressed && n < 3) rd.drag(pt(m.x, m.y)) } } } }
    Rectangle { visible: w.note !== ""; anchors.horizontalCenter: stage.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 26; width: nx.implicitWidth + 34; height: 36; radius: 18; color: Theme.dark ? "#F03A3F4D" : "#F0262B36"; Txt { id: nx; anchors.centerIn: parent; text: w.note; color: "#FFFFFF"; font.weight: Font.Medium } }
    // the text
    Rectangle { id: side; anchors.right: parent.right; y: 56; width: 330; height: parent.height - 56; color: Theme.bg; Rectangle { width: 1; height: parent.height; color: Theme.line }
        Txt { visible: rd.text === ""; anchors.centerIn: parent; width: parent.width - 60; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; elide: Text.ElideNone; color: Theme.sub; text: rd.busy ? "Reading…" : rd.problem === "missing" ? "The part that reads text isn't installed." : rd.problem || (w.file ? "There's no text in this picture that Nexos can read. If it's in another language, pick that at the top." : "") }
        Btn { visible: rd.problem === "missing"; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + 34; text: w.getting ? "Installing…" : "Install it"; enabled: !w.getting; onClicked: { w.getting = true; Sys.run(["pkexec", "/usr/libexec/nexos-helper", "pkg-install", "tesseract-ocr"], () => { w.getting = false; rd.findLangs(); rd.again() }) } }
        ScrollView { visible: rd.text !== ""; anchors { left: parent.left; right: parent.right; top: parent.top; bottom: lk.top; margins: 8 }
            TextArea { id: ta; text: rd.text; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; color: Theme.text; font.family: "Inter"; font.pixelSize: 14; selectionColor: Theme.accent; selectedTextColor: "#FFFFFF"; background: null; padding: 10
                Keys.onPressed: e => { if (e.matches(StandardKey.Copy) && ta.selectedText) { Sys.copy(ta.selectedText); w.say("Copied"); e.accepted = true } } } }
        Column { id: lk; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 6; Repeater { model: w.links; Btn { required property var modelData; width: Math.min(implicitWidth, lk.width); icon: modelData[1].startsWith("mailto") ? "send" : "globe"; text: modelData[0].length > 34 ? modelData[0].slice(0, 33) + "…" : modelData[0]; onClicked: Sys.spawn(["xdg-open", modelData[1]]) } } } }
    Shortcut { sequences: [StandardKey.Copy]; onActivated: w.copy() } Shortcut { sequences: [StandardKey.SelectAll]; onActivated: rd.all() } Shortcut { sequences: [StandardKey.Open]; onActivated: fd.open() } Shortcut { sequences: [StandardKey.Close]; onActivated: w.close() }
    Shortcut { sequences: [StandardKey.Paste]; onActivated: { const f = Sys.env("XDG_RUNTIME_DIR") + "/nexos-textin.png"; Sys.run(["sh", "-c", "wl-paste --type image > \"$1\"", "sh", f], c => { if (c === 0) w.open(f); else w.say("There's no picture to paste.") }) } }
}
