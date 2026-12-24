import QtQuick
import QtQuick.Layouts
import "../common"
AppWindow {
    id: w; width: 720; height: 540; minimumWidth: 560; minimumHeight: 380; title: "Activity"
    property var procs: []; property int sel: 0; property string sort: "cpu"; property var cpuH: []; property real cpu: 0; property real mem: 0; property string memT: ""; property var last: null
    function tick() {
        const s = Sys.read("/proc/stat").split("\n")[0].trim().split(/\s+/).slice(1).map(Number), idle = s[3] + s[4], tot = s.reduce((a, b) => a + b, 0)
        if (last) { cpu = 1 - (idle - last[0]) / Math.max(1, tot - last[1]); cpuH = cpuH.concat([cpu]).slice(-60) } last = [idle, tot]
        const m = {}; for (const l of Sys.read("/proc/meminfo").split("\n")) { const p = l.split(/:\s+/); m[p[0]] = parseInt(p[1]) } mem = 1 - m.MemAvailable / m.MemTotal; memT = ((m.MemTotal - m.MemAvailable) / 1048576).toFixed(1) + " of " + (m.MemTotal / 1048576).toFixed(1) + " GB"; gr.requestPaint()
        Sys.run(["ps", "-eo", "pid,user:20,pcpu,rss,comm", "--no-headers", "--sort=-" + (sort === "cpu" ? "pcpu" : "rss")], (c, o) => procs = o.split("\n").slice(0, 60).map(l => { const p = l.trim().split(/\s+/); return { pid: +p[0], user: p[1], cpu: +p[2], mem: +p[3] / 1024, name: p.slice(4).join(" ") } }).filter(p => p.pid && p.name !== "ps"))
    }
    Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: w.tick() }
    Txt { x: 92; y: 12; height: 26; text: "Activity"; font.weight: Font.Bold; font.pixelSize: 15 }
    Row { anchors.right: parent.right; anchors.rightMargin: 16; y: 9; spacing: 8; Btn { text: "Stop app"; danger: w.sel > 0; enabled: w.sel > 0; onClicked: { Sys.run(["kill", String(w.sel)]); w.sel = 0; later.restart() } } Btn { text: "Force stop"; enabled: w.sel > 0; onClicked: { Sys.run(["kill", "-9", String(w.sel)]); w.sel = 0; later.restart() } } Timer { id: later; interval: 500; onTriggered: w.tick() } }
    RowLayout { x: 16; y: 50; width: parent.width - 32; height: 104; spacing: 14
        Card { Layout.fillWidth: true; Layout.preferredWidth: 2; implicitHeight: 104; Item { Layout.fillWidth: true; implicitHeight: 104; Txt { x: 14; y: 10; text: "Processor"; font.weight: Font.DemiBold } Txt { anchors.right: parent.right; anchors.rightMargin: 14; y: 10; text: Math.round(w.cpu * 100) + "%"; color: Theme.sub }
            Canvas { id: gr; x: 14; y: 34; width: parent.width - 28; height: 58; onPaint: { const c = getContext("2d"); c.reset(); const d = w.cpuH; if (d.length < 2) return; c.beginPath(); for (let i = 0; i < d.length; i++) { const x = width - (d.length - 1 - i) * width / 59, y = height - 2 - d[i] * (height - 4); i ? c.lineTo(x, y) : c.moveTo(x, y) } c.strokeStyle = String(Theme.accent); c.lineWidth = 2; c.lineJoin = "round"; c.stroke(); c.lineTo(width, height); c.lineTo(width - (d.length - 1) * width / 59, height); c.closePath(); c.fillStyle = Theme.a(Theme.accent, .16); c.fill() } } } }
        Card { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 104; Item { Layout.fillWidth: true; implicitHeight: 104; Txt { x: 14; y: 10; text: "Memory"; font.weight: Font.DemiBold } Txt { x: 14; y: 36; text: w.memT; color: Theme.sub } Bar { x: 14; y: 68; height: 9; radius: 4.5; width: parent.width - 28; value: w.mem; fill: w.mem > .88 ? Theme.bad : Theme.good } } } }
    Row { x: 16; y: 166; width: parent.width - 32; height: 24; Repeater { model: [["App", .44, ""], ["Processor", .18, "cpu"], ["Memory", .2, "mem"], ["User", .18, ""]]; Txt { required property var modelData; width: parent.width * modelData[1]; height: 24; leftPadding: 12; text: modelData[0] + (w.sort === modelData[2] ? " ↓" : ""); color: w.sort === modelData[2] ? Theme.accent : Theme.sub; font.pixelSize: 12; font.weight: Font.DemiBold; MouseArea { anchors.fill: parent; onClicked: if (modelData[2]) { w.sort = modelData[2]; w.tick() } } } } }
    ListView { x: 16; y: 192; width: parent.width - 32; height: parent.height - y - 12; clip: true; model: w.procs; boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle { id: pr; required property var modelData; required property int index; width: ListView.view.width; height: 29; radius: 7; color: w.sel === modelData.pid ? Theme.accent : index % 2 ? "transparent" : Theme.hover; readonly property color fg: w.sel === modelData.pid ? "#FFFFFF" : Theme.text
            Row { anchors.fill: parent; Repeater { model: [[pr.modelData.name, .44], [pr.modelData.cpu.toFixed(1) + "%", .18], [pr.modelData.mem < 1024 ? Math.round(pr.modelData.mem) + " MB" : (pr.modelData.mem / 1024).toFixed(1) + " GB", .2], [pr.modelData.user, .18]]; Txt { required property var modelData; width: pr.width * modelData[1]; height: 29; leftPadding: 12; text: modelData[0]; color: pr.fg } } }
            MouseArea { anchors.fill: parent; onClicked: w.sel = w.sel === pr.modelData.pid ? 0 : pr.modelData.pid } } }
}
