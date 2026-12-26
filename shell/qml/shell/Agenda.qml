import QtQuick
import "../common"
import "../common/cal.js" as Cal
// Keeps an eye on the calendar and the reminders: tells you when something is due, and answers Nesu's questions about them.
QtObject {
    id: g
    required property var shell
    readonly property string dir: Sys.home + "/.local/share/nexos/"
    property Keep cal: Keep { path: g.dir + "calendar.json"; base: Cal.EMPTY(); onValueChanged: g.gather() }
    property Keep rem: Keep { path: g.dir + "reminders.json"; base: Cal.LISTS(); onValueChanged: g.plan() }
    property var all: []                    // every event that's switched on
    property var tint: ({})
    function gather() {
        const o = {}, t = {}; for (const c of cal.value.cals) { o[c.id] = c; t[c.id] = c.color } tint = t; let l = cal.value.events.filter(e => (o[e.cal] || { on: true }).on); if (o.us && o.us.on) l = l.concat(Cal.HOLIDAYS)
        for (const c of cal.value.cals) if (c.url && c.on) try { l = l.concat(JSON.parse(Sys.read(dir + "calendars/" + c.id + ".json") || "[]")) } catch (e) {} all = l }
    function between(a, b) { return Cal.expand(all, a, b) }
    function days(first, n) { const o = {}; for (const x of Cal.expand(all, first, Cal.plus(first, n))) { const k = Cal.key(new Date(Math.max(x.s, +first))); const c = tint[x.ev.cal] || "#2F7DF6"; if (!o[k]) o[k] = []; if (o[k].length < 3 && o[k].indexOf(c) < 0) o[k].push(c) } return o }
    // For Nesu: the next five weeks, and the reminders in the form it keeps its own things in
    readonly property var soon: { Sys.now.getDate(); const n = new Date(); return Cal.expand(all, Cal.start(n), Cal.plus(n, 40)).slice(0, 200).map(o => ({ id: o.ev.fixed ? "" : o.ev.id, h: o.ev.cal === "us", t: o.ev.title, s: o.s, e: o.e, all: o.all, p: o.ev.place || "", rep: !!o.ev.rep })) }
    readonly property var pending: rem.value.items.filter(i => i.at && !i.done).map(i => { const r = Cal.repOf(i.rep); return { id: "r:" + i.id, kind: "reminder", at: i.at, len: 0, rep: r && r.f === "d" && r.n === 1 ? [0, 1, 2, 3, 4, 5, 6] : r && r.f === "w" && r.n === 1 && r.days ? r.days : null, text: i.text } })
    function addEvent(e) { const v = cal.value, c = v.cals.find(x => !x.url && x.id !== "us"); cal.put({ cals: v.cals, events: v.events.concat([Object.assign({ id: Cal.uid(), cal: c ? c.id : "home", alert: e.all ? null : 15 }, e)]) }) }
    function dropEvent(id) { const v = cal.value; cal.put({ cals: v.cals, events: v.events.filter(x => x.id !== id) }) }
    function remind(text, at, rep, list) { const v = rem.value; rem.put({ lists: v.lists, items: v.items.concat([{ id: Cal.uid(), list: list || (v.lists[0] || { id: "todo" }).id, text: text, at: at || 0, rep: rep && rep.length ? { f: "w", n: 1, days: rep } : null, done: 0 }]) }) }
    function dropReminder(id) { const v = rem.value; rem.put({ lists: v.lists, items: v.items.filter(x => x.id !== id) }) }
    function finish(id) { const v = rem.value; rem.put({ lists: v.lists, items: v.items.map(x => x.id === id ? Object.assign({}, x, { done: Date.now() }) : x) }) }
    // The shopping list is a list of reminders without a time
    function shop() { const v = rem.value; return v.items.filter(i => i.list === "shop" && !i.done).map(i => i.text) }
    function shopSet(l) { const v = rem.value, old = v.items.filter(i => i.list === "shop" && !i.done), keep = old.filter(i => l.indexOf(i.text) >= 0), fresh = l.filter(t => !old.some(i => i.text === t)).map(t => ({ id: Cal.uid(), list: "shop", text: t, at: 0, rep: null, done: 0 })), ls = v.lists.some(x => x.id === "shop") ? v.lists : v.lists.concat([{ id: "shop", name: "Shopping", color: "#12A98A" }])
        rem.put({ lists: ls, items: v.items.filter(i => i.list !== "shop" || i.done).concat(keep, fresh) }) }
    // ---- what's due
    property double seen: 0
    property var notes: ({})                // notification id -> what it's about
    function check() {
        const now = Date.now(); if (!seen) seen = Math.max(now - 43200000, Number(Sys.read(dir + "agenda") || now)); const from = Math.min(seen, now); if (now - from < 1) return; seen = now; Sys.write(dir + "agenda", String(now))
        for (const o of Cal.expand(all.filter(e => e.alert !== null && e.alert !== undefined), new Date(from - 864e5), new Date(now + 9 * 864e5))) { const t = o.s - o.ev.alert * 60000; if (t > from && t <= now && o.e > now) tellEvent(o, now) }
        const due = rem.value.items.filter(i => i.at && !i.done && i.at > from && i.at <= now); if (!due.length) return
        const lone = due.length === 1 && Config.nesu !== false && !shell.nesu.locked && !shell.nesu.ringing && now - due[0].at < 600000; for (const i of due) tellReminder(i, now - i.at > 600000, lone)
        rem.put({ lists: rem.value.lists, items: rem.value.items.map(i => i.rep && due.some(d => d.id === i.id) ? Object.assign({}, i, { at: Cal.next(i.at, i.rep, now) || i.at }) : i) }) }
    function tellEvent(o, now) { const m = Math.round((o.s - now) / 60000), d = new Date(o.s), when = o.all ? (Cal.between(new Date(now), d) === 0 ? "Today" : Cal.between(new Date(now), d) === 1 ? "Tomorrow" : Sys.fmt(d, "dddd")) : m <= 0 ? "Now" : m < 60 ? "In " + m + (m === 1 ? " minute" : " minutes") : Sys.fmt(d, (m > 1000 ? "dddd, " : "") + (Config.clock24 ? "HH:mm" : "h:mm AP"))
        const n = Object.assign({}, notes); n[Notifs.Notify("Calendar", 0, "nexos-calendar", o.ev.title, when + (o.ev.place ? " · " + o.ev.place : ""), ["default", "Open"], { "desktop-entry": "nexos-calendar" }, 20000)] = { day: Cal.key(d) }; notes = n; if (Config.uiSounds !== false) Sys.sound("text"); shell.saver(false) }
    function tellReminder(i, late, lone) { const n = Object.assign({}, notes); shell.hush = lone; const id = Notifs.Notify("Reminders", 0, "nexos-reminders", late ? "You missed a reminder" : "Reminder", i.text, ["default", "Open", "done", "Done", "later", "In 10 minutes"], { "desktop-entry": "nexos-reminders" }, 20000); shell.hush = false; n[id] = { rem: i.id, text: i.text, rep: !!i.rep }; notes = n; if (lone) shell.nesu.remind(i, late); else if (Config.uiSounds !== false) Sys.sound("text"); shell.saver(false) }
    property Connections c1: Connections { target: Notifs; function onChosen(id, key) { const n = g.notes[id]; if (!n) return; if (n.app) Sys.spawn(["nexos", n.app]); else if (n.day) Sys.spawn(["nexos", "calendar", "day:" + n.day]); else if (key === "done") { if (!n.rep) g.finish(n.rem) } else if (key === "later") g.remind(n.text, Date.now() + 600000, null); else Sys.spawn(["nexos", "reminders"]) } }
    property Connections c2: Connections { target: Sys; function onTick() { g.check(); if (++g.min % 60 === 7) g.fetch(); if (g.min % 10 === 5) g.backup() } }
    function plan() { const now = Date.now(); let n = 36e5; for (const i of rem.value.items) if (i.at && !i.done && i.at > now) n = Math.min(n, i.at - now); due.interval = n + 40; due.restart() }
    property Timer due: Timer { onTriggered: { g.check(); g.plan() } }
    property int min: 0
    property Timer first: Timer { interval: 8000; running: true; onTriggered: { g.check(); g.plan(); g.fetch() } }
    // Backups: the script decides whether it's time. A reminder once a day when the last one is long ago.
    property double told: 0
    function backup() { if (!Sys.exists(Sys.home + "/.config/nexos/backup.json")) return; Sys.run(["nexos-backup", "auto"], () => { let c = {}; try { c = JSON.parse(Sys.read(Sys.home + "/.config/nexos/backup.json")) } catch (e) {} const now = Date.now(), old = now / 1000 - (c.last || 0); if (!c.repo || !c.last || old < 10 * 86400 || now - told < 86400000) return; told = now
        const n = Object.assign({}, notes); n[Notifs.Notify("Backups", 0, "nexos-backup", "Time for a backup", "The last one was " + Math.floor(old / 86400) + " days ago. Plug in “" + c.name + "” and it happens by itself.", ["default", "Open"], { "desktop-entry": "nexos-backup" }, 12000)] = { app: "backup" }; notes = n }) }
    // Calendars on the internet, once an hour
    function fetch() { for (const c of cal.value.cals) if (c.url) get(c) }
    function get(c) { const x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState !== 4 || x.status !== 200 || x.responseText.indexOf("BEGIN:VCALENDAR") < 0) return; const f = dir + "calendars/" + c.id + ".json", t = JSON.stringify(Cal.parse(x.responseText, Sys.zoned).events.map(e => Object.assign(e, { cal: c.id, fixed: true }))); if (t !== Sys.read(f)) { Sys.write(f, t); gather() } }; x.open("GET", c.url); x.timeout = 20000; x.send() }
}
