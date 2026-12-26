.pragma library
// Dates, repeats and calendar files. Used by Calendar, Reminders, the clock panel and Nesu. Nothing here touches the computer.
// An event: { id, title, s, e (ms) or all: true with day "2026-12-24" and len (days), rep, ex: [days left out], alert (minutes before), cal, place, note }
// A repeat: { f: "d" | "w" | "m" | "y", n: every how many, days: [0..6] for weeks, nth: { n, d } for "the 2nd Tuesday", until (ms), count }
const p2 = n => ("0" + n).slice(-2)
const key = d => d.getFullYear() + "-" + p2(d.getMonth() + 1) + "-" + p2(d.getDate())
const day = k => { const p = String(k).split("-"); return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2])) }
const start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate())
const plus = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n, d.getHours(), d.getMinutes(), d.getSeconds())
const between = (a, b) => Math.round((start(b) - start(a)) / 864e5)
function repOf(r) { return !r ? null : Array.isArray(r) ? (r.length ? { f: "w", n: 1, days: r } : null) : r } // Nesu keeps plain lists of weekdays
function nth(y, m, n, d) { // the n-th weekday d of a month, -1 is the last one
    if (n < 0) { const l = new Date(y, m + 1, 0); return new Date(y, m, l.getDate() - (l.getDay() - d + 7) % 7 + (n + 1) * 7) }
    const f = new Date(y, m, 1); return new Date(y, m, 1 + (d - f.getDay() + 7) % 7 + (n - 1) * 7) }
// Calls f(date) for every time something repeats, from its first time on, until f returns false
function walk(first, rep, from, f) {
    const h = first.getHours(), mi = first.getMinutes(), se = first.getSeconds(), n = Math.max(1, rep.n || 1), at = d => new Date(d.getFullYear(), d.getMonth(), d.getDate(), h, mi, se)
    let left = rep.count || Infinity, guard = 0
    const hit = d => { if (d < first) return true; if (rep.until && d.getTime() > rep.until) return false; if (left-- <= 0) return false; return f(d) !== false }
    const skip = rep.count ? 0 : Math.max(0, between(first, from) - 1)   // long-running repeats don't have to be walked from the beginning
    if (rep.f === "d") { for (let k = Math.floor(skip / n) * n; guard++ < 4000; k += n) if (!hit(plus(first, k))) return }
    else if (rep.f === "w") {
        const ds = (rep.days && rep.days.length ? rep.days.slice() : [first.getDay()]).sort(), w0 = plus(start(first), -first.getDay())
        for (let k = Math.floor(skip / 7 / n) * n; guard++ < 1500; k += n) for (const d of ds) if (!hit(at(plus(w0, k * 7 + d)))) return
    } else if (rep.f === "m") {
        for (let k = rep.count ? 0 : Math.max(0, Math.floor(skip / 31 / n) * n); guard++ < 1500; k += n) {
            const y = first.getFullYear(), m = first.getMonth() + k
            if (rep.nth) { const d = nth(y, m, rep.nth.n, rep.nth.d); if (d.getMonth() === ((m % 12) + 12) % 12 && !hit(at(d))) return; continue }
            for (const dd of rep.dates && rep.dates.length ? rep.dates : [first.getDate()]) { const d = dd < 0 ? new Date(y, m + 1, dd + 1) : new Date(y, m, dd); if (d.getMonth() === ((m % 12) + 12) % 12 && !hit(at(d))) return } }
    } else if (rep.f === "y") for (let k = 0; guard++ < 400; k += n) { const d = rep.nth ? nth(first.getFullYear() + k, first.getMonth(), rep.nth.n, rep.nth.d) : new Date(first.getFullYear() + k, first.getMonth(), first.getDate()); if (d.getMonth() === first.getMonth() && !hit(at(d))) return }
}
// Everything that happens between two moments: [{ ev, s, e, all }] in order
function expand(events, from, to) {
    const out = [], a = +from, b = +to
    for (const ev of events) {
        const s0 = ev.all ? day(ev.day) : new Date(ev.s), len = Math.max(1, ev.len || 1), dur = ev.all ? 0 : Math.max(0, ev.e - ev.s)
        const put = s => { const e = ev.all ? plus(s, len) : new Date(+s + dur); if (+s < b && (+e > a || (+e === +s && +s >= a))) out.push({ ev: ev, s: +s, e: +e, all: ev.all === true }) }
        const r = repOf(ev.rep); if (!r) { put(s0); continue }
        const ex = ev.ex || [], early = new Date(a - (ev.all ? len * 864e5 : dur) - 864e5)
        walk(s0, r, early, d => { if (+d >= b) return false; if (ex.indexOf(key(d)) < 0) put(d) })
    }
    return out.sort((x, y) => (key(new Date(x.s)) === key(new Date(y.s)) ? (y.all ? 1 : 0) - (x.all ? 1 : 0) : 0) || x.s - y.s || x.e - y.e)
}
function next(at, rep, after) { // the next time of something that repeats
    let r = null; walk(new Date(at), repOf(rep), new Date(after), d => { if (+d > after) { r = +d; return false } }); return r }
const DN = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"], NTH = { 1: "first", 2: "second", 3: "third", 4: "fourth", 5: "fifth", "-1": "last" }
function repText(rep) {
    const r = repOf(rep); if (!r) return "Never"; const n = r.n || 1, d = r.days || []
    if (r.f === "w" && n === 1 && d.length === 7) return "Every day"; if (r.f === "w" && n === 1 && d.length === 5 && d.indexOf(0) < 0 && d.indexOf(6) < 0) return "Every weekday"; if (r.f === "w" && n === 1 && d.length === 2 && d.indexOf(0) >= 0 && d.indexOf(6) >= 0) return "Every weekend"
    const u = { d: "day", w: "week", m: "month", y: "year" }[r.f]; let t = n === 1 ? "Every " + u : n === 2 ? "Every other " + u : "Every " + n + " " + u + "s"
    if (r.f === "w" && d.length) t = n === 1 && d.length === 1 ? "Every " + DN[d[0]] : t + " on " + d.map(x => DN[x].slice(0, 3)).join(", "); if (r.nth) t += " on the " + (NTH[r.nth.n] || r.nth.n + "th") + " " + DN[r.nth.d]
    return t }
// ------------------------------------------------------------------ .ics files
function txt(s) { return s.replace(/\\n/gi, "\n").replace(/\\([,;\\])/g, "$1").trim() }
function when(v, tz, zoned) { // "20261224T150000Z" -> { ms } or { day }
    const m = v.match(/^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)?(Z)?)?/); if (!m) return null
    if (!m[4]) return { day: m[1] + "-" + m[2] + "-" + m[3] }; const n = m.slice(1, 7).map(x => Number(x || 0))
    return { ms: m[7] ? Date.UTC(n[0], n[1] - 1, n[2], n[3], n[4], n[5]) : tz && zoned ? zoned(n[0], n[1], n[2], n[3], n[4], tz) : +new Date(n[0], n[1] - 1, n[2], n[3], n[4], n[5]) } }
function long(v) { const m = v.match(/^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?/); return m ? (m[1] === "-" ? -1 : 1) * ((Number(m[2] || 0) * 7 + Number(m[3] || 0)) * 1440 + Number(m[4] || 0) * 60 + Number(m[5] || 0)) : 0 } // minutes
function rule(v, zoned) {
    const o = {}; for (const x of v.split(";")) { const p = x.split("="); o[p[0].toUpperCase()] = p[1] || "" }
    const f = ({ DAILY: "d", WEEKLY: "w", MONTHLY: "m", YEARLY: "y" })[o.FREQ]; if (!f) return null; const r = { f: f, n: Number(o.INTERVAL || 1) }, W = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
    if (o.COUNT) r.count = Number(o.COUNT); if (o.UNTIL) { const u = when(o.UNTIL, "", zoned); if (u) r.until = u.ms || +plus(day(u.day), 1) - 1 }
    if (o.BYDAY) { const l = o.BYDAY.split(",").map(x => x.match(/^([+-]?\d+)?([A-Z]{2})$/)).filter(x => x); if (f === "w" || (f === "d" && l.length)) { r.f = "w"; r.days = l.map(x => W.indexOf(x[2])) } else if (l.length) r.nth = { n: Number(l[0][1] || o.BYSETPOS || 1), d: W.indexOf(l[0][2]) } }
    if (o.BYMONTHDAY && f === "m") r.dates = o.BYMONTHDAY.split(",").map(Number)
    return r }
function parse(text, zoned) {
    const out = [], ov = [], lines = String(text).replace(/\r/g, "").replace(/\n[ \t]/g, "").split("\n"); let e = null, alarm = false, name = ""
    for (const l of lines) {
        const c = l.search(/[:](?=(?:[^"]*"[^"]*")*[^"]*$)/), i = c < 0 ? -1 : c; if (i < 0) continue; const head = l.slice(0, i).split(";"), k = head[0].toUpperCase(), v = l.slice(i + 1), tzp = head.find(x => /^TZID=/i.test(x)), tz = tzp ? tzp.slice(5).replace(/"/g, "") : ""
        if (k === "BEGIN" && v === "VEVENT") { e = { ex: [], alert: null }; continue } if (k === "X-WR-CALNAME") name = txt(v); if (!e) continue
        if (k === "BEGIN" && v === "VALARM") alarm = true; else if (k === "END" && v === "VALARM") alarm = false
        else if (alarm) { if (k === "TRIGGER" && /^[-+]?P/.test(v)) { const m = -long(v); if (m >= 0 && (e.alert === null || m < e.alert)) e.alert = m } }
        else if (k === "END" && v === "VEVENT") {
            if (e.from && !e.gone) { const a = e.from, b = e.to, ev = { id: e.uid || "i" + out.length, title: e.title || "Event", ex: e.ex, alert: e.alert }; if (e.place) ev.place = e.place; if (e.note) ev.note = e.note.slice(0, 2000); if (e.rep) ev.rep = e.rep
                if (a.day) { ev.all = true; ev.day = a.day; ev.len = b && b.day ? Math.max(1, between(day(a.day), day(b.day))) : e.dur ? Math.max(1, Math.round(e.dur / 1440)) : 1 } else { ev.s = a.ms; ev.e = b && b.ms ? b.ms : a.ms + (e.dur || 0) * 60000 }
                if (e.of) ov.push([ev.id, e.of.day || key(new Date(e.of.ms))]); if (e.of) ev.id += "/" + ov.length; out.push(ev) }
            else if (e.gone && e.of) ov.push([e.uid, e.of.day || key(new Date(e.of.ms))])
            e = null }
        else if (k === "SUMMARY") e.title = txt(v); else if (k === "LOCATION") e.place = txt(v); else if (k === "DESCRIPTION") e.note = txt(v.replace(/<br ?\/?>/gi, "\\n").replace(/<[^>]+>/g, "")); else if (k === "UID") e.uid = v
        else if (k === "DTSTART") e.from = when(v, tz, zoned); else if (k === "DTEND") e.to = when(v, tz, zoned); else if (k === "DURATION") e.dur = long(v); else if (k === "RRULE") e.rep = rule(v, zoned)
        else if (k === "EXDATE") for (const x of v.split(",")) { const w = when(x, tz, zoned); if (w) e.ex.push(w.day || key(new Date(w.ms))) }
        else if (k === "RECURRENCE-ID") e.of = when(v, tz, zoned); else if (k === "STATUS") e.gone = v === "CANCELLED" }
    for (const o of ov) for (const x of out) if (x.id === o[0] && x.rep) x.ex.push(o[1])
    return { name: name, events: out } }
function esc(s) { return String(s).replace(/\\/g, "\\\\").replace(/\n/g, "\\n").replace(/([,;])/g, "\\$1") }
function write(events) {
    const u = ms => new Date(ms).toISOString().replace(/[-:]|\.\d+/g, ""), D = k => k.replace(/-/g, ""), W = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"], l = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Nexos//Calendar//EN"]
    for (const e of events) { l.push("BEGIN:VEVENT", "UID:" + e.id + "@nexos", "DTSTAMP:" + u(Date.now()), "SUMMARY:" + esc(e.title)); if (e.all) l.push("DTSTART;VALUE=DATE:" + D(e.day), "DTEND;VALUE=DATE:" + D(key(plus(day(e.day), e.len || 1)))); else l.push("DTSTART:" + u(e.s), "DTEND:" + u(e.e))
        const r = repOf(e.rep); if (r) l.push("RRULE:FREQ=" + ({ d: "DAILY", w: "WEEKLY", m: "MONTHLY", y: "YEARLY" })[r.f] + (r.n > 1 ? ";INTERVAL=" + r.n : "") + (r.f === "w" && r.days ? ";BYDAY=" + r.days.map(d => W[d]).join(",") : "") + (r.nth ? ";BYDAY=" + r.nth.n + W[r.nth.d] : "") + (r.count ? ";COUNT=" + r.count : r.until ? ";UNTIL=" + u(r.until) : ""))
        for (const x of e.ex || []) l.push("EXDATE" + (e.all ? ";VALUE=DATE:" + D(x) : ":" + u(+day(x) + (e.s - +start(new Date(e.s)))))); if (e.place) l.push("LOCATION:" + esc(e.place)); if (e.note) l.push("DESCRIPTION:" + esc(e.note)); if (e.alert !== null && e.alert !== undefined) l.push("BEGIN:VALARM", "ACTION:DISPLAY", "TRIGGER:-PT" + e.alert + "M", "DESCRIPTION:" + esc(e.title), "END:VALARM"); l.push("END:VEVENT") }
    return l.concat(["END:VCALENDAR", ""]).join("\r\n") }
// ------------------------------------------------------------------ holidays in the United States
const H = (title, d, nthOf) => ({ id: "h:" + title, cal: "us", title: title, all: true, day: d, len: 1, rep: nthOf ? { f: "y", n: 1, nth: nthOf } : { f: "y", n: 1 }, fixed: true })
const HOLIDAYS = [H("New Year's Day", "2000-01-01"), H("Martin Luther King Jr. Day", "2000-01-17", { n: 3, d: 1 }), H("Valentine's Day", "2000-02-14"), H("Presidents' Day", "2000-02-21", { n: 3, d: 1 }), H("St. Patrick's Day", "2000-03-17"), H("Mother's Day", "2000-05-14", { n: 2, d: 0 }), H("Memorial Day", "2000-05-29", { n: -1, d: 1 }), H("Juneteenth", "2000-06-19"), H("Father's Day", "2000-06-18", { n: 3, d: 0 }), H("Independence Day", "2000-07-04"), H("Labor Day", "2000-09-04", { n: 1, d: 1 }), H("Columbus Day", "2000-10-09", { n: 2, d: 1 }), H("Halloween", "2000-10-31"), H("Veterans Day", "2000-11-11"), H("Thanksgiving", "2000-11-23", { n: 4, d: 4 }), H("Christmas Eve", "2000-12-24"), H("Christmas Day", "2000-12-25"), H("New Year's Eve", "2000-12-31")]
// What a new calendar looks like
const COLORS = ["#2F7DF6", "#12A98A", "#E44C8A", "#EF9A1D", "#7A5CF5", "#EB4D4B", "#22A565", "#0E8FB3"]
const EMPTY = () => ({ cals: [{ id: "home", name: "Home", color: "#2F7DF6", on: true }, { id: "work", name: "Work or school", color: "#7A5CF5", on: true }, { id: "us", name: "US holidays", color: "#12A98A", on: true }], events: [] })
const LISTS = () => ({ lists: [{ id: "todo", name: "To do", color: "#2F7DF6" }, { id: "shop", name: "Shopping", color: "#12A98A" }], items: [] })
const uid = () => Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36)
function span(o, h24, T) { // "3:00 – 4:30 PM"
    if (o.all) { const n = between(new Date(o.s), new Date(o.e)); return n > 1 ? n + " days" : "All day" }
    const f = (d, ap) => h24 ? p2(d.getHours()) + ":" + p2(d.getMinutes()) : ((d.getHours() + 11) % 12 + 1) + (d.getMinutes() ? ":" + p2(d.getMinutes()) : "") + (ap ? (d.getHours() < 12 ? " AM" : " PM") : ""), a = new Date(o.s), b = new Date(o.e)
    return o.s === o.e || T ? f(a, true) : f(a, (a.getHours() < 12) !== (b.getHours() < 12) || !(+start(a) === +start(b))) + " – " + f(b, true) }
