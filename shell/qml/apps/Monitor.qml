import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Nexos.Native
import "../common"
// Task Manager
AppWindow {
    id: w; width: 920; height: 630; minimumWidth: 720; minimumHeight: 460; title: "Task Manager"
    property string page: ["perf", "startup", "all"].indexOf(Args[0]) >= 0 ? Args[0] : "apps"
    property string sel: ""            // key of the chosen row
    property var info: ({})            // details of the chosen row
    property var stuck: null           // something that was asked to close and hasn't
    property var ask: null             // question on screen
    property string res: "cpu"         // chosen graph
    readonly property bool list: page === "apps" || page === "all"
    readonly property color second: Theme.accent.hslHue > .03 && Theme.accent.hslHue < .18 ? "#2F7DF6" : "#C9740C" // stays apart from the accent, also for color-blind people
    readonly property var pages: [["apps", "Processes", "grid"], ["perf", "Performance", "gauge"], ["startup", "Startup Apps", "rocket"], ["all", "Details", "list"]]
    function size(b) { return b >= 1073741824 ? (b / 1073741824).toFixed(1) + " GB" : b >= 1048576 ? Math.round(b / 1048576) + " MB" : Math.round(b / 1024) + " KB" }
    function rate(b) { return b < 1024 ? "0 KB/s" : b >= 104857600 ? Math.round(b / 1048576) + " MB/s" : b >= 1048576 ? (b / 1048576).toFixed(1).replace(/\.0$/, "") + " MB/s" : Math.round(b / 1024) + " KB/s" }
    function pct(v) { return v > 0 && v < 9.95 ? v.toFixed(1) + "%" : Math.round(v) + "%" }
    function ago(s) { return s < 60 ? "just now" : s < 3600 ? Math.round(s / 60) + " min ago" : s < 86400 ? Math.floor(s / 3600) + " h " + Math.round(s % 3600 / 60) + " min ago" : Math.floor(s / 86400) + " days ago" }
    function span(s) { const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60); return (d ? d + (d === 1 ? " day " : " days ") : "") + (h ? h + " h " : "") + m + " min" }
    function pick(k) { sel = k; info = k ? t.get(k) : ({}) }
    function windowOf(id) { return id ? Windows.list.find(x => (Apps.idForWindow(x.appId) || x.appId) === id) : undefined }
    // Ends what is chosen. Asks first when it's part of the system.
    function end(force) {
        if (!sel || !info.pids) return
        const n = info.name, names = info.names || [], has = l => names.some(x => l.indexOf(x) >= 0)
        if (info.pids.length === 1 && info.cmd && info.cmd.indexOf("nexos monitor") >= 0) { w.close(); return }
        const why = has(["wayfire", "labwc", "nexos-session", "nexos-session-start"]) || (info.kind === "system" && info.mine && has(["systemd", "dbus-daemon"])) ? "This signs you out, and anything you haven't saved is lost."
            : has(["nexos shell"]) ? "The menu bar and the dock disappear for a moment and start again." : !info.mine ? "This is part of the system. Some things may stop working until you restart, and you'll be asked for your password." : ""
        if (why) ask = { title: "Stop “" + n + "”?", text: why, yes: "Stop it", act: () => stop(force) }; else stop(force)
    }
    function stop(force) {
        const s = { name: info.name, pids: info.pids, at: Date.now() }, no = t.sendTo(info.pids, force ? "KILL" : "TERM")
        if (no.length) Sys.run(["pkexec", "kill", force ? "-KILL" : "-TERM"].concat(no.map(String)), () => t.refresh())
        else if (!force) { w.stuck = null; wait.s = s; wait.restart() }
        if (force) w.stuck = null
    }
    Timer { id: wait; property var s: null; interval: 3500; onTriggered: if (s && t.alive(s.pids) > 0) w.stuck = s }
    Timer { interval: 1000; repeat: true; running: !!w.stuck; onTriggered: if (t.alive(w.stuck.pids) === 0) w.stuck = null }
    Tasks { id: t; apps: Apps; list: w.list; view: w.page === "all" ? "all" : "apps"; sort: "cpu"; descending: true; hold: hover.hovered; interval: w.visible ? 2000 : 0
        windows: Windows.list.map(x => Apps.idForWindow(x.appId) || x.appId); filter: find.text
        onSampled: if (w.sel) { const i = get(w.sel); if (i.pid) w.info = i; else w.pick("") } }
    onPageChanged: pick("")
    Connections { target: Sys; function onMessage(m) { if (["apps", "perf", "startup", "all"].indexOf(m) >= 0) { w.page = m; w.raise(); w.requestActivate() } } }
    Shortcut { sequences: [StandardKey.Find]; onActivated: if (w.list) find.forceActiveFocus() }
    Shortcut { sequences: ["Delete"]; enabled: w.sel !== "" && !find.activeFocus; onActivated: w.end(false) }
    Shortcut { sequences: ["Escape"]; onActivated: { if (w.ask) w.ask = null; else if (find.text) find.text = ""; else w.pick("") } }

    // ---- left side
    Rectangle { id: side; width: 196; height: parent.height; color: Theme.side; Behavior on color { ColorAnimation { duration: 200 } }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }
        MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Column { x: 10; y: 52; width: parent.width - 20; spacing: 2
            Repeater { model: w.pages
                Rectangle { id: si; required property var modelData; readonly property bool on: w.page === modelData[0]; width: parent.width; height: 33; radius: 8; color: on ? Theme.accent : sm.containsMouse ? Theme.hover : "transparent"
                    Sym { x: 10; anchors.verticalCenter: parent.verticalCenter; name: si.modelData[2]; s: 17; color: si.on ? "#FFFFFF" : Theme.text }
                    Txt { x: 36; height: parent.height; text: si.modelData[1]; font.weight: Font.Medium; color: si.on ? "#FFFFFF" : Theme.text }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: w.page = si.modelData[0] } } } }
        Column { x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 18; width: parent.width - 36; spacing: 11
            Repeater { model: [["Processor", t.now.cpu || 0, w.pct((t.now.cpu || 0) * 100)], ["Memory", t.now.mem || 0, w.size(t.now.memUsed || 0)]]
                Item { required property var modelData; width: parent.width; height: 26
                    Txt { text: modelData[0]; font.pixelSize: 12; color: Theme.sub } Txt { anchors.right: parent.right; text: modelData[2]; font.pixelSize: 12; font.weight: Font.Medium }
                    Bar { y: 20; width: parent.width; height: 5; value: modelData[1]; fill: modelData[1] > .9 ? Theme.bad : Theme.accent } } } } }

    // ---- top
    Txt { x: side.width + 22; y: 13; height: 28; font.pixelSize: 19; font.weight: Font.Bold; text: { for (const p of w.pages) if (p[0] === w.page) return p[1]; return "" } }
    Field { id: find; visible: w.list; icon: "search"; placeholderText: "Search"; anchors.right: parent.right; anchors.rightMargin: 18 + w.endPad; y: 11; width: 220 }

    // ---- processes and details
    component PIcon: Item { id: pi; property string name; property int s: 20; property color tint: Theme.sub; width: s; height: s
        AppIcon { visible: pi.name !== ""; s: pi.s; icon: pi.name }
        Rectangle { visible: pi.name === ""; anchors.fill: parent; anchors.margins: 1; radius: width * .28; color: Theme.a(pi.tint, .16); Sym { anchors.centerIn: parent; name: "cpu"; s: Math.round(pi.s * .7); color: pi.tint } } }
    readonly property var cols: page === "all" ? [["name", "Name", 0], ["pid", "ID", 66], ["user", "User", 84], ["cpu", "Processor", 84], ["mem", "Memory", 84], ["threads", "Threads", 74], ["disk", "Disk", 92]] : [["name", "Name", 0], ["cpu", "Processor", 100], ["mem", "Memory", 100], ["disk", "Disk", 104]]
    readonly property real rest: { let s = 0; for (const c of cols) s += c[2]; return s }
    Item { id: lp; visible: w.list; x: side.width + 14; y: 52; width: parent.width - x - 14; height: parent.height - y - foot.height
        Row { id: head; width: parent.width - 8; height: 30
            Repeater { model: w.cols
                Item { id: hc; required property var modelData; required property int index; width: modelData[2] || head.width - w.rest; height: 30; readonly property bool on: t.sort === modelData[0]
                    Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 6; color: hm.containsMouse ? Theme.hover : "transparent" }
                    Row { x: hc.index ? parent.width - width - 12 : 10; height: parent.height; spacing: 4; Sym { visible: hc.on && hc.index > 0; name: "chevron-down"; rotation: t.descending ? 0 : 180; s: 10; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } Txt { height: parent.height; text: hc.modelData[1]; font.pixelSize: 12; font.weight: Font.DemiBold; color: hc.on ? Theme.text : Theme.sub } Sym { visible: hc.on && hc.index === 0; name: "chevron-down"; rotation: t.descending ? 180 : 0; s: 10; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } }
                    MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: if (hc.on) t.descending = !t.descending; else { t.descending = ["name", "user", "pid"].indexOf(hc.modelData[0]) < 0; t.sort = hc.modelData[0] } } } } }
        Rectangle { y: 30; width: parent.width; height: 1; color: Theme.line }
        ListView { id: lv; y: 33; width: parent.width; height: parent.height - y; clip: true; model: t; boundsBehavior: Flickable.StopAtBounds; reuseItems: true; focus: true
            ScrollBar.vertical: ScrollBar { policy: lv.contentHeight > lv.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
            HoverHandler { id: hover }
            delegate: Item { id: r
                required property string key; required property int pid; required property string name; required property string sub; required property string icon; required property real cpu; required property real mem; required property real disk; required property int threads; required property string user; required property string state; required property int count; required property bool open; required property int depth; required property bool header; required property bool mine
                required property int index
                readonly property bool on: w.sel === key
                readonly property color fg: on ? "#FFFFFF" : Theme.text
                readonly property color dim: on ? "#D9FFFFFF" : Theme.sub
                width: lv.width - 8; height: header ? (index ? 38 : 30) : 32
                // heat: one colour that gets stronger the more something uses
                component Cell: Item { id: c; property string v; property real heat: 0; property real cw: 80; property bool quiet: false; width: cw; height: 32
                    Rectangle { visible: !r.on && c.heat > .02; anchors.fill: parent; anchors.margins: 1; radius: 5; color: Theme.a(Theme.accent, .06 + .34 * Math.min(1, c.heat)) }
                    Txt { anchors.fill: parent; anchors.rightMargin: 12; horizontalAlignment: Text.AlignRight; text: c.v; color: c.quiet ? r.dim : r.fg } }
                Txt { visible: r.header; x: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 7; text: r.name + "  " + r.count; color: Theme.sub; font.pixelSize: 12; font.weight: Font.DemiBold }
                Rectangle { visible: !r.header; anchors.fill: parent; radius: 7; color: r.on ? Theme.accent : rm.containsMouse ? Theme.hover : "transparent" }
                MouseArea { id: rm; enabled: !r.header; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: e => { lv.forceActiveFocus(); if (e.button === Qt.RightButton) { w.pick(r.key); const p = mapToItem(w.contentItem, e.x, e.y); menu.x = Math.min(p.x, w.width - menu.width - 8); menu.y = Math.min(p.y, w.height - menu.implicitHeight - 8); menu.open() } else w.pick(r.on ? "" : r.key) }
                    onDoubleClicked: if (r.count > 1) t.toggle(r.key) }
                Row { visible: !r.header; height: 32
                    Item { width: r.width - w.rest; height: 32
                        Item { visible: r.count > 1 && w.page === "apps"; x: 3; width: 20; height: 32; Sym { anchors.centerIn: parent; name: "chevron-right"; rotation: r.open ? 90 : 0; s: 11; color: r.dim } MouseArea { anchors.fill: parent; onClicked: t.toggle(r.key) } }
                        PIcon { id: ai; x: (w.page === "apps" ? 26 : 10) + r.depth * 24; s: 20; y: 6; name: r.icon; tint: r.dim }
                        Txt { id: nt; x: ai.x + 29; height: 32; width: Math.min(implicitWidth, parent.width - x - 6); text: r.name + (r.count > 1 ? "  (" + r.count + ")" : ""); color: r.fg }
                        Txt { x: nt.x + nt.width + 9; height: 32; width: Math.max(0, parent.width - x - 6); visible: width > 24; text: r.state || r.sub; color: r.state && !r.on ? Theme.warn : r.dim; font.pixelSize: 12 } }
                    Cell { visible: w.page === "all"; cw: 66; v: String(r.pid); quiet: true }
                    Cell { visible: w.page === "all"; cw: 84; v: r.user; quiet: true }
                    Cell { cw: w.page === "all" ? 84 : 100; v: w.pct(r.cpu); heat: r.cpu / 60; quiet: r.cpu < .05 }
                    Cell { cw: w.page === "all" ? 84 : 100; v: w.size(r.mem); heat: r.mem / Math.max(1, t.now.memTotal || 1) * 3 }
                    Cell { visible: w.page === "all"; cw: 74; v: String(r.threads); quiet: true }
                    Cell { cw: w.page === "all" ? 92 : 104; v: r.mine ? w.rate(r.disk) : "–"; heat: r.disk / 60e6; quiet: r.disk < 1024 } } } }
        Txt { visible: lv.count === 0 && find.text !== ""; anchors.centerIn: lv; text: "Nothing called “" + find.text + "” is running."; color: Theme.sub } }
    Rectangle { id: foot; visible: w.list; x: side.width; anchors.bottom: parent.bottom; width: parent.width - x; height: w.list ? (w.sel ? 62 : 34) : 0; color: Theme.card; Behavior on height { NumberAnimation { duration: Theme.t(160); easing.type: Easing.OutCubic } } clip: true
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Txt { visible: !w.sel; x: 22; height: 34; text: (t.now.processes || 0) + " processes.  Click one to stop it, right-click for more."; color: Theme.sub; font.pixelSize: 12 }
        Item { visible: w.sel !== ""; anchors.fill: parent; anchors.leftMargin: 20; anchors.rightMargin: 18
            PIcon { s: 32; y: 15; name: w.info.icon || "" }
            Column { x: 44; y: 13; width: parent.width - 44 - acts.width - 14; spacing: 3
                Txt { width: parent.width; text: w.info.name || ""; font.weight: Font.DemiBold }
                Txt { width: parent.width; elide: Text.ElideMiddle; font.pixelSize: 12; color: Theme.sub; text: !w.info.pid ? "" : w.page === "all" || w.info.count === 1 ? (w.info.exe || w.info.cmd || w.info.comm) : w.info.count + " processes, started " + w.ago(w.info.age || 0) } }
            Row { id: acts; anchors.right: parent.right; y: 16; spacing: 8
                Btn { visible: !!w.windowOf(w.info.appId); text: "Switch to"; onClicked: { w.windowOf(w.info.appId).activate() } }
                Btn { visible: w.info.mine === true; text: w.info.state === "Paused" ? "Continue" : "Pause"; onClicked: if (w.info.state === "Paused") t.sendTo(w.info.pids, "CONT"); else if (w.info.kind === "system") w.ask = { title: "This can't be paused", text: "“" + w.info.name + "” keeps the desktop running. Pausing it would freeze the screen.", yes: "" }; else t.sendTo(w.info.pids, "STOP") }
                Btn { danger: true; text: "End task"; onClicked: w.end(false) } } } }

    // ---- performance
    component Stat: Column { property string k; property string v; spacing: 2; Txt { text: parent.k; color: Theme.sub; font.pixelSize: 12 } Txt { text: parent.v; font.pixelSize: 17; font.weight: Font.DemiBold } }
    component Key: Row { property color c; property string k; spacing: 7; Rectangle { width: 12; height: 3; radius: 1.5; color: parent.c; anchors.verticalCenter: parent.verticalCenter } Txt { text: parent.k; font.pixelSize: 12; color: Theme.sub } }
    readonly property var graphs: [["cpu", "Processor", w.pct((t.now.cpu || 0) * 100)], ["mem", "Memory", w.size(t.now.memUsed || 0) + " of " + w.size(t.now.memTotal || 0)], ["disk", "Drive", w.rate((t.now.read || 0) + (t.now.write || 0))], ["net", "Network", w.rate((t.now.down || 0) + (t.now.up || 0))], ["gpu", "Graphics", t.now.gpuBusy >= 0 ? w.pct(t.now.gpuBusy * 100) : Sys.env("NEXOS_SOFT") === "1" ? "Processor draws" : "In use"]]
    function top(a, b) { let m = 0; for (const x of (a || []).concat(b || [])) m = Math.max(m, x); for (const s of [102400, 512000, 1048576, 5242880, 10485760, 52428800, 104857600, 524288000, 1073741824, 5368709120]) if (m <= s * .95) return s; return m * 1.1 }
    readonly property real diskTop: top(t.past.read, t.past.write)
    readonly property real netTop: top(t.past.down, t.past.up)
    Item { visible: w.page === "perf"; x: side.width; y: 52; width: parent.width - x; height: parent.height - y
        Column { id: tiles; x: 16; width: 208; spacing: 4
            Repeater { model: 5
                Rectangle { id: gt; required property int index; readonly property var g: w.graphs[index]; readonly property bool on: w.res === g[0]; width: parent.width; height: 62; radius: 11; color: on ? Theme.card : gm.containsMouse ? Theme.hover : "transparent"; border.width: on ? 1 : 0; border.color: Theme.line
                    Rectangle { visible: gt.on; width: 3; height: 26; radius: 1.5; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle { x: 12; y: 11; width: 62; height: 40; radius: 6; color: "transparent"; border.width: 1; border.color: Theme.line; clip: true
                        Graph { anchors.fill: parent; anchors.margins: 1; line: 1.5; points: 60; color: Theme.accent; color2: w.second
                            max: gt.g[0] === "disk" ? w.diskTop : gt.g[0] === "net" ? w.netTop : 1
                            values: t.past[({ cpu: "cpu", mem: "mem", disk: "read", net: "down", gpu: "gpu" })[gt.g[0]]] || []; values2: gt.g[0] === "disk" ? t.past.write || [] : gt.g[0] === "net" ? t.past.up || [] : [] } }
                    Column { x: 86; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 92; spacing: 3; Txt { text: gt.g[1]; font.weight: Font.DemiBold } Txt { width: parent.width; text: gt.g[2]; color: Theme.sub; font.pixelSize: 12 } }
                    MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: w.res = gt.g[0] } } } }
        Flickable { x: tiles.x + tiles.width + 18; width: parent.width - x - 20; height: parent.height; contentHeight: big.height + 20; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: big; width: parent.width; spacing: 14
                Item { width: parent.width; height: 40; Txt { id: bt; text: w.graphs.find(g => g[0] === w.res)[1]; font.pixelSize: 22; font.weight: Font.Bold; height: 40 }
                    Txt { anchors.right: parent.right; height: 40; width: parent.width - bt.width - 20; horizontalAlignment: Text.AlignRight; color: Theme.sub; text: w.res === "cpu" ? t.facts.cpu : w.res === "mem" ? w.size(t.now.memTotal || 0) : w.res === "gpu" ? (Sys.env("NEXOS_GPU").replace(/\(.*/, "").replace("llvmpipe", "No 3D graphics card") || "Unknown") : w.res === "net" ? Sys.env("HOSTNAME") : "" } }
                Rectangle { width: parent.width; height: 214; radius: 12; color: Theme.card; border.width: 1; border.color: Theme.line
                    Txt { x: 14; y: 9; font.pixelSize: 11; color: Theme.sub; text: w.res === "disk" ? w.rate(w.diskTop) : w.res === "net" ? w.rate(w.netTop) : "100%" }
                    Row { anchors.right: parent.right; anchors.rightMargin: 14; y: 9; spacing: 16; visible: w.res === "disk" || w.res === "net"; Key { c: Theme.accent; k: w.res === "disk" ? "Reading" : "Downloading" } Key { c: w.second; k: w.res === "disk" ? "Writing" : "Uploading" } }
                    Graph { id: bg; x: 14; y: 30; width: parent.width - 28; height: 154; rows: 4; grid: Theme.line; points: 60; color: Theme.accent; color2: w.second; max: w.res === "disk" ? w.diskTop : w.res === "net" ? w.netTop : 1
                        values: w.res === "cpu" ? t.past.cpu || [] : w.res === "mem" ? t.past.mem || [] : w.res === "disk" ? t.past.read || [] : w.res === "net" ? t.past.down || [] : t.past.gpu || []
                        values2: w.res === "disk" ? t.past.write || [] : w.res === "net" ? t.past.up || [] : [] }
                    Txt { visible: w.res === "gpu" && !(t.now.gpuBusy >= 0); anchors.centerIn: bg; width: bg.width - 60; wrapMode: Text.WordWrap; elide: Text.ElideNone; horizontalAlignment: Text.AlignHCenter; color: Theme.sub; text: Sys.env("NEXOS_SOFT") === "1" ? "This computer has no 3D graphics Nexos can use, so the processor draws the screen." : "This graphics card doesn't report how busy it is." }
                    // point at the graph to read a value
                    Rectangle { visible: gh.hovered && tip.text !== ""; x: bg.x + tip.at; y: bg.y; width: 1; height: bg.height; color: Theme.sub }
                    Rectangle { visible: gh.hovered && tip.text !== ""; x: Math.max(6, Math.min(parent.width - width - 6, bg.x + tip.at - width / 2)); y: bg.y + 4; width: tip.implicitWidth + 18; height: 24; radius: 7; color: Theme.dark ? "#3A3E4B" : "#FFFFFF"; border.width: 1; border.color: Theme.line; Txt { id: tip; anchors.centerIn: parent; font.pixelSize: 12; readonly property int back: Math.max(0, Math.min(59, Math.round((bg.width - gh.point.position.x) / (bg.width / 59)))); readonly property real at: bg.width - back * bg.width / 59
                        text: { const v = bg.values, i = v.length - 1 - back; if (i < 0) return ""; const f = x => w.res === "disk" || w.res === "net" ? w.rate(x) : w.pct(x * 100); return f(v[i]) + (bg.values2.length ? "  /  " + f(bg.values2[i] || 0) : "") + (back ? "   " + back * 2 + " s ago" : "   now") } } }
                    Item { anchors.fill: bg; HoverHandler { id: gh } }
                    Txt { x: 14; y: 190; font.pixelSize: 11; color: Theme.sub; text: "2 minutes ago" } Txt { anchors.right: parent.right; anchors.rightMargin: 14; y: 190; font.pixelSize: 11; color: Theme.sub; text: "Now" } }
                // processor: one bar for each core
                Row { visible: w.res === "cpu" && (t.now.cores || []).length > 1; width: parent.width; spacing: 6; readonly property int n: (t.now.cores || []).length
                    Repeater { model: parent.n; Column { required property int index; readonly property real v: (t.now.cores || [])[index] || 0; width: (big.width - 6 * (parent.n - 1)) / parent.n; spacing: 5
                        Rectangle { width: parent.width; height: 40; radius: 6; color: Theme.dark ? "#14FFFFFF" : "#0D000000"; clip: true; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(3, parent.height * parent.parent.v); radius: 4; color: Theme.accent } }
                        Txt { width: parent.width; visible: width > 26; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; color: Theme.sub; text: Math.round(parent.v * 100) + "%" } } } }
                // memory: what it is used for
                Column { visible: w.res === "mem"; width: parent.width; spacing: 9
                    Row { id: mb; width: parent.width; height: 16; spacing: 2; readonly property real tot: Math.max(1, t.now.memTotal || 1); readonly property real cache: Math.max(0, Math.min(t.now.memCache || 0, tot - (t.now.memUsed || 0)))
                        Rectangle { height: 16; radius: 4; width: (parent.width - 4) * (t.now.memUsed || 0) / mb.tot; color: Theme.accent } Rectangle { height: 16; radius: 4; width: (parent.width - 4) * mb.cache / mb.tot; color: Theme.a(Theme.accent, .38) } Rectangle { height: 16; radius: 4; width: Math.max(0, (parent.width - 4) * (mb.tot - (t.now.memUsed || 0) - mb.cache) / mb.tot); color: Theme.dark ? "#1FFFFFFF" : "#14000000" } }
                    Row { spacing: 20; Repeater { model: [["Used by apps and the system", Theme.accent], ["Ready to reuse", Theme.a(Theme.accent, .38)], ["Free", Theme.dark ? "#1FFFFFFF" : "#14000000"]]; Row { required property var modelData; spacing: 7; Rectangle { width: 10; height: 10; radius: 3; color: modelData[1]; anchors.verticalCenter: parent.verticalCenter } Txt { text: modelData[0]; font.pixelSize: 12; color: Theme.sub } } } } }
                Flow { width: parent.width; spacing: 30
                    Repeater { model: w.res === "cpu" ? [["In use", w.pct((t.now.cpu || 0) * 100)], ["Speed", t.now.ghz ? t.now.ghz.toFixed(2) + " GHz" : "–"], ["Cores", String(t.facts.cores)], ["Processes", String(t.now.processes || "–")], ["Threads", String(t.now.threads || 0)], ["On for", w.span(t.now.uptime || 0)]].concat(t.now.temp > 0 ? [["Temperature", Math.round(t.now.temp) + " °C"]] : [])
                            : w.res === "mem" ? [["In use", w.size(t.now.memUsed || 0)], ["Available", w.size((t.now.memTotal || 0) - (t.now.memUsed || 0))], ["Ready to reuse", w.size(t.now.memCache || 0)], ["Squeezed", w.size(t.now.swapUsed || 0) + " of " + w.size(t.now.swapTotal || 0)]]
                            : w.res === "disk" ? [["Busy", w.pct((t.now.diskBusy || 0) * 100)], ["Reading", w.rate(t.now.read || 0)], ["Writing", w.rate(t.now.write || 0)]]
                            : w.res === "net" ? [["Downloading", w.rate(t.now.down || 0)], ["Uploading", w.rate(t.now.up || 0)], ["Received", w.size(t.now.rxTotal || 0)], ["Sent", w.size(t.now.txTotal || 0)]] : t.now.gpuBusy >= 0 ? [["Busy", w.pct(t.now.gpuBusy * 100)]] : []
                        Stat { required property var modelData; k: modelData[0]; v: modelData[1] } } }
                Txt { visible: w.res === "mem" && (t.now.swapTotal || 0) > 0; width: parent.width; wrapMode: Text.WordWrap; elide: Text.ElideNone; color: Theme.sub; font.pixelSize: 12; text: "Squeezed: when memory gets tight, Nexos compresses what you aren't using instead of slowing down on the drive." }
                Column { visible: w.res === "disk"; width: parent.width; spacing: 10; id: vols; property var l: []
                    onVisibleChanged: if (visible) Sys.run(["df", "-B1", "--output=target,used,size", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "efivarfs", "-x", "overlay", "-x", "iso9660"], (c, o) => l = o.split("\n").slice(1).map(x => x.trim().split(/\s+/)).filter(x => x.length === 3 && !/^\/(boot|run|sys|proc|dev)/.test(x[0])))
                    Repeater { model: vols.l; Item { required property var modelData; width: vols.width; height: 34; Txt { text: modelData[0] === "/" ? "Nexos" : modelData[0].split("/").pop(); font.weight: Font.Medium } Txt { anchors.right: parent.right; text: w.size(modelData[2] - modelData[1]) + " free of " + w.size(modelData[2]); color: Theme.sub; font.pixelSize: 12 } Bar { y: 23; width: parent.width; height: 7; value: modelData[1] / modelData[2]; fill: value > .92 ? Theme.bad : Theme.accent } } } } } } }

    // ---- startup apps
    Scroll { id: sp; visible: w.page === "startup"; pad: 0; x: side.width + 22; y: 56; width: parent.width - x - 20; height: parent.height - y; property var l: []; function load() { l = Apps.startup() } onVisibleChanged: if (visible) load(); Component.onCompleted: load()
        ColumnLayout { width: parent.width; spacing: 14
            Txt { Layout.fillWidth: true; text: "These open by themselves a few seconds after you sign in. Fewer is faster."; color: Theme.sub; wrapMode: Text.WordWrap; elide: Text.ElideNone }
            Card { visible: sp.l.length > 0; Repeater { model: sp.l; Row_ { id: sr; required property var modelData; required property int index; text: modelData.name; pic: modelData.icon || "application-x-executable"; last: index === sp.l.length - 1
                Btn { flat: true; icon: "trash"; implicitWidth: 34; onClicked: { Apps.removeStartup(sr.modelData.file); sp.load() } } Toggle { on: sr.modelData.on; anchors.verticalCenter: parent.verticalCenter; onToggled: v => { Apps.setStartup(sr.modelData.file, v); sp.load() } } } } }
            Txt { visible: sp.l.length === 0; Layout.topMargin: 20; Layout.alignment: Qt.AlignHCenter; text: "Nothing starts by itself."; font.weight: Font.DemiBold }
            Btn { Layout.alignment: sp.l.length ? Qt.AlignLeft : Qt.AlignHCenter; text: "Add an app"; icon: "plus"; onClicked: { af.text = ""; adder.open(); af.forceActiveFocus() } } } }
    component Pop: Popup { id: pp; padding: 6; background: Rectangle { radius: 12; color: Theme.card; border.width: 1; border.color: Theme.dark ? "#33FFFFFF" : "#26000000" } enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.t(110) } } exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(90) } } }
    Pop { id: adder; modal: true; width: 340; height: 400; x: (w.width - width) / 2; y: (w.height - height) / 2
        contentItem: Item { Field { id: af; width: parent.width; icon: "search"; placeholderText: "Which app?" }
            ListView { y: 40; width: parent.width; height: parent.height - y; clip: true; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {} model: Apps.list.filter(a => a.name.toLowerCase().indexOf(af.text.toLowerCase()) >= 0 && ["nexos-install", "nexos-launcher"].indexOf(a.id) < 0)
                delegate: Rectangle { id: ar; required property var modelData; width: ListView.view.width; height: 36; radius: 7; color: am.containsMouse ? Theme.hover : "transparent"; AppIcon { x: 8; s: 24; anchors.verticalCenter: parent.verticalCenter; icon: ar.modelData.icon } Txt { x: 42; width: parent.width - 50; height: parent.height; text: ar.modelData.name } MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { Apps.addStartup(ar.modelData.id); adder.close(); sp.load() } } } } } }
    // ---- right-click menu
    Pop { id: menu; width: 226; readonly property var items: !w.info.pid ? [] : [w.windowOf(w.info.appId) ? ["Switch to", () => w.windowOf(w.info.appId).activate()] : null, w.info.count > 1 && w.page === "apps" ? ["Show or hide its processes", () => t.toggle(w.sel)] : null, ["End task", () => w.end(false)], ["Force stop", () => w.end(true)], null,
            w.info.exe ? ["Open where it is", () => Sys.spawn(["thunar", w.info.exe.replace(/ \(deleted\)$/, "").replace(/\/[^\/]*$/, "")])] : null, ["Copy details", () => Sys.copy(w.info.name + "\n" + w.info.cmd + "\nID " + w.info.pids.join(", "))], ["Search the web", () => Sys.spawn(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent((w.info.comm || w.info.name) + " linux process")])], w.page === "apps" ? ["Show in Details", () => { const p = w.info.pid; w.page = "all"; find.text = String(p) }] : null].filter(x => x)
        contentItem: Column { Repeater { model: menu.items; Rectangle { required property var modelData; width: menu.width - 12; height: 29; radius: 7; color: mm.containsMouse ? Theme.accent : "transparent"; Txt { x: 11; height: parent.height; width: parent.width - 20; text: modelData[0]; color: mm.containsMouse ? "#FFFFFF" : Theme.text } MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { const f = modelData[1]; menu.close(); f() } } } } } }
    // ---- "it isn't closing"
    Rectangle { visible: opacity > 0; opacity: w.stuck ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.t(160) } } anchors.horizontalCenter: foot.horizontalCenter; y: w.height - 130; width: sk.width + 28; height: 50; radius: 14; color: Theme.card; border.width: 1; border.color: Theme.dark ? "#33FFFFFF" : "#26000000"
        Row { id: sk; x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 10; Txt { height: 30; text: (w.stuck ? w.stuck.name : "") + " isn't closing." } Btn { text: "Wait"; onClicked: { wait.s = w.stuck; w.stuck = null; wait.restart() } } Btn { danger: true; text: "Force stop"; onClicked: { t.sendTo(w.stuck.pids, "KILL"); w.stuck = null } } } }
    // ---- questions
    Rectangle { anchors.fill: parent; z: 300; visible: !!w.ask; color: "#59000000"; MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: w.ask = null }
        Rectangle { anchors.centerIn: parent; width: 380; height: qc.height + 44; radius: 16; color: Theme.card; border.width: 1; border.color: Theme.line; MouseArea { anchors.fill: parent }
            Column { id: qc; x: 24; y: 22; width: parent.width - 48; spacing: 10; Txt { width: parent.width; text: w.ask ? w.ask.title : ""; font.pixelSize: 16; font.weight: Font.Bold } Txt { width: parent.width; text: w.ask ? w.ask.text : ""; wrapMode: Text.WordWrap; elide: Text.ElideNone; color: Theme.sub; lineHeight: 1.2 }
                Row { anchors.right: parent.right; spacing: 8; topPadding: 6; Btn { text: w.ask && w.ask.yes ? "Cancel" : "OK"; onClicked: w.ask = null } Btn { visible: !!w.ask && !!w.ask.yes; danger: true; text: w.ask && w.ask.yes ? w.ask.yes : ""; onClicked: { const f = w.ask.act; w.ask = null; f() } } } } } }
}
