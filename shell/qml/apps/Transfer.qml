import QtQuick
import QtQuick.Controls.Basic
import "../common"
// Moves your files and settings to another computer, or gets them from one, with a USB stick or hard drive
AppWindow {
    id: w; width: 760; height: 600; minimumWidth: 640; minimumHeight: 500; title: "Transfer"
    property string page: "home"            // home, pack, bring, what, work, done
    property var drives: null; property int di: -1; property var parts: []; property bool scanned: false; property var off: ({}); property var from: null; property var job: ({}); property var end: null; property var proc: null; property double began: 0
    readonly property var drive: drives && di >= 0 ? drives[di] : null
    readonly property var made: { const l = []; for (const d of drives || []) for (const t of d.made || []) l.push(Object.assign({ drive: d.name }, t)); return l.sort((a, b) => a.made < b.made ? 1 : -1) }
    readonly property real picked: parts.filter(p => !off[p.id]).reduce((n, p) => n + (p.bytes || 0), 0)
    function size(b) { const u = ["bytes", "KB", "MB", "GB", "TB"]; let i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++ } return (i && b < 10 ? b.toFixed(1) : Math.round(b)) + " " + u[i] }
    function day(s) { const d = new Date(s); return isNaN(d) ? "" : Sys.fmt(d, "MMMM d, yyyy") }
    function files(n) { return n === 1 ? "1 file" : n.toLocaleString(Qt.locale("en_US"), "f", 0) + " files" }
    function lines(t, f) { for (const l of t.split("\n")) if (l.trim()) { let o; try { o = JSON.parse(l) } catch (e) { continue } f(o) } }
    function look(then) { Sys.run(["nexos-transfer", "drives"], (c, o) => lines(o, x => { if (!x.drives) return; const was = drive ? drive.dev : ""; drives = x.drives; di = drives.findIndex(d => d.dev === was && d.dev); if (di < 0) di = drives.findIndex(d => d.plug && d.ready); if (di < 0 && drives.length) di = 0; if (then) then() })) }
    Timer { interval: 3000; repeat: true; running: w.visible && (w.page === "pack" || w.page === "bring"); onTriggered: w.look() }
    function pack() { page = "pack"; parts = []; off = { downloads: true, logins: true }; scanned = false; look(); proc = Sys.stream(["nexos-transfer", "scan"], t => lines(t, o => { if (o.end) { scanned = true; if (!nameF.text) nameF.text = Sys.user[0].toUpperCase() + Sys.user.slice(1) + "'s computer" } else parts = parts.concat([o]) }), () => proc = null) }
    function bring() { page = "bring"; look(() => { if (made.length === 1) what(made[0]) }) }
    function what(t) { from = t; Sys.run(["nexos-transfer", "look", t.folder], (c, o) => lines(o, x => { if (x.parts) { parts = x.parts.filter(p => p.files > 0); off = { logins: true }; page = "what" } })) }
    function mount() { if (!drive || drive.path) return; Sys.run(["nexos-transfer", "mount", drive.dev], () => look()) }
    function run(cmd, kind) { page = "work"; began = Date.now(); job = { kind: kind, p: 0, of: 1, f: "" }; end = null
        proc = Sys.stream(cmd, t => lines(t, o => { if (o.of !== undefined) job = Object.assign({}, job, o); else if (o.flush) job = Object.assign({}, job, { f: "Making sure everything is on the drive…" }); else if (o.app) job = Object.assign({}, job, { app: o.app, i: o.i, all: o.all }); else if (o.done || o.error || o.stopped) end = o }), () => { proc = null; if (!end) end = { error: "?" }; end.kind = kind; page = end.stopped ? "home" : "done" }) }
    Live { key: "transfer"; on: w.page === "work"; icon: "disk"; title: w.job.kind === "pack" ? "Packing for the other computer" : "Bringing your things over"; sub: w.job.app || ""; p: w.job.of > 1 ? (w.job.p || 0) / w.job.of : -1; app: "nexos-transfer" }
    function stop() { if (proc) { const p = proc; proc = null; if (w.page === "work") page = "home"; Sys.stopStream(p) } }
    readonly property string left: { const s = (Date.now() - began) / 1000, p = job.p || 0; if (s < 5 || p < 1e6) return ""; const l = (job.of - p) / (p / s); return l < 60 ? ", less than a minute left" : ", about " + (l < 5400 ? Math.ceil(l / 60) + " minutes" : (l / 3600).toFixed(1) + " hours") + " left" }
    Component.onCompleted: { if (Args[0] === "bring") bring(); else if (Args[0] === "pack") pack() }
    Connections { target: Sys; function onMessage(t) { if (w.page === "work") return; if (t === "bring") w.bring(); else if (t === "pack") w.pack() } }
    onClosing: e => { if (page === "work") { e.accepted = false; sure.open() } }

    component Big: Txt { font.pixelSize: 25; font.weight: Font.Bold }
    component Small: Txt { color: Theme.sub; font.pixelSize: 14; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.25 }
    component Tile: Rectangle { id: t; property string sym; property string head; property string body; signal hit(); width: parent ? parent.width : 0; height: 92; radius: 16; color: tm.containsMouse ? Theme.hover : Theme.card; border.width: 1; border.color: tm.containsMouse ? Theme.accent : Theme.line
        Rectangle { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 48; height: 48; radius: 14; color: Theme.accent; Sym { anchors.centerIn: parent; name: t.sym; s: 25; color: "#FFFFFF" } } Column { x: 86; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 126; spacing: 3; Txt { width: parent.width; text: t.head; font.pixelSize: 16; font.weight: Font.DemiBold } Txt { width: parent.width; text: t.body; color: Theme.sub; wrapMode: Text.WordWrap; maximumLineCount: 2 } }
        Sym { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; name: "chevron-right"; s: 16; color: Theme.sub } MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: t.hit() } }
    // The list of things to tick
    component Parts: Flickable { contentHeight: pc.height; clip: true; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
        Rectangle { id: pc; width: parent.width; height: col.height; radius: 14; color: Theme.card; border.width: 1; border.color: Theme.line
            Column { id: col; width: parent.width; Repeater { model: w.parts; Item { id: p; required property var modelData; required property int index; readonly property bool on: !w.off[modelData.id]; width: col.width; height: 46
                Rectangle { visible: p.index > 0; x: 48; width: parent.width - 48; height: 1; color: Theme.line } Rectangle { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 6; color: p.on ? Theme.accent : "transparent"; border.width: p.on ? 0 : 2; border.color: Theme.a(Theme.sub, .6); Sym { visible: p.on; anchors.centerIn: parent; name: "check"; s: 14; color: "#FFFFFF" } }
                Txt { x: 48; height: parent.height; width: parent.width - 230; text: p.modelData.name; font.weight: Font.Medium } Txt { anchors.right: parent.right; anchors.rightMargin: 16; height: parent.height; color: Theme.sub; font.pixelSize: 12; text: p.modelData.kind === "apps" ? p.modelData.files + (p.modelData.files === 1 ? " app" : " apps") : w.files(p.modelData.files) + (p.modelData.bytes ? ", " + w.size(p.modelData.bytes) : "") }
                MouseArea { anchors.fill: parent; onClicked: { const o = Object.assign({}, w.off); if (p.on) o[p.modelData.id] = true; else delete o[p.modelData.id]; w.off = o } } } } } } }

    // ---- where to?
    Item { visible: w.page === "home"; anchors.fill: parent
        AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 58; icon: "nexos-transfer"; s: 104 } Big { y: 178; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Take everything with you" } Small { y: 216; width: 500; anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; text: "All you need is a USB stick or hard drive. It works between Nexos computers, and with Windows." }
        Column { anchors.horizontalCenter: parent.horizontalCenter; y: 284; width: Math.min(560, parent.width - 60); spacing: 12
            Tile { sym: "download"; head: "Get my things from another computer"; body: "From a drive that was filled on Nexos or on Windows"; onHit: w.bring() }
            Tile { sym: "share"; head: "Take my things to another computer"; body: "Copies them to a drive. Nothing here is changed or removed."; onHit: w.pack() } } }

    // ---- to a drive
    Item { visible: w.page === "pack"; anchors.fill: parent; anchors.margins: 28; anchors.topMargin: 52
        Big { text: "What should come along?" }
        Row { y: 46; spacing: 10; Txt { height: 32; text: "Drive"; color: Theme.sub } Picker { visible: (w.drives || []).length > 0; width: 290; options: (w.drives || []).map((d, i) => [i, d.name + (d.free !== undefined ? ", " + w.size(d.free) + " free" : "")]); value: w.di; onPicked: v => { w.di = v; w.mount() } } Txt { visible: !!w.drives && !w.drives.length; height: 32; text: "Plug in a USB stick or hard drive."; font.weight: Font.DemiBold; color: Theme.warn } Spinner { visible: !w.drives; width: 20; height: 20; y: 6 }
            Txt { height: 32; leftPadding: 8; text: "Name"; color: Theme.sub } Field { id: nameF; width: 190; maximumLength: 40 } }
        Parts { y: 94; width: parent.width; height: parent.height - 94 - 96 }
        Txt { y: parent.height - 82; width: parent.width; color: w.drive && w.drive.free !== undefined && w.picked + 5e7 > w.drive.free ? Theme.bad : Theme.text; font.weight: Font.DemiBold; text: !w.scanned ? "Looking at your files…" : w.size(w.picked) + (w.drive && w.drive.free !== undefined && w.picked + 5e7 > w.drive.free ? ". That doesn't fit on this drive." : w.drive && w.drive.fs === "vfat" ? ". Files over 4 GB don't fit on this kind of drive (FAT)." : "") }
        Txt { y: parent.height - 62; width: parent.width; font.pixelSize: 12; color: Theme.sub; text: w.off.logins ? "The drive isn't locked: whoever has it can read what's on it." : "Careful: with the Firefox passwords on it, whoever has the drive can use them." }
        Row { anchors.bottom: parent.bottom; spacing: 10; Btn { implicitHeight: 36; primary: true; text: "Copy to the drive"; enabled: w.scanned && !!w.drive && w.drive.ready && w.picked + 5e7 < (w.drive.free || 0) && w.parts.some(p => !w.off[p.id]) && nameF.text.trim() !== ""; onClicked: w.run(["nexos-transfer", "pack", w.drive.path, nameF.text.trim(), w.parts.filter(p => !w.off[p.id]).map(p => p.id).join(",")], "pack") } Btn { implicitHeight: 36; text: "Back"; onClicked: { w.stop(); w.page = "home" } } Txt { visible: !!w.drive && !w.drive.ready; height: 36; color: Theme.warn; text: "This drive can't be written to." } } }

    // ---- from a drive
    Item { visible: w.page === "bring"; anchors.fill: parent; anchors.margins: 28; anchors.topMargin: 52
        Big { text: w.made.length ? "Which one?" : "Plug in the drive" }
        Small { visible: !w.made.length; y: 44; width: parent.width; text: "It shows up here by itself.\n\nHaven't filled one yet?\n\n•  On the other Nexos computer, open Transfer and choose “Take my things to another computer”.\n\n•  On Windows, open “Nexos Transfer.exe”. It's on every drive that Transfer has filled, and on the Nexos page on GitHub. The button below puts it on your drive." }
        Column { visible: w.made.length > 0; y: 54; width: parent.width; spacing: 10; Repeater { model: w.made; Tile { required property var modelData; sym: modelData.kind === "windows" ? "window" : "disk"; head: modelData.name + (modelData.whole ? "" : " (not finished)"); body: w.day(modelData.made) + ", " + w.size(modelData.bytes) + ", on " + modelData.drive; onHit: w.what(modelData) } } }
        Row { anchors.bottom: parent.bottom; spacing: 10; Btn { implicitHeight: 36; text: "Back"; onClicked: w.page = "home" } Btn { visible: !w.made.length && !!w.drive && w.drive.ready; implicitHeight: 36; text: tool.done_ ? "It's on the drive" : "Put the Windows app on " + (w.drive ? w.drive.name : ""); id: tool; property bool done_: false; onClicked: Sys.run(["sh", "-c", "mkdir -p \"$1/Nexos Transfer\" && cp /usr/share/nexos/transfer/* \"$1/Nexos Transfer/\" && sync -f \"$1\"", "sh", w.drive.path], c => { if (!c) done_ = true }) } } }

    // ---- what to take
    Item { visible: w.page === "what"; anchors.fill: parent; anchors.margins: 28; anchors.topMargin: 52
        Big { text: w.from ? w.from.name : "" } Txt { y: 38; color: Theme.sub; text: w.from ? "From " + w.day(w.from.made) + (w.from.kind === "windows" ? ", a Windows PC" : "") : "" }
        Parts { y: 74; width: parent.width; height: parent.height - 74 - 84 }
        Txt { y: parent.height - 72; width: parent.width; font.weight: Font.DemiBold; text: w.size(w.picked) + (w.from && !w.from.whole ? ". This one wasn't finished, so something may be missing." : "") }
        Row { anchors.bottom: parent.bottom; spacing: 10; Btn { implicitHeight: 36; primary: true; text: "Bring it over"; enabled: w.parts.some(p => !w.off[p.id]); onClicked: w.run(["nexos-transfer", "bring", w.from.folder, w.parts.filter(p => !w.off[p.id]).map(p => p.id).join(",")], "bring") } Btn { implicitHeight: 36; text: "Look at the files"; onClicked: Sys.spawn(["xdg-open", w.from.folder]) } Btn { implicitHeight: 36; text: "Back"; onClicked: w.page = w.made.length > 1 ? "bring" : "home" } } }

    // ---- busy
    Item { visible: w.page === "work"; anchors.fill: parent
        AppIcon { id: ai; anchors.horizontalCenter: parent.horizontalCenter; y: 108; icon: "nexos-transfer"; s: 96; SequentialAnimation on y { running: w.page === "work" && !Theme.still; loops: Animation.Infinite; NumberAnimation { to: 100; duration: 1300; easing.type: Easing.InOutSine } NumberAnimation { to: 108; duration: 1300; easing.type: Easing.InOutSine } } }
        Big { y: 232; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: w.job.app ? "Getting your apps" : w.job.kind === "pack" ? "Copying to the drive" : "Bringing it over" }
        Bar { anchors.horizontalCenter: parent.horizontalCenter; y: 292; width: 440; value: w.job.app ? w.job.i / Math.max(1, w.job.all) : (w.job.p || 0) / Math.max(1, w.job.of || 1) }
        Txt { y: 314; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: Font.DemiBold; text: w.job.app ? w.job.app + " (" + w.job.i + " of " + w.job.all + ")" : w.size(w.job.p || 0) + " of " + w.size(w.job.of || 0) + (w.job.p, w.left) } Txt { y: 338; x: 60; width: parent.width - 120; horizontalAlignment: Text.AlignHCenter; color: Theme.sub; text: w.job.app ? "" : w.job.f || "" }
        Btn { anchors.horizontalCenter: parent.horizontalCenter; y: 392; implicitHeight: 36; text: "Stop"; onClicked: sure.open() } }

    // ---- done
    Item { id: dn; visible: w.page === "done" && !!w.end; anchors.fill: parent; readonly property var e: w.end || ({}); readonly property bool ok: !!e.done; readonly property var n: e.notes || []
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 96; width: 84; height: 84; radius: 42; color: dn.ok ? Theme.good : Theme.warn; Sym { anchors.centerIn: parent; name: dn.ok ? "check" : "info"; s: 46; color: "#FFFFFF" } }
        Big { y: 206; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: dn.ok ? (dn.e.kind === "pack" ? "It's all on the drive" : "Your things are here") : dn.e.error === "space" ? "There isn't enough room" : dn.e.error === "write" ? "The drive can't be written to" : "That didn't work" }
        Small { y: 248; width: 520; anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter
            text: !dn.ok ? (dn.e.error === "space" ? "It needs " + w.size(dn.e.need || 0) + ", and " + w.size(dn.e.free || 0) + " is free. Leave something out, or make room first." : "Unplug the drive, plug it back in and try again." + (dn.e.why ? " (" + dn.e.why + ")" : ""))
                : (dn.e.kind === "pack" ? w.files(dn.e.files) + ". Plug it into the other computer. On Nexos, open Transfer. On Windows, open “Nexos Transfer.exe”, which is on the drive." : w.files(dn.e.files) + " brought over" + (dn.e.same ? ", " + dn.e.same + " were already here" : "") + ". Everything is in its usual place.")
                + (dn.e.renamed ? "\n\n" + dn.e.renamed + " got a number behind the name, because a different file with that name was here." : "") + (dn.e.big && dn.e.big.length ? "\n\n" + dn.e.big.length + " over 4 GB didn't fit on this kind of drive (FAT): " + dn.e.big.slice(0, 3).map(x => x.split("/").pop()).join(", ") : "") + (dn.e.skipped ? "\n\n" + dn.e.skipped + " couldn't be read and were left out." : "")
                + (dn.n.indexOf("firefox-open") >= 0 ? "\n\nFirefox was open, so its bookmarks weren't brought over. Close it and do this once more with only Firefox ticked." : "") + (dn.n.indexOf("bookmarks") >= 0 ? "\n\nThe Chrome or Edge bookmarks are in Documents. In Firefox, choose Bookmarks › Manage bookmarks › Import to use them." : "") + dn.n.filter(x => x.startsWith("apps:")).map(x => "\n\nThese apps couldn't be installed: " + x.slice(5)).join("") }
        Row { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 40; spacing: 10; Btn { visible: dn.ok && dn.e.kind === "pack" && !!w.drive && !!w.drive.dev; implicitHeight: 36; primary: true; text: ej.on ? "You can unplug it" : "Unplug the drive"; enabled: !ej.on; id: ej; property bool on: false; onClicked: Sys.run(["nexos-transfer", "eject", w.drive.dev], (c, o) => { if (o.indexOf("true") >= 0) on = true }) } Btn { implicitHeight: 36; text: "Done"; primary: !ej.visible; onClicked: w.close() } Btn { visible: !dn.ok; implicitHeight: 36; text: "Back"; onClicked: { w.page = "home"; w.look() } } } }
    Popup { id: sure; anchors.centerIn: Overlay.overlay; modal: true; width: 380; padding: 22; background: Rectangle { radius: 16; color: Theme.card; border.width: 1; border.color: Theme.line } contentItem: Column { spacing: 14; Txt { text: "Stop now?"; font.pixelSize: 16; font.weight: Font.Bold } Txt { width: 336; wrapMode: Text.WordWrap; maximumLineCount: 4; color: Theme.sub; text: w.job.kind === "pack" ? "What's on the drive so far is removed again." : "What has been brought over so far stays." } Row { spacing: 8; Btn { primary: true; text: "Keep going"; onClicked: sure.close() } Btn { text: "Stop"; onClicked: { sure.close(); w.stop() } } } } }
}
