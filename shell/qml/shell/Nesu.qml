import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import org.kde.layershell as LS
import Nexos.Native
import "../common"
import "nesu.js" as Mind
// Nesu, the assistant: a small panel in the corner. nesu.js decides what a sentence means, this file listens, answers and does it.
Window {
    id: w
    required property var shell
    readonly property var phone: shell.phone
    property bool open: false
    property real on: open ? 1 : 0
    Behavior on on { NumberAnimation { duration: Theme.t(w.open ? 340 : 170); easing.type: w.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: .9 } }
    property bool typing: false          // opened by hand, so the keyboard goes here
    property string mood: "idle"         // idle, listening, thinking, speaking
    property real level: 0
    property string you: ""              // what was said or typed
    property string say: "What can I do for you?"
    property var card: null
    property var chips: []
    property string foot: ""             // small print under the answer
    property var ask: null               // the question Nesu is waiting on
    property bool asked: false           // and it has been repeated once
    property bool aloud: false           // this conversation is by voice
    property bool again: false
    property string last: ""
    property var later: []
    property var before: []              // for "undo"
    property var items: []               // timers and alarms. Reminders and events are with the agenda.
    readonly property var everything: items.concat(shell.agenda.pending).sort((a, b) => a.at - b.at)
    property var ringing: null; onRingingChanged: if (ringing) shell.saver(false)
    property bool locked: false          // nobody gets to talk to it through the lock screen
    onLockedChanged: if (locked) { if (!ringing) hide(); voice.stop() } else wake.restart()
    property string zone: ""
    readonly property bool voiceOn: voice.installed
    readonly property bool waiting: Config.nesu !== false && Config.nesuHey === true && voice.installed && !locked && !shell.busyCalling && !shell.gaming   // listening all the time costs speed a game could use
    readonly property string home: Sys.home + "/.local/share/nexos"
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorRight
    LS.Window.margins.top: 30
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-nesu"
    LS.Window.keyboardInteractivity: open && typing ? (held ? LS.Window.KeyboardInteractivityOnDemand : LS.Window.KeyboardInteractivityExclusive) : LS.Window.KeyboardInteractivityNone
    property bool held: false            // the keyboard has arrived, so other windows may take it back
    width: 430; height: Math.min(Screen.height - 40, 660); color: "transparent"; visible: open || on > .01
    onActiveChanged: if (active && typing) grab.restart(); else if (!active && open && typing && held && !hh.hovered && !voice.busy) away.restart()
    Timer { id: grab; interval: 250; onTriggered: { w.held = true; q.forceActiveFocus() } }
    Timer { id: away; interval: 400; onTriggered: if (!w.active && w.typing && !w.ringing) w.hide() }
    function region() { Sys.inputRegion(w, [Qt.rect(box.x, box.y, box.width, box.height)]) }
    onVisibleChanged: if (visible) region()

    // ---------------------------------------------------------------- opening and closing
    function show(how) {
        if (Config.nesu === false || locked) return
        shell.popup = ""; shell.search = false; shell.launcher = false; bye.stop()
        if (!open) { you = ""; card = null; foot = ""; ask = null; chips = first(); say = Mind.greet(new Date(), ""); q.text = "" }
        open = true; aloud = how !== "type"
        held = false; typing = how === "type" || how === "both"; if (typing) q.forceActiveFocus(); if (how === "both") listen()
    }
    function first() { const l = voice.installed ? [] : ["Get my voice"]; return l.concat(["Set up my computer", phone.linked ? "Read my messages" : "Link my phone", "What can you do?"]) }
    function hide() { if (!open) return; open = false; typing = false; held = false; ask = null; aloud = false; mood = "idle"; if (ringing) quiet(); if (voice.running) voice.send("stop") }
    function toggle() { if (open) hide(); else show(voice.installed && !locked ? "both" : "type") }
    function command(t) {
        if (t === "") toggle(); else if (t === "type") show("type"); else if (t === "pause") { held_ = true; voice.stop() } else if (t === "resume") { held_ = false; wake.restart() } else if (t === "check") voice.check()
        else if (!locked) { if (!open) show("type"); talk(t, false) } }
    property bool held_: false
    Timer { id: bye; interval: 7000; onTriggered: if (!hh.hovered && !w.ringing && w.mood !== "listening" && q.text === "") w.hide(); else restart() }

    // ---------------------------------------------------------------- ears and voice
    Voice { id: voice; property bool busy: w.mood === "listening" || w.mood === "speaking"
        onEvent: e => {
            switch (e.e) {
            case "ready": w.trouble = ""; break
            case "listening": w.mood = "listening"; w.you = ""; if (w.open && Config.uiSounds !== false) Sys.sound("listen"); break
            case "level": w.level = e.v; break
            case "wake": if (w.locked) { voice.stop(); break } if (!w.open) w.show("wake"); w.aloud = true; w.ask = null; w.mood = "listening"; w.you = ""; bye.stop(); break
            case "partial": w.you = e.t; break
            case "heard": if (w.locked) break; w.level = 0; w.you = e.t; w.mood = "thinking"; Qt.callLater(() => w.talk(e.t, true)); break
            case "silence": w.level = 0; w.mood = "idle"; if (e.dead && w.open) { w.typing = true; w.ask = null; w.tell(w.deaf, null, ["Sound settings"]); break } if (!w.ringing && q.text === "" && !(w.typing && !w.last)) { bye.interval = w.typing ? 6000 : 1500; bye.restart() } break
            case "speaking": w.mood = "speaking"; break
            case "spoken": if (w.mood === "speaking") w.mood = "idle"; w.after(); break
            case "error": w.trouble = e.t; w.level = 0; if (w.mood === "listening" || w.mood === "idle" && w.open && w.aloud) { w.mood = "idle"; w.typing = true; w.tell(e.t === "microphone" ? "I can't hear you: this computer has no microphone right now. You can type instead." : "My voice didn't start. You can type instead.", null, ["Sound settings"]) } break
            case "gone": if (w.mood !== "thinking") w.mood = "idle"; if (w.waiting && !w.held_ && ++w.falls < 4) wake.restart(); break
            }
        } }
    readonly property string deaf: Sys.env("NEXOS_VM") === "oracle" ? "I only hear silence. In the VirtualBox window, open Devices › Audio and tick Audio Input. Until then you can type." : "I only hear silence. Check that the microphone is on. Until then you can type."
    property string trouble: ""
    property int falls: 0
    Timer { id: wake; interval: 4000; onTriggered: w.attend() }
    onWaitingChanged: { falls = 0; if (waiting) Qt.callLater(attend); else if (voice.running) { if (open) voice.send("wake off"); else voice.stop() } }
    function attend() { if (!waiting || held_) return; if (voice.running) voice.send("wake on"); else start() }
    function start() { voice.start({ wake: waiting && !held_, source: Config.nesuMic || "", speed: Config.nesuSpeed || 1, own: Config.nesuOwn || [] }) }
    function listen() { bye.stop(); aloud = true; mood = "listening"; level = 0; if (!voice.running) start(); voice.send("listen") }
    Connections { target: Config; function onChanged(k) { if (k === "nesuMic" || k === "nesuOwn" || k === "nesuSpeed") { if (voice.running && !w.open) { voice.stop(); w.falls = 0 } } else if (k === "nesuHey" || k === "nesu") voice.check() } }
    function after() { // once an answer has been said, or shown
        if (!open || ringing) return
        if (aloud && voice.installed && (ask || again)) { again = false; listen() } else if (aloud) { bye.interval = 7000; bye.restart() } }

    // ---------------------------------------------------------------- understanding and answering
    readonly property var names: ({ "nexos-launcher": 1 })
    function state() {
        const now = new Date(), l = Windows.list.map(x => Apps.idForWindow(x.appId)).filter(x => x), p = phone
        return { now: now, user: "", apps: Apps.list.map(a => ({ id: a.id, name: a.name })), open: l, cfg: cfgs(), contacts: p.contacts, threads: p.threads, missed: p.recent.filter(c => c.dir === "missed"), nets: nets,
            items: everything, events: shell.agenda.soon, ringing: !!ringing, filming: !!shell.recording, ask: ask, asked: asked, chips: chips, card: card, last: last, phone: { linked: p.linked, calls: p.calls, texts: p.texts, call: p.call.state ? p.call : null, last: p.recent[0] || null },
            papers: Sys.files("/usr/share/backgrounds/nexos", ["*.jpg", "*.png"]).map(f => f.name.replace(/\.[^.]*$/, "")).concat(living), looks: Theme.looks.concat(Config.looks || []).map(x => x.name), volume: Sys.volume, brightness: Sys.brightness, hasBrightness: Sys.hasBrightness, hasBattery: Sys.hasBattery, battery: Sys.battery, charging: Sys.charging, voice: voice.installed, version: Sys.version, heard: true } }
    function cfgs() { const o = {}; for (const k of ["dark", "nightLight", "dnd", "dockAutohide", "dockMagnify", "dockTrash", "wobbly", "uiSounds", "glass", "reduceMotion", "clock24", "clockSeconds", "clockDate", "barLoad", "barMenus", "startupAnimation", "startupSound", "wallpaperAuto", "accentAuto", "darkAuto", "tapToClick", "naturalScroll", "updateAlerts", "nesuHey", "nesuSpeak", "dockSize", "cursorSize"]) o[k] = Config[k]; return o }
    readonly property var living: ["Lake", "City", "Flow Day"]
    property var nets: []
    function talk(t, spoken) {
        t = t.trim(); if (!t || locked) return
        you = t; q.text = ""; aloud = spoken; mood = "thinking"; bye.stop()
        if (t === "Get my voice") { Sys.spawn(["nexos", "settings", "nesu"]); hide(); return }
        if (t === "Sound settings") { Sys.spawn(["nexos", "settings", "sound"]); hide(); return }
        Sys.run(["nmcli", "-t", "-g", "NAME", "connection", "show"], (c, o) => nets = o.split("\n").filter(x => x && x !== "lo"))
        let r; try { r = Mind.think(t, state()) } catch (e) { console.warn("nesu:", e); r = { say: "Something went wrong in my head. Try saying it another way.", do: [] } }
        obey(r) }
    function obey(r) {
        ask = r.ask || null; asked = r.tried === true; again = r.again === true; chips = r.chips || []; foot = r.note || ""; card = r.card || null
        const hush = r.do.some(a => a.a === "hide")
        if (hush) { mood = "idle"; hide() }
        for (const a of r.do) { try { act(a) } catch (e) { console.warn("nesu can't", a.a, e) } }
        if (hush || (!r.say && r.do.length)) return            // the action gives the answer
        speak(r.say, r) }
    function speak(s, r) {
        say = s; last = s; mood = "idle"
        if (aloud && voice.installed && Config.nesuSpeak !== false && s) { if (!voice.running) start(); mood = "speaking"; voice.send("say " + Mind.spoken(s)) } else after() }
    // An answer that took a moment to find
    function tell(s, c, k, f) { if (!open) return; card = c || null; chips = k || []; foot = f || ""; speak(s) }

    // ---------------------------------------------------------------- doing things
    function set(k, v) { const o = {}; o[k] = v; before = before.slice(-9).concat([[k, Config[k]]]); Config.set(k, v) }
    function many(o) { before = before.slice(-9).concat([Object.keys(o).map(k => [k, Config[k]])]); Config.merge(o) }
    function wins(id) { return shell.windowsOf(id) }
    function get(url, cb) { const x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState !== 4) return; let d = null; if (x.status === 200) try { d = JSON.parse(x.responseText) } catch (e) {} cb(d, x.status) }; x.open("GET", url); x.setRequestHeader("Api-User-Agent", "Nexos/" + Sys.version + " (https://github.com/andpersan/nexos)"); x.timeout = 9000; x.send() }
    readonly property string offline: "I can't reach the internet right now."
    function quietly(f) { slow.f = f; slow.restart() }
    Timer { id: slow; property var f; interval: 280; onTriggered: if (f) f() }
    function act(a) {
        const go = c => Sys.spawn(c), top = Windows.active
        switch (a.a) {
        case "config": set(a.k, a.v); break
        case "open": { const l = wins(a.id); if (l.length && a.id !== "foot") l[0].activate(); else shell.start(a.id); break }
        case "close": for (const x of wins(a.id)) x.closeWindow(); break
        case "settings": go(["nexos", "settings", a.v]); break
        case "url": go(["xdg-open", a.v]); break
        case "search": go(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(a.v)]); break
        case "folder": go(a.v === "trash:///" ? ["thunar", a.v] : ["xdg-open", Sys.home + "/" + a.v]); break
        case "msg": shell.command(a.v); break
        case "volume": Sys.setVolume(a.v); if (Sys.muted) Sys.toggleMute(); shell.osd.show("volume"); break
        case "mute": if (Sys.muted !== a.v) Sys.toggleMute(); shell.osd.show("volume"); break
        case "brightness": Sys.setBrightness(a.v); shell.osd.show("sun"); break
        case "radio": radio(a.k, a.v, a.quiet); break
        case "join": Sys.run(["nmcli", "connection", "up", "id", a.v], c => { if (c) tell("That didn't work. Pick the network here.", null, ["Open network settings"]) }); break
        case "paper": { const k = Theme.dark && Config.wallpaperAuto ? "wallpaperDark" : "wallpaper"; if (a.v && a.v[0] === "#") set(k, a.v); else if (living.indexOf(a.v) >= 0) set(k, "living:" + a.v); else if (a.v) { const f = Sys.files("/usr/share/backgrounds/nexos", ["*.jpg", "*.png"]).find(f => f.name.replace(/\.[^.]*$/, "") === a.v); if (f) set(k, f.path) } else { before = before.concat([[k, Config[k]]]); shell.nextPaper() } break }
        case "look": { const l = Theme.looks.concat(Config.looks || []).find(x => x.name === a.v); if (l) { const v = Theme.readLook(); before = before.slice(-9).concat([Object.keys(v).map(k => [k, v[k]])]); Theme.useLook(l.set) } break }
        case "undo": { const l = before.slice(), x = l.pop(); before = l; if (!x) { tell("There's nothing to undo."); break } if (Array.isArray(x[0])) { const o = {}; for (const p of x) o[p[0]] = p[1]; Config.merge(o) } else Config.set(x[0], x[1]); tell("OK, I put it back."); break }
        case "dock": { const l = Config.dockApps.filter(x => x !== a.id); if (a.v) l.push(a.id); set("dockApps", l); break }
        case "widget": { const l = (Config.widgets || []).slice(), n = l.length; l.push({ t: a.v, x: ({ clock: .37, note: .78 })[a.v] || .05, y: ({ calendar: .36, system: .68 })[a.v] || .1 + n * .02 }); set("widgets", l); break }
        case "startup": Apps.addStartup(a.v); break
        case "later": later = later.concat([a.v]); break
        case "now": { const l = later; later = []; for (const x of l) act(x); break }
        case "power": if (a.v === "lock") quietly(() => shell.lock()); else { const v = a.v; slow.interval = 1400; quietly(() => { slow.interval = 280; shell.doPower(v) }) } break
        case "trash": Sys.run(["gio", "trash", "--empty"], () => { if (Config.uiSounds) Sys.sound("trash") }); break
        case "shot": quietly(() => go(["nexos-screenshot", "full"])); break
        case "scantext": quietly(() => go(["nexos-screenshot", "text"])); break
        case "film": quietly(() => shell.record("full")); break
        case "run": go(a.v); break
        case "saver": quietly(() => shell.saver(true)); break
        case "intro": shell.command("intro"); break
        case "type": { const v = a.v; quietly(() => Sys.run(["wtype", v])); break }
        case "win": if (a.v === "desktop") shell.command("desktop"); else if (a.v === "overview") quietly(() => shell.command("overview")); else if (a.v === "closeall") { for (const x of Windows.list) x.closeWindow() } else if (top) { if (a.v === "min") top.setMinimized(true); else if (a.v === "max") top.setMaximized(!top.maximized); else if (a.v === "full") quietly(() => top.setFullscreen(!top.fullscreen)); else if (a.v === "close") top.closeWindow() } break
        case "add": add(a); break
        case "drop": lose(a.id); break
        case "event": shell.agenda.addEvent(a.e); break
        case "unevent": shell.agenda.dropEvent(a.id); break
        case "quiet": quiet(); break
        case "snooze": if (ringing) { const t = ringing.text; quiet(); add({ kind: "alarm", at: Date.now() + 540000, text: t || "" }) } break
        case "note": jot(a.v); break
        case "notes": go(["nexos", "notes"]); break
        case "readnotes": { const l = Sys.read(Sys.home + "/Documents/Notes/Quick Notes.txt").split("\n").map(x => x.replace(/^- /, "").trim()).filter(x => x); if (l.length) tell(l.length > 1 ? "You have " + l.length + " notes. The last one is: " + l[l.length - 1] + "." : "You have one note: " + l[0] + ".", { t: "list", rows: l.slice(-6).reverse() }, ["Open notes"]); else tell("There are no notes yet. Say “write a note”."); break }
        case "list": shopping(a); break
        case "media": media(a.v); break
        case "weather": sky(a); break
        case "timein": geo(a.v, g => { if (!g) { tell(g === null ? offline : "I don't know a place called " + a.v + "."); return } Sys.run(["env", "TZ=" + g.timezone, "date", Config.clock24 ? "+%H:%M|%A" : "+%-I:%M %p|%A"], (c, o) => { const p = o.trim().split("|"); tell("It's " + p[0] + " on " + p[1] + " in " + g.name + ".", { t: "big", text: p[0] }) }) }); break
        case "lookup": lookup(a); break
        case "info": info(a.v); break
        case "find": find(a.v); break
        case "storepage": go(["nexos", "store", a.v]); break
        case "call": phone.dial(a.n, a.name || ""); if (phone.calls === "bt") hideSoon.restart(); break
        case "text": phone.text(a.n, a.body); break
        case "read": phone.seen(a.id); break
        case "answer": phone.answer(); break
        case "hangup": phone.hangup(); break
        } }
    Timer { id: hideSoon; interval: 1800; onTriggered: w.hide() }
    function radio(k, v, hush) {
        if (k === "wifi") Sys.run(["sh", "-c", "nmcli -t -f TYPE device | grep -qx wifi || exit 9; nmcli radio wifi " + (v ? "on" : "off")], c => { if (c) tell(c === 9 ? "This computer has no Wi-Fi." : "I couldn't change the Wi-Fi.") ; Sys.refreshNet() })
        else Sys.run(["sh", "-c", "ls /sys/class/bluetooth 2>/dev/null | grep -q . || exit 9; " + (v ? "rfkill unblock bluetooth; timeout 5 bluetoothctl power on" : "timeout 5 bluetoothctl power off") + " >/dev/null"], c => { if (c && !hush) tell(c === 9 ? "This computer has no Bluetooth." : "I couldn't change Bluetooth.") }) }
    function media(v) {
        if (v === "what") { Sys.run(["playerctl", "metadata", "--format", "{{title}}|{{artist}}"], (c, o) => { const p = o.trim().split("|"); if (c || !p[0]) tell("Nothing is playing."); else tell("This is “" + p[0] + "”" + (p[1] ? " by " + p[1] : "") + ".") }); return }
        Sys.run(["playerctl", v], c => { if (c) tell(v === "play" ? "There's nothing to play yet. Tell me what you'd like to hear." : "Nothing is playing.", null, v === "play" ? ["Open YouTube"] : []); else tell(({ pause: "Paused.", play: "Playing.", next: "Next one.", previous: "Going back." })[v]) }) }
    function info(k) {
        if (k === "disk") Sys.run(["df", "-B1", "--output=avail,size", Sys.home], (c, o) => { const n = (o.split("\n")[1] || "").trim().split(/\s+/); tell("You have " + Math.round(n[0] / 1e9) + " GB free of " + Math.round(n[1] / 1e9) + " GB.") })
        else if (k === "memory") Sys.run(["sh", "-c", "awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print t, a}' /proc/meminfo"], (c, o) => { const n = o.trim().split(" "); tell("This computer has " + (n[0] / 1048576).toFixed(1).replace(/\.0$/, "") + " GB of memory, and " + (n[1] / 1048576).toFixed(1) + " GB of it is free.", null, ["Open Task Manager"]) })
        else if (k === "usage") { const d = shell.usage.d, l = d ? Object.keys(d.apps).map(a => [d.apps[a], (d.names || {})[a] || a]).sort((a, b) => b[0] - a[0]) : [], sum = l.reduce((a, x) => a + x[0], 0), sp = s => { const m = Math.max(1, Math.round(s / 60)), h = Math.floor(m / 60); return (h ? h + (h === 1 ? " hour" : " hours") + (m % 60 ? " and " : "") : "") + (m % 60 || !h ? m % 60 + (m % 60 === 1 ? " minute" : " minutes") : "") }
            tell(Config.usage === false ? "I don't keep track of that. You can turn it on under Screen Time." : sum < 60 ? "Not even a minute yet today." : "You've been here for " + sp(sum) + " today" + (l.length > 1 && l[0][0] > 120 ? ", most of it in " + l[0][1] + "." : "."), null, ["Open screen time"]) }
        else if (k === "ip") Sys.run(["sh", "-c", "ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.*src \\([0-9.]*\\).*/\\1/p'"], (c, o) => { const i = o.trim(); tell(i ? "Your address on this network is " + i + "." : "You're not connected to a network.") })
        else if (k === "net") Sys.run(["nmcli", "networking", "connectivity", "check"], (c, o) => { const s = o.trim(), n = Sys.net.name || (Sys.net.type === "ethernet" ? "a cable" : ""); tell(s === "full" ? "Yes, you're online" + (n ? " through " + n : "") + "." : s === "none" ? "You're not connected." : "You're connected" + (n ? " to " + n : "") + ", but the internet isn't answering.") }) }
    // Up to 1.4, notes and the shopping list were plain files in Documents. They move into the apps; the old list is kept next to Nesu's data.
    function older() {
        const mine = f => { const l = Sys.read(Sys.home + "/Documents/" + f).split("\n").filter(x => x.trim()); return l.length && l.every(x => x.startsWith("- ")) ? l.map(x => x.slice(2).trim()) : null }
        const n = mine("Notes.txt"), q = Sys.home + "/Documents/Notes/Quick Notes.txt"; if (n && !Sys.exists(q)) Sys.run(["mkdir", "-p", Sys.home + "/Documents/Notes"], () => { if (Sys.write(q, ["Quick notes"].concat(n.map(x => "- " + x)).join("\n") + "\n")) Sys.run(["rm", Sys.home + "/Documents/Notes.txt"]) })
        const l = mine("Shopping List.txt"); if (l) { const have = shell.agenda.shop(); shell.agenda.shopSet(have.concat(l.filter(x => have.indexOf(x) < 0))); Sys.run(["mv", Sys.home + "/Documents/Shopping List.txt", home + "/Shopping List (old).txt"]) } }
    function jot(t) { const f = Sys.home + "/Documents/Notes/Quick Notes.txt"; Sys.write(f, (Sys.read(f) || "Quick notes").split("\n").filter(x => x.trim()).concat(["- " + t]).join("\n") + "\n") }
    function shopping(a) { const l = shell.agenda.shop(); let n = l
        if (a.op === "read") { tell(l.length ? "On your list: " + Mind.list(l) + "." : "Your shopping list is empty.", l.length ? { t: "list", rows: l } : null, l.length ? ["Open reminders"] : []); return }
        if (a.op === "add") { for (const x of a.v.split(/, *| and /)) if (x.trim() && !n.some(y => y.toLowerCase() === x.trim().toLowerCase())) n = n.concat([Mind.cap(x.trim())]) } else if (a.op === "remove") { const c = Mind.closest(a.v, l.map(x => [[x], x]), .7); if (!c) { tell(Mind.cap(a.v) + " isn't on your list."); return } n = l.filter(x => x !== c.it) } else n = []
        shell.agenda.shopSet(n); card = n.length ? { t: "list", rows: n } : null }

    // ---- the internet: weather from Open-Meteo, facts from Wikipedia, apps from Flathub. Only the words of the question are sent.
    readonly property bool us: Config.nesuUnits === "F" || (Config.nesuUnits !== "C" && /^(?:America\/(?:New_York|Chicago|Denver|Los_Angeles|Phoenix|Detroit|Boise|Anchorage|Juneau|Sitka|Nome|Menominee|Indiana|Kentucky|North_Dakota)|Pacific\/Honolulu|US\/)/.test(zone))
    function geo(name, cb) { get("https://geocoding-api.open-meteo.com/v1/search?count=1&language=en&format=json&name=" + encodeURIComponent(name), d => cb(d === null ? null : d.results && d.results[0] || undefined)) }
    function sky(a) {
        const c = a.city || Config.nesuCity || (zone.indexOf("/") > 0 ? zone.split("/").pop().replace(/_/g, " ") : ""); if (!c) { ask = { k: "city", day: a.day, q: a.q }; tell("Which city are you in?"); return }
        geo(c, g => { if (!g) { tell(g === null ? offline : "I don't know a place called " + c + "."); return }
            get("https://api.open-meteo.com/v1/forecast?latitude=" + g.latitude + "&longitude=" + g.longitude + "&current=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=5&timezone=auto" + (us ? "&temperature_unit=fahrenheit" : ""), d => {
                if (!d || !d.current) { tell(offline); return } const r = Mind.weather(d, g.name, a.day, a.q, us); tell(r.say, r.card, [], a.city || Config.nesuCity ? "Weather by Open-Meteo.com" : "Weather by Open-Meteo.com. Not in " + g.name + "? Set your city in Settings › Nesu.") }) }) }
    function lookup(a) {
        const wiki = "https://en.wikipedia.org/", web = () => { act({ a: "search", v: a.full || a.q }); tell("Here's what the web says.") }
        const page = k => get(wiki + "api/rest_v1/page/summary/" + encodeURIComponent(k), (d, st) => {
            const t = d && d.extract && d.type !== "disambiguation" ? Mind.lived(d, a.full) || Mind.brief(d.extract, a.full) : ""; if (!t) { if (st === 0) tell(offline); else web(); return }
            tell(t, { t: "article", name: d.title, img: d.thumbnail ? d.thumbnail.source : "", url: d.content_urls ? d.content_urls.desktop.page : wiki + "wiki/" + encodeURIComponent(k) }, ["Search the web for " + a.q], "From Wikipedia") })
        const seek = (kind, next) => get(wiki + "w/rest.php/v1/search/" + kind + "?limit=1&q=" + encodeURIComponent(a.q), (d, st) => { const p = d && d.pages && d.pages[0]; if (p) page(p.key); else if (st === 0) tell(offline); else next() })
        seek("page", () => seek("title", web)) }
    function find(v) {
        const x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState !== 4) return; let d = null; if (x.status === 200) try { d = JSON.parse(x.responseText) } catch (e) {} if (!d) { tell(offline); return }
            const l = (d.hits || []).filter(h => h.app_id && h.name), c = Mind.closest(Mind.shop(v), l.slice(0, 12).map(h => [[h.name, h.name.split(" ")[0]], h]), .6), h = c ? c.it : l[0]; if (!h) { tell("The Store has nothing called " + Mind.cap(v) + "."); return }
            ask = { k: "yes", yes: { say: "I'm on it. The Store shows how far it is.", do: [{ a: "storepage", v: "install:" + h.app_id }] } }; tell("I found " + h.name + ". Should I install it?", { t: "app", name: h.name, sub: h.summary || "", img: h.icon || "" }, ["Yes", "No"]) }
        x.open("POST", "https://flathub.org/api/v2/search"); x.setRequestHeader("Content-Type", "application/json"); x.timeout = 9000; x.send(JSON.stringify({ query: Mind.shop(v), filters: [] })) }

    // ---------------------------------------------------------------- timers, alarms and reminders
    function keep(l) { items = l.slice().sort((a, b) => a.at - b.at); Sys.write(home + "/nesu.json", JSON.stringify(items)); plan() }
    function lose(id) { if (String(id).startsWith("r:")) shell.agenda.dropReminder(id.slice(2)); else keep(items.filter(i => i.id !== id)) }
    function add(a) { if (a.kind === "reminder") { shell.agenda.remind(a.text || "", a.at, a.rep); return } keep(items.concat([{ id: Date.now().toString(36) + Math.floor(Math.random() * 1e4), kind: a.kind, at: a.at, len: a.len || 0, rep: a.rep || null, text: a.text || "" }])) }
    function plan() { due.stop(); if (items.length) { due.interval = Math.max(50, Math.min(3600000, items[0].at - Date.now())); due.start() } }
    Timer { id: due; onTriggered: w.check() }
    Connections { target: Sys; function onTick() { if (w.items.length && w.items[0].at < Date.now() - 1500) w.check() } } // after the computer slept
    function check() {
        const n = Date.now(), now = items.filter(i => i.at <= n); if (!now.length) { plan(); return }
        const rest = items.filter(i => i.at > n); for (const i of now) if (i.rep && i.rep.length) { const d = new Date(i.at); do d.setDate(d.getDate() + 1); while (i.rep.indexOf(d.getDay()) < 0 || d.getTime() <= n); rest.push(Object.assign({}, i, { at: d.getTime() })) }
        keep(rest)
        for (const i of now) { const late = n - i.at > 600000
            if (late) { note(i.kind === "timer" ? "Your timer ended" : "You missed an alarm", "While the computer was off, at " + Mind.clock(new Date(i.at), { cfg: { clock24: Config.clock24 } })); continue }
            ring(i) } }
    function remind(i, late) { if (Config.uiSounds !== false || late) Sys.sound("text"); if (locked || ringing) return; show("quiet"); typing = false; ask = null; aloud = voice.installed; tell((late ? "You missed a reminder: " : "Reminder: ") + i.text + ".", { t: "quote", text: i.text }, ["OK", "In 10 minutes"]); ask = { k: "remindwhen", text: i.text }; again = false; bye.interval = 20000 }
    function note(t, b) { Sys.run(["notify-send", "-a", "Nesu", "-i", "nexos-nesu", t, b]) }
    function ring(i) { if (voice.running) voice.send("stop"); ringing = i; rung = 0; loop.start(); Sys.sound("alarm"); if (locked) note(i.kind === "timer" ? "Time's up" : "Alarm", i.text || ""); open = true; typing = false; bye.stop(); mood = "speaking"; ask = null; you = ""; foot = ""; chips = i.kind === "timer" ? ["Stop"] : ["Stop", "Snooze"]; card = null; say = i.kind === "timer" ? (i.text ? i.text + ": time's up!" : "Time's up! " + Mind.cap(Mind.long(i.len)) + " are over.").replace("1 minute are", "1 minute is").replace("1 hour are", "1 hour is") : (i.text || "Good " + (new Date().getHours() < 12 ? "morning" : new Date().getHours() < 18 ? "afternoon" : "evening") + "! It's " + Mind.clock(new Date(), { cfg: { clock24: Config.clock24 } }) + ".") }
    property int rung: 0
    Timer { id: loop; interval: 2300; repeat: true; onTriggered: { if (!w.ringing || ++w.rung > (w.ringing.kind === "timer" ? 25 : 130)) { w.quiet(); w.hide(); return } Sys.sound("alarm") } }
    function quiet() { ringing = null; loop.stop(); mood = "idle"; if (waiting) attend() }
    Component.onCompleted: { try { items = JSON.parse(Sys.read(home + "/nesu.json") || "[]") } catch (e) { items = [] } const old = items.filter(i => i.kind === "reminder"); if (old.length) { for (const i of old) shell.agenda.remind(i.text, i.at, i.rep); items = items.filter(i => i.kind !== "reminder"); Sys.write(home + "/nesu.json", JSON.stringify(items)) } Sys.run(["mkdir", "-p", home], () => w.older()); Sys.run(["sh", "-c", "timedatectl show -p Timezone --value 2>/dev/null || cat /etc/timezone"], (c, o) => zone = o.trim()); settle.start() }
    Timer { id: settle; interval: 6000; onTriggered: { w.check(); w.attend(); if (!Config.nesuMet && Config.welcomeDone && Config.nesu !== false && !Sys.live) { Config.set("nesuMet", true); w.meet = Notifs.Notify("Nesu", 0, "nexos-nesu", "Meet Nesu", "Your new assistant can open apps, change settings, set timers and more. Click its icon at the top, or press Super N.", ["default", "Open", "hi", "Say hi"], {}, 14000) } } }
    property int meet: -1
    Connections { target: Notifs; function onChosen(id, key) { if (id === w.meet) w.show("type") } } // not while everything is still starting

    // ---------------------------------------------------------------- the panel
    readonly property var sayings: ({ "In 10 minutes": 1 })
    function chip(c) { if (ringing) { if (c === "Snooze") act({ a: "snooze" }); else quiet(); hide(); return } if (c === "OK" || c === "Stop here" && !ask) { hide(); return } const s = c.match(/^Search the web for (.+)$/); if (s) { act({ a: "search", v: s[1] }); hide(); return } if (voice.running) voice.send("hush"); talk(c, aloud) }
    Glass {
        id: box; width: 400; x: w.width - width - 10; y: 8; color: Theme.solid ? Theme.glass : Theme.dark ? "#D11E212A" : "#D6F6F8FC"; radius: 24; height: Math.min(w.height - 20, body.height + 30); clip: false
        transformOrigin: Item.TopRight; scale: .55 + .45 * w.on; opacity: Math.min(1, w.on * 1.4)
        onHeightChanged: w.region()
        Behavior on height { NumberAnimation { duration: Theme.t(200); easing.type: Easing.OutCubic } }
        HoverHandler { id: hh; onHoveredChanged: if (!hovered && bye.running) bye.restart() }
        MouseArea { anchors.fill: parent }
        Column {
            id: body; x: 18; y: 16; width: parent.width - 36; spacing: 13
            Item { width: parent.width; height: Math.max(58, top.height)
                Orb { id: orb; s: 58; mood: w.ringing ? "speaking" : w.mood; level: w.level; moving: w.visible && (w.mood !== "idle" || !!w.ringing || lively.running)
                    Timer { id: lively; interval: 5000 } Connections { target: w; function onMoodChanged() { if (w.mood === "idle") lively.restart() } function onOpenChanged() { if (w.open) lively.restart() } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (w.ringing) w.chip("Stop"); else if (w.mood === "listening" || w.mood === "speaking") { voice.send(w.mood === "speaking" ? "hush" : "stop"); w.mood = "idle" } else if (voice.installed) w.listen(); else w.chip("Get my voice") } } }
                Column { id: top; x: 72; width: parent.width - x - 18; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                    Txt { width: parent.width; visible: text !== ""; text: w.you || (w.mood === "listening" ? (voice.ready ? "Listening…" : "Getting ready…") : ""); color: Theme.sub; font.pixelSize: 13; wrapMode: Text.WordWrap; maximumLineCount: 3 }
                    Txt { width: parent.width; visible: !(w.mood === "listening") && w.mood !== "thinking"; text: w.say; font.pixelSize: w.say.length > 130 ? 14 : 16; font.weight: Font.Medium; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.12 } }
                Sym { anchors.right: parent.right; anchors.rightMargin: -4; y: -2; name: "close"; s: 13; color: Theme.sub; MouseArea { anchors.fill: parent; anchors.margins: -9; onClicked: w.hide() } } }
            Loader { width: parent.width; visible: !!w.card && w.mood !== "listening"; active: visible; height: item ? item.implicitHeight : 0
                sourceComponent: !w.card ? null : ({ help: cHelp, person: cPerson, text: cText, items: cItems, big: cBig, quote: cQuote, steps: cSteps, weather: cSky, app: cApp, article: cArticle, list: cList })[w.card.t] || null }
            Txt { visible: !!w.foot && w.mood !== "listening"; width: parent.width; text: w.foot; color: Theme.sub; font.pixelSize: 11; wrapMode: Text.WordWrap }
            Flow { visible: w.chips.length > 0 && w.mood !== "thinking" && !(w.mood === "listening" && !w.ask); width: parent.width; spacing: 7
                Repeater { model: w.chips
                    Rectangle { id: ch; required property string modelData; required property int index; readonly property bool hot: index === 0 && (!!w.ringing || (!!w.ask && (w.ask.k === "yes" || w.ask.k === "send")))
                        height: 30; radius: 15; width: Math.min(ct.implicitWidth + 26, 360); color: hot ? (cm.pressed ? Qt.darker(Theme.accent, 1.15) : Theme.accent) : cm.pressed ? Theme.press : cm.containsMouse ? Qt.darker(Theme.tile, 1.06) : Theme.tile; border.width: hot ? 0 : 1; border.color: Theme.line
                        Txt { id: ct; anchors.centerIn: parent; width: Math.min(implicitWidth, 336); text: ch.modelData; font.weight: Font.Medium; color: ch.hot ? "#FFFFFF" : Theme.text }
                        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: w.chip(ch.modelData) } } } }
            Item { width: parent.width; height: 38; visible: !w.ringing
                Rectangle { anchors.fill: parent; radius: 19; color: Theme.dark ? "#33000000" : "#B3FFFFFF"; border.width: 1; border.color: q.activeFocus ? Theme.a(Theme.accent, .6) : Theme.line }
                TextField { id: q; x: 14; width: parent.width - 54; height: 38; font.family: Theme.font; font.pixelSize: 14; color: Theme.text; placeholderText: w.ask ? "Type your answer" : "Ask me anything"; placeholderTextColor: Theme.sub; selectionColor: Theme.accent; background: null; topPadding: Math.max(0, contentHeight - Math.ceil(font.pixelSize * 1.22)) - 24; bottomPadding: -24; verticalAlignment: TextInput.AlignVCenter; leftPadding: 2
                    onAccepted: if (text.trim()) { if (voice.running) voice.send("hush"); w.typing = true; w.talk(text, false) }
                    onTextEdited: { bye.stop(); if (w.mood === "listening") { voice.send("stop"); w.mood = "idle" } }
                    Keys.onEscapePressed: w.hide()
                    MouseArea { anchors.fill: parent; visible: !w.typing; onPressed: { if (w.mood === "listening") { voice.send("stop"); w.mood = "idle" } bye.stop(); w.held = false; w.typing = true; q.forceActiveFocus() } } }
                Rectangle { anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; width: 30; height: 30; radius: 15; readonly property bool send: q.text.trim() !== ""; readonly property bool live: w.mood === "listening"; color: send || live ? Theme.accent : mm.containsMouse ? Theme.hover : "transparent"
                    Sym { anchors.centerIn: parent; name: parent.send ? "send" : "mic"; s: 16; color: parent.send || parent.live ? "#FFFFFF" : Theme.sub }
                    MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (parent.send) q.accepted(); else if (w.mood === "listening") { voice.send("stop"); w.mood = "idle" } else if (voice.installed) w.listen(); else w.chip("Get my voice") } } } }
        } }

    // ---------------------------------------------------------------- cards
    component Tile: Rectangle { width: parent ? parent.width : 0; radius: 14; color: Theme.tile; border.width: 1; border.color: Theme.line }
    
    Component { id: cHelp; Tile { implicitHeight: hc.height + 12
        Column { id: hc; x: 6; y: 6; width: parent.width - 12
            Repeater { model: w.card.rows || []; Rectangle { id: hr; required property var modelData; width: hc.width; height: 40; radius: 9; color: hm.containsMouse ? Theme.hover : "transparent"; Column { x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; Txt { width: parent.width; text: "“" + hr.modelData[1] + "”"; font.weight: Font.Medium } Txt { text: hr.modelData[0]; color: Theme.sub; font.pixelSize: 11 } } MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: w.chip(hr.modelData[1]) } } } } } }
    Component { id: cPerson; Tile { implicitHeight: 62; Face { x: 12; y: 11; who: w.card.sub || !/\d{3}/.test(w.card.name) ? w.card.name : "" } Column { x: 64; width: parent.width - 76; anchors.verticalCenter: parent.verticalCenter; spacing: 1; Txt { width: parent.width; text: w.card.name; font.pixelSize: 15; font.weight: Font.DemiBold } Txt { visible: !!w.card.sub; text: w.card.sub || ""; color: Theme.sub; font.pixelSize: 12 } } } }
    Component { id: cText; Tile { implicitHeight: tt.height + 76; Face { x: 12; y: 10; s: 32; who: w.card.name } Txt { x: 54; y: 10; height: 32; width: parent.width - 66; text: "To " + w.card.name; font.weight: Font.DemiBold }
        Rectangle { x: parent.width - width - 12; y: 50; width: Math.min(tt.implicitWidth + 24, parent.width - 50); height: tt.height + 14; radius: 15; color: Theme.accent; Txt { id: tt; x: 12; y: 7; width: Math.min(implicitWidth, 294); text: w.card.body; color: "#FFFFFF"; font.pixelSize: 14; wrapMode: Text.WordWrap; elide: Text.ElideNone } } } }
    Component { id: cItems; Tile { implicitHeight: ic.height + 8; visible: w.everything.length > 0
        Column { id: ic; x: 4; y: 4; width: parent.width - 8
            Repeater { model: w.everything.slice(0, 5); Item { id: ir; required property var modelData; width: ic.width; height: 46
                property int rest: 0; Timer { interval: 250; repeat: true; triggeredOnStart: true; running: ir.modelData.kind === "timer" && w.visible; onTriggered: ir.rest = Math.max(0, Math.ceil((ir.modelData.at - Date.now()) / 1000)) }
                Sym { x: 10; anchors.verticalCenter: parent.verticalCenter; s: 20; name: ({ timer: "timer", alarm: "alarm", reminder: "bell" })[ir.modelData.kind] || "clock"; color: Theme.accent }
                Column { x: 42; width: parent.width - 80; anchors.verticalCenter: parent.verticalCenter
                    Txt { width: parent.width; font.weight: Font.DemiBold; font.pixelSize: 14; text: ir.modelData.kind === "timer" ? (ir.rest >= 3600 ? Math.floor(ir.rest / 3600) + ":" + ("0" + Math.floor(ir.rest % 3600 / 60)).slice(-2) : Math.floor(ir.rest / 60)) + ":" + ("0" + ir.rest % 60).slice(-2) : Mind.clock(new Date(ir.modelData.at), { cfg: { clock24: Config.clock24 } }) }
                    Txt { width: parent.width; color: Theme.sub; font.pixelSize: 12; text: [ir.modelData.text, ir.modelData.rep ? Mind.repName(ir.modelData.rep) : ir.modelData.kind === "timer" ? (ir.modelData.text ? "" : "Timer") : Mind.dayName(new Date(ir.modelData.at), new Date())].filter(x => x).join(" · ") } }
                Sym { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: "close"; s: 12; color: Theme.sub; MouseArea { anchors.fill: parent; anchors.margins: -9; onClicked: w.lose(ir.modelData.id) } } } } } } }
    Component { id: cBig; Tile { implicitHeight: 66; Txt { anchors.centerIn: parent; width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; text: w.card.text; font.pixelSize: 30; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14; font.weight: Font.DemiBold } MouseArea { anchors.fill: parent; visible: !!w.card.copy; onClicked: { Sys.copy(w.card.copy); w.foot = "Copied" } } } }
    Component { id: cQuote; Tile { implicitHeight: qt.height + 24; Txt { id: qt; x: 14; y: 12; width: parent.width - 28; text: w.card.text; font.pixelSize: 14; wrapMode: Text.WordWrap; elide: Text.ElideNone } } }
    Component { id: cSteps; Item { implicitHeight: 6; Row { spacing: 6; Repeater { model: w.card.n; Rectangle { required property int index; width: (364 - (w.card.n - 1) * 6) / w.card.n; height: 5; radius: 2.5; color: index <= w.card.i ? Theme.accent : Theme.press } } } } }
    Component { id: cSky; Tile { implicitHeight: 142
        Txt { x: 16; y: 10; text: w.card.place; font.weight: Font.DemiBold } Txt { x: 16; y: 28; text: w.card.now.replace(/[FC]$/, ""); font.pixelSize: 32; font.weight: Font.Light } Sym { x: parent.width - 52; y: 12; name: w.card.icon; s: 34; color: Theme.accent } Txt { x: parent.width - 176; y: 48; width: 160; horizontalAlignment: Text.AlignRight; text: w.card.sky; color: Theme.sub; font.pixelSize: 12 }
        Row { x: 8; y: 74; Repeater { model: w.card.rows; Column { required property var modelData; width: (364 - 16) / 5; spacing: 3; Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.day; color: Theme.sub; font.pixelSize: 11 } Sym { anchors.horizontalCenter: parent.horizontalCenter; name: modelData.icon; s: 18 } Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.hi + "° " + modelData.lo + "°"; font.pixelSize: 11; font.weight: Font.Medium } } } } } }
    Component { id: cApp; Tile { implicitHeight: 68; Image { x: 12; y: 12; width: 44; height: 44; source: w.card.img; sourceSize: Qt.size(88, 88); asynchronous: true; mipmap: true } Column { x: 68; width: parent.width - 80; anchors.verticalCenter: parent.verticalCenter; spacing: 1; Txt { width: parent.width; text: w.card.name; font.pixelSize: 15; font.weight: Font.DemiBold } Txt { width: parent.width; text: w.card.sub; color: Theme.sub; font.pixelSize: 12 } } } }
    Component { id: cArticle; Tile { implicitHeight: 62; Image { id: ai; visible: status === Image.Ready; x: 8; y: 8; width: 46; height: 46; fillMode: Image.PreserveAspectCrop; source: w.card.img; asynchronous: true } Column { x: ai.visible ? 66 : 16; width: parent.width - x - 40; anchors.verticalCenter: parent.verticalCenter; Txt { width: parent.width; text: w.card.name; font.weight: Font.DemiBold } Txt { text: "Read more on Wikipedia"; color: Theme.sub; font.pixelSize: 12 } } Sym { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; name: "chevron-right"; s: 14; color: Theme.sub } MouseArea { anchors.fill: parent; onClicked: { Sys.spawn(["xdg-open", w.card.url]); w.hide() } } } }
    Component { id: cList; Tile { implicitHeight: lc.height + 20; Column { id: lc; x: 14; y: 10; width: parent.width - 28; spacing: 5; Repeater { model: w.card.rows.slice(0, 10); Row { required property string modelData; spacing: 9; Rectangle { width: 6; height: 6; radius: 3; color: Theme.accent; y: 7 } Txt { width: lc.width - 15; text: modelData; wrapMode: Text.WordWrap; maximumLineCount: 2 } } } } } }
}
