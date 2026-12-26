import QtQuick
import QtQuick.Layouts
import "../common"
AppWindow {
    id: w; width: 980; height: 680; minimumWidth: 760; minimumHeight: 480; title: "Store"
    property string tab: Args[0] === "games" ? "Game" : Args[0] || "home"
    property var cache: ({}); property var list: []; property bool loading: false; property bool offline: false; property var detail: null; property var installed: ({}); property var jobs: ({}); property bool shots: false
    readonly property string api: "https://flathub.org/api/v2/"
    readonly property var tabs: [["home", "Discover", "star"], ["Game", "Games", "game"], ["Network", "Chat & Web", "chat"], ["AudioVideo", "Music & Video", "music"], ["Graphics", "Art & Design", "brush"], ["Development", "Coding", "code"], ["Office", "Work & School", "book"], ["Utility", "Tools", "grid"], [], ["android", "Android", "phone"], ["mine", "Installed", "check"]]
    readonly property var picks: ["com.valvesoftware.Steam", "org.vinegarhq.Sober", "org.prismlauncher.PrismLauncher", "com.discordapp.Discord", "com.spotify.Client", "com.usebottles.bottles", "com.obsproject.Studio", "org.libreoffice.LibreOffice", "org.godotengine.Godot", "com.unity.UnityHub", "org.blender.Blender", "org.kde.krita"]
    readonly property var nick: ({ "org.vinegarhq.Sober": "Roblox (Sober)", "org.prismlauncher.PrismLauncher": "Minecraft (Prism)", "org.gimp.GIMP": "GIMP" })
    Connections { target: Sys; function onMessage(t) { if (t === "games") { w.tab = "Game"; w.raise() } else w.order(t) } }
    function get(url, cb, body) { const x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState !== 4) return; if (x.status === 200) { w.offline = false; try { cb(JSON.parse(x.responseText)) } catch (e) { cb(null) } } else { if (x.status === 0) w.offline = true; cb(null) } }; x.open(body ? "POST" : "GET", api + url); if (body) { x.setRequestHeader("Content-Type", "application/json"); x.send(JSON.stringify(body)) } else x.send() }
    function norm(h) { return h ? { id: h.app_id || h.id, name: nick[h.app_id || h.id] || h.name, sum: h.summary || "", icon: h.icon || "", dev: h.developer_name || "", verified: h.verification_verified === true, desc: h.description || "", shots: h.screenshots || [] } : null }
    function mineList() { Sys.run(["flatpak", "list", "--app", "--columns=application,name,version,size"], (c, o) => { const m = {}; for (const l of o.split("\n")) { const f = l.split("\t"); if (f[0]) m[f[0]] = { id: f[0], name: f[1], ver: f[2], size: f[3] } } w.installed = m }) }
    function open(t) {
        tab = t; detail = null; q.text = ""; list = []; if (t === "mine" || t === "android") { mineList(); return }
        if (cache[t]) { list = cache[t]; return } loading = true
        if (t === "home") { let left = picks.length; const r = []; picks.forEach((p, i) => get("appstream/" + p, d => { r[i] = norm(d); if (--left === 0) { const ok = r.filter(x => x); loading = false; if (ok.length) cache[t] = ok; if (w.tab === t) list = ok } })) }
        else get("collection/category/" + t, d => { loading = false; const r = d ? d.hits.map(norm) : []; if (r.length) cache[t] = r; if (w.tab === t) list = r })
    }
    function search(s) { if (!s.trim()) { open(tab); return } loading = true; get("search", d => { loading = false; if (q.text === s) list = d ? d.hits.map(norm) : [] }, { query: s, filters: [] }) }
    function view(a) { detail = a; if (!a.desc || !a.shots.length) get("appstream/" + a.id, d => { const n = norm(d); if (n && detail && detail.id === a.id) detail = n }) }
    function start(id) { if (!Apps.launch(id)) { Apps.refresh(); if (!Apps.launch(id)) Sys.spawn(["flatpak", "run", id]) } }
    function job(id, v) { const j = Object.assign({}, jobs); if (v) j[id] = v; else delete j[id]; jobs = j }
    function install(a, remove) {
        if (jobs[a.id]) return; job(a.id, { p: 0, t: remove ? "Removing" : "Getting ready" })
        const cmd = remove ? "flatpak uninstall --user -y --noninteractive " + a.id : "flatpak remote-add --user --if-not-exists flathub /etc/flatpak/remotes.d/flathub.flatpakrepo && flatpak install --user -y flathub " + a.id
        let log = ""
        Sys.stream(["script", "-qefc", cmd, "/dev/null"], t => { log = (log + t).slice(-3000); const m = t.match(/(\d{1,3})%/g); const n = t.match(/(\d+)\/(\d+)/); if (m || n) { const o = jobs[a.id] || {}; job(a.id, { p: m ? parseInt(m[m.length - 1]) / 100 : o.p, t: (n ? n[1] + " of " + n[2] : o.t) || "Installing" }) } }, c => {
            job(a.id, null); mineList(); Apps.refresh(); Sys.run(["nexos", "msg", "apps"]); if (c) Sys.run(["notify-send", "-a", "Store", "-i", "nexos-store", (remove ? "Couldn't remove " : "Couldn't install ") + a.name, /space/i.test(log) ? "There isn't enough free space." : /resolve|network|connect/i.test(log) ? "Check your internet and try again." : log.replace(/\x1b\[[0-9;?]*[a-zA-Z]/g, "").trim().split("\n").pop().slice(0, 140)]); else if (!remove) Sys.run(["notify-send", "-a", "Store", "-i", "nexos-store", a.name + " is installed", "Find it in Apps."]) })
    }
    // "search:discord" and "install:com.discordapp.Discord", from Nesu
    function order(t) {
        const s = String(t || "").match(/^(search|install):(.+)$/); if (!s) { if (tabs.some(x => x[0] === t)) open(t); return }
        raise(); requestActivate(); if (s[1] === "search") { tab = "home"; detail = null; q.text = s[2]; return }
        if (!/^[A-Za-z0-9_.-]+$/.test(s[2])) return
        get("appstream/" + s[2], d => { const n = norm(d); if (!n) return; view(n); if (!installed[n.id]) install(n) }) }
    Component.onCompleted: { mineList(); if (/^(?:search|install):/.test(Args[0] || "")) { tab = "home"; open(tab); order(Args[0]) } else open(tab) }
    Rectangle { id: side; width: 206; height: parent.height; color: Theme.side; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Field { id: q; x: 12; y: 46; width: parent.width - 24; icon: "search"; placeholderText: "Search"; onTextChanged: st.restart(); Timer { id: st; interval: 380; onTriggered: if (q.text) { if (w.tab === "mine" || w.tab === "android") w.tab = "home"; w.detail = null; w.search(q.text) } else if (!w.list.length || w.cache[w.tab] !== w.list) w.open(w.tab) } }
        Column { x: 10; y: 92; width: parent.width - 20; spacing: 2; Repeater { model: w.tabs; Item { id: ti; required property var modelData; width: parent.width; height: modelData.length ? 34 : 14
            Rectangle { visible: ti.modelData.length > 0; anchors.fill: parent; radius: 8; readonly property bool on: w.tab === ti.modelData[0]; color: on ? Theme.accent : tm.containsMouse ? Theme.hover : "transparent"; Sym { x: 10; anchors.verticalCenter: parent.verticalCenter; name: ti.modelData[2] || ""; s: 17; color: parent.on ? "#FFFFFF" : Theme.accent } Txt { x: 37; height: parent.height; text: ti.modelData[1] || ""; font.weight: Font.Medium; color: parent.on ? "#FFFFFF" : Theme.text } MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: w.open(ti.modelData[0]) } } } } } }
    component Get: Item { id: g; property var app; readonly property var j: w.jobs[app.id]; readonly property bool have: !!w.installed[app.id]; width: 86; height: 28
        Btn { visible: !g.j; anchors.fill: parent; text: g.have ? "Open" : "Get"; primary: !g.have; onClicked: g.have ? w.start(g.app.id) : w.install(g.app) }
        Column { visible: !!g.j; anchors.fill: parent; spacing: 4; Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; color: Theme.sub; text: g.j ? g.j.t : "" } Bar { width: parent.width; value: g.j ? g.j.p : 0; busy: g.j ? !g.j.p : false } } }
    Item { x: side.width; width: parent.width - x; height: parent.height
        // ---- lists
        Scroll { id: lst; anchors.fill: parent; pad: 24; visible: !w.detail && w.tab !== "android" && (w.tab !== "mine" || !!q.text)
            Column { width: parent.width; spacing: 18
                Txt { text: q.text ? "Results for “" + q.text + "”" : (w.tabs.find(t => t[0] === w.tab) || ["", ""])[1]; font.pixelSize: 24; font.weight: Font.Bold }
                Rectangle { visible: w.tab === "home" && !q.text; width: parent.width; height: 168; radius: 18; clip: true; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#1C9FB5" } GradientStop { position: .55; color: "#3E6DF0" } GradientStop { position: 1; color: "#7A4FE8" } }
                    Txt { x: 26; y: 30; text: "One place for all your apps"; color: "#FFFFFF"; font.pixelSize: 24; font.weight: Font.Bold } Txt { x: 26; y: 66; width: parent.width * .55; text: "Linux apps here, Android apps from F-Droid, and Windows programs you double-click."; color: "#E6FFFFFF"; font.pixelSize: 14; wrapMode: Text.WordWrap; lineHeight: 1.25; elide: Text.ElideNone }
                    Row { x: 26; y: 122; spacing: 8; Btn { text: "Android"; icon: "phone"; onClicked: w.open("android") } Btn { text: "Windows"; icon: "window"; onClicked: Sys.spawn(["nexos", "settings", "windows"]) } }
                    Repeater { model: ["nexos-android", "nexos-windows", "nexos-store"]; AppIcon { required property int index; required property string modelData; icon: modelData; s: 92; x: parent.width - 292 + index * 92; y: 38 + (index % 2) * 18; rotation: -8 + index * 8 } } }
                Row { visible: w.loading; spacing: 12; Spinner {} Txt { height: 24; text: "Loading apps…"; color: Theme.sub } }
                Card { width: parent.width; visible: w.offline && !w.loading && !w.list.length; Row_ { icon: "wifi-off"; tint: Theme.warn; text: "You're offline"; sub: "Connect to the internet to browse the Store."; last: true; Btn { text: "Network settings"; onClicked: Sys.spawn(["nexos", "settings", "network"]) } Btn { text: "Try again"; onClicked: w.open(w.tab) } } }
                Txt { visible: !w.loading && !w.offline && !w.list.length; text: "Nothing found."; color: Theme.sub }
                Grid { width: parent.width; columns: Math.max(1, Math.floor(width / 330)); columnSpacing: 14; rowSpacing: 12; readonly property real cw: (width - (columns - 1) * 14) / columns
                    Repeater { model: w.list; Rectangle { id: ac; required property var modelData; width: parent.cw; height: 82; radius: 14; color: Theme.card; border.width: 1; border.color: am.containsMouse ? Theme.a(Theme.accent, .5) : Theme.line
                        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: w.view(ac.modelData) }
                        Image { x: 13; y: 13; width: 56; height: 56; source: ac.modelData.icon; sourceSize: Qt.size(112, 112); asynchronous: true; smooth: true; mipmap: true }
                        Column { x: 82; width: parent.width - 190; anchors.verticalCenter: parent.verticalCenter; spacing: 3; Txt { width: parent.width; text: ac.modelData.name; font.weight: Font.DemiBold; font.pixelSize: 14 } Txt { width: parent.width; text: ac.modelData.sum; color: Theme.sub; font.pixelSize: 12; wrapMode: Text.WordWrap; maximumLineCount: 2 } }
                        Get { app: ac.modelData; anchors.right: parent.right; anchors.rightMargin: 13; anchors.verticalCenter: parent.verticalCenter } } } } } }
        // ---- one app
        Scroll { anchors.fill: parent; pad: 26; visible: !!w.detail
            Column { width: parent.width; spacing: 18
                Btn { flat: true; icon: "chevron-left"; text: "Back"; onClicked: w.detail = null }
                Item { width: parent.width; height: 104; Image { width: 104; height: 104; source: w.detail ? w.detail.icon : ""; sourceSize: Qt.size(208, 208); smooth: true; mipmap: true } Column { x: 124; width: parent.width - 250; anchors.verticalCenter: parent.verticalCenter; spacing: 5; Txt { width: parent.width; text: w.detail ? w.detail.name : ""; font.pixelSize: 24; font.weight: Font.Bold } Txt { width: parent.width; text: w.detail ? w.detail.sum : ""; color: Theme.sub; font.pixelSize: 14 } Row { spacing: 5; Txt { text: w.detail ? w.detail.dev : ""; color: Theme.sub; font.pixelSize: 12 } Sym { visible: !!w.detail && w.detail.verified; name: "check"; s: 14; color: Theme.good } Txt { visible: !!w.detail && w.detail.verified; text: "Verified"; color: Theme.good; font.pixelSize: 12 } } } Get { app: w.detail || ({ id: "" }); anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 104; height: 32 } }
                ListView { width: parent.width; height: 250; orientation: ListView.Horizontal; spacing: 12; clip: true; visible: count > 0; model: w.detail ? (w.detail.shots || []).slice(0, 6).map(s => { const z = (s.sizes || []).slice().sort((a, b) => Math.abs(parseInt(a.width) - 752) - Math.abs(parseInt(b.width) - 752)); return z.length ? z[0].src : "" }).filter(x => x) : []; delegate: Rectangle { required property string modelData; height: 250; width: si.status === Image.Ready ? 250 * si.implicitWidth / Math.max(1, si.implicitHeight) : 400; radius: 10; color: Theme.field; Image { id: si; anchors.fill: parent; source: parent.modelData; asynchronous: true; fillMode: Image.PreserveAspectFit; smooth: true } } }
                Text { width: parent.width; text: w.detail ? w.detail.desc : ""; textFormat: Text.StyledText; wrapMode: Text.WordWrap; color: Theme.text; font.family: Theme.font; font.pixelSize: 14; lineHeight: 1.35; onLinkActivated: l => Sys.spawn(["xdg-open", l]) }
                Btn { visible: !!w.detail && !!w.installed[w.detail.id]; text: "Uninstall"; icon: "trash"; onClicked: w.install(w.detail, true) }
                Txt { width: parent.width; wrapMode: Text.WordWrap; color: Theme.sub; font.pixelSize: 12; text: w.detail ? "From Flathub  ·  " + w.detail.id : "" } } }
        // ---- installed
        Scroll { anchors.fill: parent; pad: 24; visible: w.tab === "mine" && !w.detail && !q.text
            Column { width: parent.width; spacing: 18; Txt { text: "Installed"; font.pixelSize: 24; font.weight: Font.Bold } Txt { visible: Object.keys(w.installed).length === 0; text: "Apps you get from the Store show up here."; color: Theme.sub }
                Card { width: parent.width; visible: Object.keys(w.installed).length > 0; Repeater { model: Object.keys(w.installed); Row_ { id: ir; required property string modelData; required property int index; readonly property var a: w.installed[modelData] || ({}); text: a.name || ""; sub: (a.size || "") + (a.ver ? "  ·  " + a.ver : ""); last: index === Object.keys(w.installed).length - 1; AppIcon { icon: ir.modelData; s: 30 } Btn { text: "Open"; onClicked: Apps.launch(ir.modelData) } Btn { text: w.jobs[ir.modelData] ? "Removing…" : "Uninstall"; enabled: !w.jobs[ir.modelData]; onClicked: w.install({ id: ir.modelData, name: ir.a.name }, true) } } } }
                Btn { visible: Object.keys(w.installed).length > 0; text: up.busy ? "Updating…" : "Update all"; id: up; property bool busy: false; enabled: !busy; onClicked: { busy = true; Sys.run(["flatpak", "update", "--user", "-y", "--noninteractive"], () => { busy = false; w.mineList() }) } } } }
        // ---- android
        Scroll { anchors.fill: parent; pad: 24; visible: w.tab === "android" && !w.detail
            Column { width: parent.width; spacing: 18; Txt { text: "Android"; font.pixelSize: 24; font.weight: Font.Bold }
                Card { width: parent.width; Row_ { icon: "phone"; tint: "#22A565"; text: "Android support"; sub: "Set up Android, start and stop it, or remove it"; link: true; onClicked: Sys.spawn(["nexos", "settings", "android"]) } Row_ { icon: "download"; tint: Theme.accent; text: "Install an .apk file"; sub: "Double-click any .apk in Files, or open your Downloads"; link: true; last: true; onClicked: Sys.spawn(["xdg-open", Sys.home + "/Downloads"]) } }
                Txt { visible: aa.model.length > 0; text: "Your Android apps"; font.weight: Font.DemiBold; font.pixelSize: 16 }
                Flow { width: parent.width; spacing: 10; Repeater { id: aa; model: Apps.list.filter(a => a.kind === "Android"); Item { id: ai; required property var modelData; width: 104; height: 112; AppIcon { s: 60; x: 22; y: 8; icon: ai.modelData.icon } Txt { y: 76; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: ai.modelData.name } MouseArea { anchors.fill: parent; onClicked: Apps.launch(ai.modelData.id) } } } } } }
    }
}
