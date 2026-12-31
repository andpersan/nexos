.pragma library
// What Nesu understands. Everything here is plain text in, plain data out: think(text, state) returns
//   { say, show, do: [actions], ask, chips, card, again }
// and Nesu.qml carries the actions out. Nothing in this file touches the computer, so all of it can be tested on its own.

// ------------------------------------------------------------------ words and numbers
const ONES = { zero: 0, oh: 0, one: 1, two: 2, three: 3, four: 4, five: 5, six: 6, seven: 7, eight: 8, nine: 9 }
const TEENS = { ten: 10, eleven: 11, twelve: 12, thirteen: 13, fourteen: 14, fifteen: 15, sixteen: 16, seventeen: 17, eighteen: 18, nineteen: 19 }
const TENS = { twenty: 20, thirty: 30, forty: 40, fourty: 40, fifty: 50, sixty: 60, seventy: 70, eighty: 80, ninety: 90 }
function digits(list) { // number words to digits: "twenty five" 25, "six thirty" 6 30, "six hundred thirty" 630
    const out = []
    for (let i = 0; i < list.length;) {
        let v = null, j = i
        const small = () => { const w = list[j]; if (w in TENS) { j++; const o = list[j]; if (o in ONES && ONES[o] > 0) { j++; return TENS[w] + ONES[o] } return TENS[w] } if (w in TEENS) { j++; return TEENS[w] } if (w in ONES && w !== "oh") { j++; return ONES[w] } return null }
        const a = list[i], b = list[i + 1]
        if ((a === "a" || a === "an") && (b === "hundred" || b === "thousand" || b === "million")) { v = 1; j = i + 1 }
        else v = small()
        if (v === null && /^\d+$/.test(a) && /^(hundred|thousand|million)$/.test(b || "")) { v = Number(a); j = i + 1 }
        if (v === null) { out.push(a); i++; continue }
        let total = 0, more = true
        while (more) {
            more = false
            const w = list[j]
            if (w === "hundred" && v < 100) { j++; v *= 100; const k = j; if (list[j] === "and") j++; const s = small(); if (s === null) j = k; else v += s; more = true }
            else if (w === "thousand" || w === "million") { j++; total += v * (w === "thousand" ? 1000 : 1e6); const k = j; if (list[j] === "and") j++; const s = small(); if (s === null) { j = k; v = 0 } else v = s; more = true }
        }
        v += total
        if (list[j] === "point" && list[j + 1] in ONES) { let f = ""; j++; while (list[j] in ONES) f += ONES[list[j++]]; v = Number(v + "." + f) }
        out.push(String(v)); i = j
    }
    return out
}
// Tidy a sentence but keep its capitals: for messages, notes and searches
const POLITE = /^(?:(?:hey+ |hi |ok(?:ay)? |oh )?(?:nesu|nessu|nezu|nessie|nasu)\b[,.!?:]? *|(?:um+|uh+|er+|so|well|ok(?:ay)?|now|and|please|hey|yo)\b,? +(?=\S)|(?:can|could|would|will) (?:you|u|ya) (?:please )?|(?:would|do) you mind |i(?:'d| would) (?:like|love|want) (?:you )?to |i (?:want|need|wanna) (?:you )?to |i wanna |i need you to |go ahead and |let's |lets |help me (?:to )?(?!set|with|$)|just |quickly )/i
function clean(raw) {
    let s = String(raw || "").replace(/[\u2018\u2019`]/g, "'").replace(/[\u201c\u201d]/g, '"').replace(/\s+/g, " ").trim()
    for (let n = 0; n < 6; n++) { const k = s.replace(POLITE, ""); if (k === s || !k) break; s = k.trim() }
    return s.replace(/(?:,? (?:please|for me|thanks|thank you|now|right now|nesu))+[.!?]*$/i, m => (/nesu/i.test(m) && /\bhey$/i.test(s.slice(0, s.lastIndexOf(m)))) || (/for me/i.test(m) && s.split(" ").length < 4) ? m : "").replace(/[\s.!?,]+$/, "")
}
function norm(raw) {
    let s = clean(raw).toLowerCase().replace(/(\d),(\d{3})\b/g, "$1$2").replace(/\ba\.? ?m\.?(?=\s|$)/g, " am").replace(/\bp\.? ?m\.?(?=\s|$)/g, " pm").replace(/(\d)\s*(am|pm)\b/g, "$1 $2").replace(/[\u00d7]/g, " times ").replace(/[\u00f7]/g, " divided by ").replace(/per ?cent\b/g, " %").replace(/%/g, " %").replace(/\u00b0/g, " degrees")
    s = s.replace(/[?!,;"()]/g, " ").replace(/\.(?=\s|$)/g, " ").replace(/:(?!\d)/g, " ").replace(/([a-z])-([a-z])/g, "$1 $2").replace(/([a-z])[-](?=\d)/g, "$1 ").replace(/\bwi fi\b|\bwify\b|\bwhy fi\b|\bwife i\b|\bwi-fi\b/g, "wifi").replace(/\bblue tooth\b/g, "bluetooth").replace(/\bo'? ?clock\b/g, "oclock").replace(/\s+/g, " ").trim()
    if (!/\d/.test(s)) s = s.replace(/\b([a-z]*?)([a-z]{2,3})\2([a-z]*)\b/g, (m, a, b, c) => /^(?:mama|papa|dada|nana|haha|hahaha|bye ?bye|cancan|yoyo|coco|banana|mississippi|onion|murmur|remember|testing|singing|bringing|ringing)$/.test(m) ? m : a + b + c)
    let l = digits(s.split(" "))
    // "seven. I am" is how a tired microphone hears "seven AM"
    l = l.join(" ").replace(/(\d(?::\d\d)?) (?:i am|i'm|a em)\b/g, "$1 am").replace(/^((?:set |wake |sit ).*\d) a$/, "$1 am").replace(/(\d(?::\d\d)?) (?:p em|pee em)\b/g, "$1 pm").replace(/\ball right\b/g, "alright").replace(/\bwhat is\b|\bwhats\b/g, "what's").replace(/\bwho is\b/g, "who's").replace(/\bwhere is\b/g, "where's").replace(/\bhow is\b/g, "how's").replace(/\bturned\b/g, "turn").replace(/^installed /, "install ").replace(/^(?:the |but |one )?(?:time is it|what time it is|time it is)$/, "what time is it").replace(/^(?:one is|what are|what) (?=\d+ (?:times|plus|minus|divided))/, "what's ").replace(/(\d) (?:tes|tines|time|dimes|types) (?=\d)/, "$1 times ").replace(/\bbatteries left\b/, "battery is left").replace(/\bswitch (on|off)\b/g, "turn $1").replace(/\b(enable|activate)\b/g, "turn on").replace(/\b(disable|deactivate)\b/g, "turn off")
    return l.replace(/\s+/g, " ").trim()
}

// ------------------------------------------------------------------ how alike two words sound, 0..1
const KIN = ["aeiouy", "bpdtgk", "szj", "fvw", "mn", "lrw", "jg", "td", "bp", "gk", "sz", "iy"]
function sound(w) { return w.toLowerCase().replace(/[^a-z0-9]/g, "").replace(/ph/g, "f").replace(/ck/g, "k").replace(/c(?=[eiy])/g, "s").replace(/c(?!h)/g, "k").replace(/q/g, "k").replace(/x/g, "ks").replace(/^kn/, "n").replace(/^wr/, "r").replace(/gh/g, "").replace(/(.)\1/g, "$1") }
function cost(a, b) { if (a === b) return 0; for (const k of ["td", "bp", "gk", "sz", "fv", "mn", "iy", "jg"]) if (k.indexOf(a) >= 0 && k.indexOf(b) >= 0) return .3; for (const k of KIN) if (k.indexOf(a) >= 0 && k.indexOf(b) >= 0) return .5; return 1 }
function skip(c) { return "aeiouyh".indexOf(c) >= 0 ? .55 : 1 }
function alike(a, b) {
    a = sound(a); b = sound(b); if (!a || !b) return 0; if (a === b) return 1
    let p = [0]; for (let j = 1; j <= b.length; j++) p[j] = p[j - 1] + skip(b[j - 1])
    for (let i = 1; i <= a.length; i++) { const q = [p[0] + skip(a[i - 1])]; for (let j = 1; j <= b.length; j++) q[j] = Math.min(p[j - 1] + cost(a[i - 1], b[j - 1]), p[j] + skip(a[i - 1]), q[j - 1] + skip(b[j - 1])); p = q }
    return Math.max(0, 1 - p[b.length] / Math.max(a.length, b.length, 3))
}
// The closest of [ [names…], thing ]
function closest(q, list, min) {
    q = q.replace(/^(?:the|my|a|an) /, "").trim(); let best = null, top = 0
    for (const [names, thing] of list) for (const n of names) { const s = n.toLowerCase() === q ? 1.01 : alike(q, n); if (s > top) { top = s; best = thing } }
    return top >= (min || .72) ? { it: best, score: Math.min(1, top) } : null
}
const pick = l => l[Math.floor(Math.random() * l.length)]
const cap = s => s ? s[0].toUpperCase() + s.slice(1) : s
const title = s => s.split(" ").map(cap).join(" ")
const list = l => l.length < 2 ? l.join("") : l.slice(0, -1).join(", ") + " and " + l[l.length - 1]
const plural = (n, w) => n + " " + w + (n === 1 ? "" : "s")

// ------------------------------------------------------------------ dates and times
const DAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
const MONTHS = ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
const UNIT = { sec: 1, second: 1, seconds: 1, secs: 1, min: 60, minute: 60, minutes: 60, mins: 60, hour: 3600, hours: 3600, hr: 3600, hrs: 3600, day: 86400, days: 86400, week: 604800, weeks: 604800 }
// "1 hour and 20 minutes", "half an hour" -> seconds, and what is left of the sentence
function span(t) {
    let s = 0, rest = " " + t.replace(/\bfor (?:4|for) (?=min|sec|hour)/, "for 4 ").replace(/\ban? couple (?:of )?/g, "2 ").replace(/\ba few /g, "3 ") + " "
    rest = rest.replace(/ (?:an?|1) hour and an? half /, () => { s += 5400; return " " }).replace(/ (\d+(?:\.\d+)?) and an? half (hour|minute|day|week)s? /, (m, n, u) => { s += (Number(n) + .5) * UNIT[u]; return " " }).replace(/ (?:a )?half (?:an? )?hour /, () => { s += 1800; return " " }).replace(/ (?:a )?quarter (?:of )?(?:an? )?hour /, () => { s += 900; return " " })
    rest = rest.replace(/ (\d+(?:\.\d+)?|an?)[ -]?(seconds?|secs?|minutes?|mins?|hours?|hrs?|days?|weeks?)(?: and)?(?= )/g, (m, n, u) => { s += (/^an?$/.test(n) ? 1 : Number(n)) * UNIT[u]; return "" })
    return s ? { s: s, rest: rest.replace(/\s+/g, " ").trim() } : null
}
function clockIn(t) { // finds a time of day: { h, m, half: "am"/"pm"/"" , rest }
    let r = null; const p = " " + t + " "
    const cut = (re, f) => { if (r) return; const m = p.match(re); if (m) { const v = f(m); if (v) r = { h: v[0], m: v[1], half: v[2] || "", rest: p.replace(m[0], " ").replace(/\s+/g, " ").trim() } } }
    cut(/ (?:at |by |for )?noon /, () => [12, 0, "pm"]); cut(/ (?:at |by |for )?midnight /, () => [0, 0, "am"])
    cut(/ (?:at |by |for )?half past (\d+)(?: (am|pm))? /, m => [Number(m[1]), 30, m[2]]); cut(/ (?:at |by |for )?(?:a )?quarter past (\d+)(?: (am|pm))? /, m => [Number(m[1]), 15, m[2]]); cut(/ (?:at |by |for )?(?:a )?quarter (?:to|till) (\d+)(?: (am|pm))? /, m => [(Number(m[1]) + 11) % 12 || 12, 45, m[2]])
    cut(/ (?:at |by |for )?(\d+) (?:minutes )?past (\d+)(?: (am|pm))? /, m => [Number(m[2]), Number(m[1]), m[3]])
    cut(/ (?:at |by |for )?(\d{1,2}):(\d\d)(?: (am|pm))? /, m => [Number(m[1]), Number(m[2]), m[3]])
    cut(/ (?:at |by |for )?(\d{1,2}) (?:oh |0 ?)?(\d{1,2}) (am|pm) /, m => Number(m[2]) < 60 ? [Number(m[1]), Number(m[2]), m[3]] : null)
    cut(/ (?:at |by |for )?(\d{1,4}) (?:oclock )?(am|pm) /, m => hm(m[1], m[2]))
    cut(/ (?:at |by |for )?(\d{1,2}) oclock /, m => [Number(m[1]), 0])
    cut(/ (?:at|by|for) (\d{1,2}) (\d\d) (?!%|percent|minutes?|seconds?)/, m => Number(m[2]) < 60 ? [Number(m[1]), Number(m[2])] : null)
    cut(/ (?:at|by|for) (\d{1,4}) (?!minutes?|seconds?|hours?|days?|percent|%)/, m => { const v = hm(m[1], ""); return v })
    if (r && (r.h > 23 || r.m > 59)) return null
    if (r && /\b(?:in the |this )?(morning)\b/.test(r.rest)) { r.half = r.half || "am"; r.rest = r.rest.replace(/\b(?:in the |this )?morning\b/, "") } else if (r && /\b(?:in the |this |at )?(afternoon|evening|night|tonight)\b/.test(r.rest)) { r.half = r.half || "pm"; r.rest = r.rest.replace(/\b(?:in the |this |at )(?:afternoon|evening|night)\b/, "") }
    if (r) r.rest = r.rest.replace(/\s+/g, " ").trim()
    return r
}
function hm(d, half) { const n = Number(d); if (n > 99 && n < 2400 && n % 100 < 60) return [Math.floor(n / 100), n % 100, half]; return n < 24 ? [n, 0, half] : null }
function dayIn(t, now) { // { days, rest } from "tomorrow", "on friday"…
    let m
    if ((m = t.match(/\b(?:the )?day after tomorrow\b/))) return { days: 2, rest: t.replace(m[0], "") }
    if ((m = t.match(/\btomorrow\b/))) return { days: 1, rest: t.replace(m[0], "") }
    if ((m = t.match(/\b(?:today|tonight|this (?:morning|afternoon|evening))\b/))) return { days: 0, word: m[0], rest: t.replace(m[0], "") }
    if ((m = t.match(/\b(?:on |next |this )*(sunday|monday|tuesday|wednesday|thursday|friday|saturday)\b/))) { let d = (DAYS.indexOf(m[1]) - now.getDay() + 7) % 7; const same = d === 0 && !/\bnext\b/.test(m[0]); if (d === 0) d = 7; return { days: d, same: same, rest: t.replace(m[0], "") } }
    if ((m = t.match(new RegExp("\\b(?:on )?(" + MONTHS.join("|") + ") (?:the )?(\\d{1,2})(?:st|nd|rd|th)?\\b")))) { const d = new Date(now.getFullYear(), MONTHS.indexOf(m[1]), Number(m[2])); if (d < now) d.setFullYear(d.getFullYear() + 1); return { days: Math.round((d - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 864e5), rest: t.replace(m[0], "") } }
    return null
}
// A moment in the future from a sentence. kind "alarm" leans to mornings.
function moment(t, now, kind) {
    const sp = t.match(/\b(?:in|after) (.+)/) && span(t.replace(/^.*?\b(?:in|after) (?=(?:an?|\d|half|quarter)\b)/, "")) || (/\bfrom now\b/.test(t) && span(t))
    if (sp && /\b(?:in|after) (?:an?\b|\d|half|quarter)|from now/.test(t)) { const b = t.match(/^(.*?)\b(?:in|after) (?=(?:an?|\d|half|quarter)\b)/); return { at: new Date(now.getTime() + sp.s * 1000), rel: sp.s, rest: ((b ? b[1] : "") + " " + sp.rest.replace(/\bfrom now\b/, "")).replace(/\s+/g, " ").trim() } }
    let rep = null, u = t
    const e = u.match(/\b(?:every ?day|each day|daily|every (?:single )?(?:morning|night|evening)|(?:every|on) (?:week ?days?)|(?:every|on) weekends?|every (sunday|monday|tuesday|wednesday|thursday|friday|saturday))\b/)
    if (e) { rep = e[1] ? [DAYS.indexOf(e[1])] : /week ?day/.test(e[0]) ? [1, 2, 3, 4, 5] : /weekend/.test(e[0]) ? [0, 6] : [0, 1, 2, 3, 4, 5, 6]; u = u.replace(e[0], /morning/.test(e[0]) ? "in the morning" : /night|evening/.test(e[0]) ? "in the evening" : "") }
    const c = clockIn(u), d = dayIn(c ? c.rest : u, now)
    if (!c && !d) return null
    const at = new Date(now.getFullYear(), now.getMonth(), now.getDate() + (d ? d.days : 0))
    let rest = d ? d.rest : c.rest
    if (!c) { const w = d.word || ""; const h = /tonight|evening/.test(w + rest) ? 19 : /afternoon/.test(w + rest) ? 15 : 9; at.setHours(h, 0); if (at <= now) return null; return { at: at, vague: true, rep: rep, rest: rest } }
    let h = c.h; const late = d && /tonight|evening|afternoon/.test(d.word || "")
    if (c.half === "pm" && h < 12) h += 12; else if (c.half === "am" && h === 12) h = 0; else if (!c.half && late && h < 12) h += 12
    else if (!c.half && h > 0 && h < 13 && !(d && /morning/.test(d.word || ""))) {
        if (rep || (d && d.days > 0)) { if (kind !== "alarm" && h < 7) h += 12; else if (h === 12) h = 12 }
        else { const a = h % 12, n = now.getHours() + now.getMinutes() / 60, v = c.m / 60; h = a + v > n ? a : a + 12 + v > n ? a + 12 : a } // whichever comes first
    }
    at.setHours(h, c.m)
    if (d && d.same) { const k = new Date(at); k.setDate(k.getDate() - 7); if (k > now) return { at: k, rep: rep, rest: rest } }
    if (d && /today/.test(d.word || "") && at <= now) return { at: at, past: true, rest: rest }
    if (rep) { while (at <= now || rep.indexOf(at.getDay()) < 0) at.setDate(at.getDate() + 1) } else if (at <= now) at.setDate(at.getDate() + 1)
    return { at: at, rep: rep, rest: rest }
}
function clock(d, S) { const h = d.getHours(), m = ("0" + d.getMinutes()).slice(-2); return S && S.cfg && S.cfg.clock24 ? h + ":" + m : ((h + 11) % 12 + 1) + ":" + m + (h < 12 ? " AM" : " PM") }
function dayName(d, now) { const a = new Date(now.getFullYear(), now.getMonth(), now.getDate()), n = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - a) / 864e5); return n === 0 ? (d.getHours() >= 18 ? "tonight" : "today") : n === 1 ? "tomorrow" : n < 7 ? "on " + cap(DAYS[d.getDay()]) : "on " + cap(MONTHS[d.getMonth()]) + " " + d.getDate() }
function long(s) { s = Math.round(s); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), k = s % 60, r = []; if (h) r.push(plural(h, "hour")); if (m) r.push(plural(m, "minute")); if (k && !h) r.push(plural(k, "second")); return list(r) || "0 seconds" }
function atWhen(w, S) { const d = w.rep ? repName(w.rep) : dayName(w.at, S.now); return clock(w.at, S) + (/^to(?:day|night)$/.test(d) ? "" : " " + d) }
function repName(r) { return r.length === 7 ? "every day" : r.length === 5 ? "every weekday" : r.length === 2 ? "every weekend" : "every " + cap(DAYS[r[0]]) }

// ------------------------------------------------------------------ sums and units
function sum(expr) { // + - * / ^ ( ) with a tiny parser. null when it isn't a sum
    const k = expr.match(/\d+(?:\.\d+)?|\.\d+|[-+*\/^()]|√/g); if (!k || k.join("") !== expr.replace(/\s+/g, "")) return null
    let i = 0
    const atom = () => { const c = k[i++]; if (c === "(") { const v = add(); if (k[i++] !== ")") throw 0; return v } if (c === "-") return -pow(); if (c === "√") return Math.sqrt(pow()); if (c === undefined || !/[\d]/.test(c)) throw 0; return Number(c) }
    const pow = () => { const a = atom(); if (k[i] === "^") { i++; return Math.pow(a, pow()) } return a }
    const mul = () => { let a = pow(); while (k[i] === "*" || k[i] === "/") { const o = k[i++], b = pow(); a = o === "*" ? a * b : a / b } return a }
    const add = () => { let a = mul(); while (k[i] === "+" || k[i] === "-") { const o = k[i++], b = mul(); a = o === "+" ? a + b : a - b } return a }
    try { const v = add(); return i === k.length ? v : null } catch (e) { return null }
}
function round(v) { if (Math.abs(v) >= 1e15) return v.toExponential(3); const a = Math.abs(v), p = a >= 1000 ? 2 : a >= 1 ? 4 : 6; return String(Math.round(v * Math.pow(10, p)) / Math.pow(10, p)).replace(/^(-?\d+)/, m => m.replace(/\B(?=(\d{3})+(?!\d))/g, ",")) }
const UNITS = [ // [kind, factor to the base, names…]
    ["l", .001, "millimeters", "mm"], ["l", .01, "centimeters", "cm"], ["l", 1, "meters", "metres"], ["l", 1000, "kilometers", "kilometres", "km"], ["l", .0254, "inches", "inch"], ["l", .3048, "feet", "foot", "ft"], ["l", .9144, "yards"], ["l", 1609.344, "miles", "mi"],
    ["w", .001, "milligrams", "mg"], ["w", 1, "grams", "g"], ["w", 1000, "kilograms", "kilos", "kg"], ["w", 28.349523, "ounces", "oz"], ["w", 453.59237, "pounds", "lbs", "lb"], ["w", 907184.74, "tons"], ["w", 6350.29318, "stones"],
    ["v", 1, "milliliters", "millilitres", "ml"], ["v", 1000, "liters", "litres"], ["v", 4.92892, "teaspoons"], ["v", 14.78677, "tablespoons"], ["v", 29.57353, "fluid ounces"], ["v", 236.58824, "cups"], ["v", 473.17647, "pints"], ["v", 946.35295, "quarts"], ["v", 3785.41178, "gallons"],
    ["t", 1, "seconds"], ["t", 60, "minutes"], ["t", 3600, "hours"], ["t", 86400, "days"], ["t", 604800, "weeks"], ["t", 2629800, "months"], ["t", 31557600, "years"],
    ["b", 1, "bytes"], ["b", 1e3, "kilobytes", "kb"], ["b", 1e6, "megabytes", "mb"], ["b", 1e9, "gigabytes", "gb"], ["b", 1e12, "terabytes", "tb"], ["s", 1, "miles per hour", "mph"], ["s", .621371, "kilometers per hour", "kph"]]
function unit(w) { w = w.trim().replace(/^(?:a|an|the|one) /, ""); for (const u of UNITS) for (let i = 2; i < u.length; i++) if (w === u[i] || w + "s" === u[i] || w === u[i].replace(/s\b/, "") || w + "es" === u[i]) return u; return null }
function temperature(w) { return /^(?:degrees? )?(?:f|fahrenheit)$/.test(w) ? "F" : /^(?:degrees? )?(?:c|celsius|centigrade)$/.test(w) ? "C" : "" }
function convert(t) {
    let n, a, b, m
    if ((m = t.match(/^(?:what's |convert |how much is |how many is |change )?(-?\d+(?:\.\d+)?|an?) (.+?) (?:in|to|into|as) (.+)$/))) { n = /^an?$/.test(m[1]) ? 1 : Number(m[1]); a = m[2]; b = m[3] }
    else if ((m = t.match(/^how many (.+?) (?:are |is )?(?:there )?(?:in|are in|is in|make|per) (-?\d+(?:\.\d+)?|an?|1|the) (.+)$/))) { n = /^(?:an?|the)$/.test(m[2]) ? 1 : Number(m[2]); a = m[3]; b = m[1] }
    else return null
    const ta = temperature(a), tb = temperature(b); if (ta && tb) return ta === tb ? null : round(n) + "°" + ta + " is " + round(Math.round((ta === "F" ? (n - 32) / 1.8 : n * 1.8 + 32) * 10) / 10) + "°" + tb + "."
    const x = unit(a), y = unit(b); if (!x || !y || x[0] !== y[0]) return null
    const v = n * x[1] / y[1], one = (u, k) => Math.abs(k) === 1 ? (u[2] === "feet" ? "foot" : u[2] === "inches" ? "inch" : u[2].replace(/s\b/, "")) : u[2]
    return round(n) + " " + one(x, n) + " is " + round(Number(v.toPrecision(5))) + " " + one(y, Number(v.toPrecision(5))) + "."
}
function calc(t) {
    let e = " " + t.replace(/^(?:what's|how much is|calculate|compute|what does|solve|work out) /, "").replace(/ (?:equal|equals|make)$/, "").replace(/=$/, "") + " "
    const had = /\d/.test(e) && /[-+*\/^%]|plus|minus|times|multiplied|divided|over|percent|squared|cubed|square root|power|half of|x \d/.test(e); if (!had) return null
    e = e.replace(/(\d+(?:\.\d+)?) % (?:of|off) (\d+(?:\.\d+)?)/, (m, p, v) => /off/.test(m) ? "(" + v + "-" + v + "*" + p + "/100)" : "(" + p + "/100*" + v + ")").replace(/ half of /g, " 0.5 * ").replace(/ (?:the )?square root of (\d+(?:\.\d+)?)/g, " √$1").replace(/ squared/g, "^2").replace(/ cubed/g, "^3").replace(/ to the power of | to the (?=\d)/g, "^").replace(/ plus | and (?=\d)/g, "+").replace(/ minus | take away | subtract /g, "-").replace(/ divided by | over /g, "/").replace(/ (?:multiplied by|times|by|x) /g, "*").replace(/(\d) %/g, "$1/100").replace(/(\d)(?:st|nd|rd|th)\b/g, "$1")
    const v = sum(e.trim().replace(/ (?=[-+*\/^)])|(?:[-+*\/^(]) /g, m => m.trim())); return v === null ? null : v
}

// ------------------------------------------------------------------ things that can be switched, chosen and opened
const SWITCH = [ // [key, what it's called when answering, names…]
    ["dark", "Dark mode", "dark mode", "dark theme", "night mode", "dark"], ["nightLight", "Night light", "night light", "night shift", "warm light", "blue light filter"], ["dnd", "Do Not Disturb", "do not disturb", "don't disturb", "quiet mode", "silent mode", "focus mode"],
    ["dockAutohide", "Dock hiding", "dock hiding", "dock auto hide", "hiding the dock", "auto hide", "dock autohide"], ["dockMagnify", "Dock magnifying", "magnify", "dock magnification", "magnification", "dock zoom"], ["dockTrash", "The Trash in the dock", "trash in the dock"], ["wobbly", "Wobbly windows", "wobbly windows", "wobbly", "jelly windows", "wobble"], ["uiSounds", "Interface sounds", "interface sounds", "sound effects", "system sounds", "ui sounds"],
    ["glass", "Frosted glass", "frosted glass", "glass", "blur", "transparency", "glass effect"], ["reduceMotion", "Reduce motion", "reduce motion", "reduced motion", "less motion"], ["clock24", "The 24-hour clock", "24 hour clock", "24 hour time", "24 hour", "military time"], ["clockSeconds", "Seconds on the clock", "seconds", "clock seconds", "seconds on the clock"], ["clockDate", "The date in the menu bar", "date in the menu bar"], ["barLoad", "Processor and memory in the menu bar", "cpu meter", "processor and memory", "performance in the menu bar", "cpu in the menu bar"], ["barMenus", "The menus", "menus", "menu names"],
    ["startupAnimation", "The startup animation", "startup animation", "boot animation"], ["startupSound", "The startup sound", "startup sound", "boot sound"], ["wallpaperAuto", "Matching light and dark wallpapers", "matching wallpapers"], ["accentAuto", "Taking the accent from the wallpaper", "automatic accent", "automatic color"], ["darkAuto", "Automatic dark mode", "automatic dark mode", "auto dark mode"], ["tapToClick", "Tap to click", "tap to click"], ["naturalScroll", "Natural scrolling", "natural scrolling", "natural scroll"], ["updateAlerts", "Update alerts", "update alerts", "update notifications"],
    ["nesuHey", "“Hey Nesu”", "hey nesu", "hey nessu", "listening", "always listening", "voice activation"], ["nesuSpeak", "Speaking my answers", "your voice", "speaking", "talking", "spoken answers", "voice answers"], ["wifi", "Wi-Fi", "wifi", "wireless", "the internet", "internet"], ["bluetooth", "Bluetooth", "bluetooth"], ["animations", "Animations", "animations", "window animations", "effects"], ["mute", "Mute", "mute"], ["gameFps", "The frame counter", "fps", "fps counter", "frame counter", "frame rate", "frames per second"], ["pill", "The live pill", "live pill", "the pill", "pill", "dynamic island"], ["airplane", "Airplane mode", "airplane mode", "airplane", "flight mode", "plane mode"]]
const COLORS = [["Blue", "#2F7DF6"], ["Mint", "#12A98A"], ["Violet", "#7A5CF5"], ["Coral", "#F2604F"], ["Amber", "#E08A12"], ["Rose", "#E44C8A"], ["Graphite", "#667085"], ["Purple", "#8B3FE8"], ["Pink", "#E0408F"], ["Red", "#DC3545"], ["Orange", "#E46C0A"], ["Yellow", "#B88700"], ["Green", "#1F9D6B"], ["Teal", "#0E8F9C"], ["Turquoise", "#0E9AA7"], ["Gray", "#667085"], ["Grey", "#667085"], ["Gold", "#B8860B"], ["Lime", "#5B9A14"], ["Navy", "#2A4B9B"], ["Cyan", "#0891B2"], ["Black", "#3A4150"], ["Brown", "#8A5A3C"]]
const PAGES = [["network", "Network", "network", "ad blocker", "ad blocking", "ads", "wifi", "internet", "ethernet"], ["bluetooth", "Bluetooth", "bluetooth", "headphones", "headset", "earbuds"], ["look", "Appearance", "appearance", "theme", "themes", "looks", "accent color", "color", "font", "fonts"], ["wallpaper", "Wallpaper", "wallpaper", "background", "wallpapers", "background picture"], ["saver", "Screen Saver", "screen saver", "screensaver"], ["dock", "Dock", "dock", "dock folders"], ["bar", "Menu Bar", "menu bar", "clock style", "top bar"], ["frames", "Window Style", "window style", "window buttons", "round corners", "pointer size", "cursor", "mouse pointer"], ["widgets", "Widgets", "widgets", "widget"], ["motion", "Animations", "animations", "closing animation", "opening animation", "window animation", "animation", "effects", "window effects"], ["display", "Displays", "display", "displays", "screen", "resolution", "monitor", "screen size"], ["nesu", "Nesu", "nesu", "assistant", "voice", "your settings"], ["phone", "Phone", "phone", "my phone", "texting", "calling", "messages", "phone link"], ["android", "Android Apps", "android", "android apps"], ["windows", "Windows Apps", "windows apps", "windows programs", "exe files", "wine"], ["printers", "Printers", "printers", "printer", "printing", "ink"], ["vr", "VR Headset", "vr", "vr headset", "pc vr", "virtual reality", "quest"], ["sound", "Sound", "sound", "speakers", "speaker", "audio", "microphone", "sound output"], ["keyboard", "Keyboard", "keyboard", "keyboard layout", "language"], ["mouse", "Mouse & Touchpad", "mouse", "touchpad", "trackpad", "scrolling", "pointer speed"], ["power", "Power & Lock", "power", "battery", "lock screen", "screen lock", "sleep"], ["time", "Date & Time", "date and time", "time", "clock", "time zone", "timezone"], ["update", "Updates", "updates", "update", "system update"], ["corners", "Screen Corners", "corners", "screen corners", "hot corners"], ["gaming", "Games", "game mode", "gaming", "game settings"], ["people", "Users", "users", "user accounts", "accounts", "people", "guest account", "family"], ["usage", "Screen Time", "screen time", "parental controls", "time limits", "bedtime", "limits"], ["shortcuts", "Shortcuts", "shortcuts", "keyboard shortcuts", "hotkeys"], ["about", "About", "about", "about this computer", "system info"]]
const SITES = { youtube: "https://www.youtube.com", google: "https://www.google.com", gmail: "https://mail.google.com", "google drive": "https://drive.google.com", "google docs": "https://docs.google.com", "google maps": "https://maps.google.com", maps: "https://www.openstreetmap.org", netflix: "https://www.netflix.com", github: "https://github.com", reddit: "https://www.reddit.com", wikipedia: "https://en.wikipedia.org", twitter: "https://x.com", instagram: "https://www.instagram.com", facebook: "https://www.facebook.com", tiktok: "https://www.tiktok.com", twitch: "https://www.twitch.tv", amazon: "https://www.amazon.com", ebay: "https://www.ebay.com", spotify: "https://open.spotify.com", discord: "https://discord.com/app", whatsapp: "https://web.whatsapp.com", roblox: "https://www.roblox.com", hulu: "https://www.hulu.com", "disney plus": "https://www.disneyplus.com", outlook: "https://outlook.live.com", chatgpt: "https://chatgpt.com", claude: "https://claude.ai", pinterest: "https://www.pinterest.com", linkedin: "https://www.linkedin.com", canva: "https://www.canva.com", scratch: "https://scratch.mit.edu", duolingo: "https://www.duolingo.com", "khan academy": "https://www.khanacademy.org" }
const NICK = [ // everyday names for apps
    ["browser", "web browser", "internet browser", "the internet", "internet", "web", "firefox", "mozilla"], "firefox-esr", ["files", "file manager", "my files", "file explorer", "finder", "explorer", "folders", "documents folder"], "thunar", ["terminal", "command line", "console", "shell", "command prompt"], "foot", ["settings", "system settings", "preferences", "control panel", "system preferences"], "nexos-settings", ["store", "app store", "nexos store", "play store", "the store"], "nexos-store",
    ["task manager", "activity monitor", "system monitor", "processes"], "nexos-monitor", ["calculator", "calc"], "nexos-calculator", ["pictures", "photos", "image viewer", "photo viewer", "gallery", "picture viewer"], "ristretto", ["text editor", "notepad", "editor", "text"], "org.nexos.text", ["video player", "videos", "movie player", "media player"], "io.github.celluloid_player.Celluloid", ["phone", "messages", "texts", "text messages", "phone app", "my messages", "contacts"], "nexos-phone", ["android", "android apps"], "nexos-android", ["calendar", "my calendar", "schedule", "agenda"], "nexos-calendar", ["notes", "my notes", "notes app"], "nexos-notes", ["reminders", "my reminders", "to do list", "todo list", "to dos", "reminders app"], "nexos-reminders", ["camera", "webcam", "photo booth"], "nexos-camera", ["voice memos", "voice memo", "voice recorder", "sound recorder", "recorder"], "nexos-memos", ["backups", "backup", "time machine"], "nexos-backup", ["nearby", "airdrop", "air drop", "sharing", "nearby share"], "nexos-share", ["phone screen", "my phone's screen", "screen mirroring"], "nexos-mirror", ["storage", "disk cleaner", "cleaner", "storage cleaner", "disk space", "disk usage"], "nexos-storage", ["copy text", "text scanner", "text reader"], "nexos-textin", ["passwords", "password manager", "keychain", "my passwords"], "nexos-passwords", ["transfer", "data transfer", "migration"], "nexos-transfer", ["games", "my games", "game library", "all my games"], "nexos-games", ["characters", "character map", "special characters", "symbols", "unicode", "character viewer", "special letters", "letters"], "nexos-characters", ["app maker", "game maker", "app builder", "game builder"], "nexos-maker",
    ["roblox", "sober"], "org.vinegarhq.Sober", ["minecraft", "prism", "prism launcher"], "org.prismlauncher.PrismLauncher", ["steam"], "com.valvesoftware.Steam", ["discord"], "com.discordapp.Discord", ["word", "microsoft word", "excel", "powerpoint", "office", "libre office"], "org.libreoffice.LibreOffice", ["launcher", "all apps", "my apps", "app list", "apps"], "nexos-launcher"]
const SPELL = { youtube: "YouTube", github: "GitHub", tiktok: "TikTok", ebay: "eBay", whatsapp: "WhatsApp", chatgpt: "ChatGPT", linkedin: "LinkedIn", gmail: "Gmail", "google drive": "Google Drive", "google docs": "Google Docs", "google maps": "Google Maps", "disney plus": "Disney Plus", "khan academy": "Khan Academy" }
function siteName(k) { return SPELL[k] || cap(k) }
function findApp(q, S, min) {
    q = q.toLowerCase().replace(/^(?:the |my |a |an |up )+/, "").replace(/ (?:app|application|program|game|window|browser)$/, m => q.trim() === m.trim() ? m : "").trim(); if (!q) return null
    const have = {}; for (const a of S.apps) have[a.id] = a
    const l = S.apps.map(a => [[a.name, a.name.replace(/ (?:web browser|browser|launcher|player|desktop|esr|client)$/i, "")], a])
    for (let i = 0; i < NICK.length; i += 2) if (have[NICK[i + 1]]) l.push([NICK[i], have[NICK[i + 1]]])
    const r = closest(q, l, min); if (r) return r
    for (const a of S.apps) if (q.length > 2 && a.name.toLowerCase().split(/[ -]/).indexOf(q) >= 0) return { it: a, score: .95 } // one word of a longer name
    return null
}
function findPage(q) { q = q.replace(/^(?:my|the|your) /, "").replace(/ (?:settings?|options?|page|preferences|menu)$/, "").trim(); const r = closest(q, PAGES.map(p => [p.slice(1), p]), .8); return r ? r.it : null }
function findSwitch(q) { q = q.replace(/^(?:the|my) /, "").replace(/ (?:mode|feature|setting)$/, m => /dark|quiet|night|silent|focus/.test(q) ? m : "").trim(); const r = closest(q, SWITCH.map(p => [p.slice(1), p]), .78); return r ? r : null }

// ------------------------------------------------------------------ people
function people(S) { return S.contacts.map(c => { const n = c.name.toLowerCase(), w = n.split(/\s+/); return [[n, w[0]].concat(w.length > 1 ? [w[0] + " " + w[w.length - 1], w[w.length - 1]] : [], c.nick || []), c] }) }
const KINFOLK = { mom: ["mom", "mum", "mama", "mommy", "mother", "ma"], dad: ["dad", "daddy", "papa", "father", "pa"], grandma: ["grandma", "granny", "nana", "grandmother"], grandpa: ["grandpa", "granddad", "grandfather", "papa"], brother: ["brother", "bro"], sister: ["sister", "sis"] }
function findPerson(q, S, min) {
    q = q.toLowerCase().replace(/^(?:to |my |the |friend )+/, "").replace(/'s?$/, "").replace(/ (?:mobile|cell|home|work|cell ?phone|phone|(?:on|with) (?:speaker(?: ?phone)?|the phone|my phone)|on (?:his|her|their) .*)$/, "").trim(); if (!q) return null
    if (q.length === 1) { const k = S.contacts.filter(c => c.name.toLowerCase()[0] === q); return k.length === 1 ? { it: k[0], score: .79 } : null } // only the first letter was heard
    const l = people(S); let r = closest(q, l, min || .7); if (r && r.score > .93) return r
    for (const k in KINFOLK) if (KINFOLK[k].indexOf(q) >= 0) { const m = closest(k, l, .9) || KINFOLK[k].map(x => closest(x, l, .95)).filter(x => x)[0]; if (m) return m }
    return r
}
function number(t) { const d = t.replace(/\b(?:oh|o)\b/g, "0").replace(/\bdouble (\d)\b/g, "$1$1").replace(/[^\d+*#]/g, ""); return /^\+?[\d*#]{3,15}$/.test(d) && !/[a-z]{2,}/.test(t.replace(/\b(?:oh|double|area|code)\b/g, "")) ? d : "" }
function pretty(n) { const d = n.replace(/^\+?1(?=\d{10}$)/, ""); return /^\d{10}$/.test(d) ? "(" + d.slice(0, 3) + ") " + d.slice(3, 6) + "-" + d.slice(6) : /^\d{7}$/.test(d) ? d.slice(0, 3) + "-" + d.slice(3) : n }
function mobile(c) { return (c.nums.filter(n => /cell|mobile/i.test(n.l || ""))[0] || c.nums[0] || {}).n || "" }

// ------------------------------------------------------------------ answers
const R = (say, d, more) => Object.assign({ say: say, do: d ? (Array.isArray(d) ? d : [d]) : [] }, more || {})
const cfg = (k, v) => ({ a: "config", k: k, v: v })
const confirm = (say, yes, more) => R(say, null, Object.assign({ ask: { k: "yes", yes: yes }, chips: ["Yes", "No"] }, more || {}))
const done = () => pick(["Done.", "OK, done.", "All set."])
const YES = /^(?:(?:yes|yeah|yep|sure|ok|okay)(?: (?:please|do it|do that|send it|send|restart|shut down|shut it down|log out|empty it|close them|close it|call|call (?:him|her|them)|install it|go ahead|you can|that's right|yes))?|yep|yup|ye|yea|sure|ok|okay|alright|do it|go ahead|go for it|send it|send|call|confirm|correct|right|that's right|of course|absolutely|definitely|please do|yes please|sounds good|perfect|great|do that|uh huh|yes send it|yes do it|yes call|you can|si)$/
const NO = /^(?:no|nope|nah|no thanks|no thank you|cancel|cancel (?:it|that)|don't|do not|don't send(?: it)?|stop|never ?mind|forget (?:it|about it)|not now|wrong|negative|no don't|that's wrong|leave it|skip|skip (?:it|this))$/
const QUIT = /^(?:never ?mind|cancel|cancel (?:that|it)|stop|forget (?:it|about it)|nothing|go away|exit|quit|be quiet|shut up|hush|dismiss|close|bye|goodbye|good bye|that's all|that is all|that's it|i'm done|no thanks|no thank you|stop listening|stop talking)$/

function setTo(k, on, S) { // switching something on or off
    if (k[0] === "wifi" || k[0] === "bluetooth") return R(k[1] + " is " + (on ? "on" : "off") + ".", { a: "radio", k: k[0], v: on })
    if (k[0] === "airplane") return R("Airplane mode is " + (on ? "on. Wi-Fi and Bluetooth are off." : "off. Wi-Fi and Bluetooth are back on."), [{ a: "radio", k: "wifi", v: !on }, { a: "radio", k: "bluetooth", v: !on, quiet: true }])
    if (k[0] === "animations") return R("Animations are " + (on ? "on" : "off") + ".", cfg("reduceMotion", !on))
    if (k[0] === "mute") return R(on ? "Muted." : "Sound is on.", { a: "mute", v: on })
    if (k[0] === "nesuHey") return !on ? R("OK, I won't listen for “Hey Nesu” any more. You can still open me with Super+N.", cfg("nesuHey", false)) : S.voice ? R("Just say “Hey Nesu” whenever you need me.", cfg("nesuHey", true)) : R("I need to get my voice first. You can do that here.", { a: "settings", v: "nesu" })
    if (k[0] === "nesuSpeak" && !on) return R("OK, I'll only write my answers.", cfg("nesuSpeak", false))
    if (S.cfg[k[0]] === on) return R(k[1] + (/s$/.test(k[1]) && !/s on/.test(k[1]) ? " are" : " is") + " already " + (on ? "on" : "off") + ".")
    return R(k[1] + (/(?:windows|sounds|alerts|menus|answers|Seconds on the clock)$/.test(k[1]) ? " are " : " is ") + (on ? "on" : "off") + ".", cfg(k[0], on))
}
const HELP = [["Open things", "Open Firefox"], ["Change settings", "Turn on dark mode"], ["Set it all up", "Set up my computer"], ["Timers and alarms", "Set a timer for 10 minutes"], ["Reminders", "Remind me to feed the cat at 6:30"], ["Call and text", "Text Jake I'm on my way"], ["Weather", "What's the weather?"], ["Sums", "What's 15% of 80?"], ["Look things up", "Who was Ada Lovelace?"], ["Notes", "Write a note: buy milk"]]
const JOKES = ["Why did the computer go to the doctor? It had a virus.", "Why don't programmers like nature? Too many bugs.", "What do you call a fish without eyes? A fsh.", "I told my computer I needed a break. Now it won't stop showing me beach wallpapers.", "Why was the math book sad? It had too many problems.", "What's a computer's favorite snack? Microchips.", "Why did the scarecrow win a prize? He was outstanding in his field.", "How does the moon cut its hair? Eclipse it.", "What do you call a bear with no teeth? A gummy bear.", "Why can't your nose be twelve inches long? Because then it would be a foot."]

// ------------------------------------------------------------------ "set up my computer", one question at a time
const SETUP = [
    { q: "Do you like it light or dark?", chips: ["Light", "Dark", "Switch by itself"], f: t => /dark|night|black/.test(t) ? R("Dark it is.", [cfg("darkAuto", false), cfg("dark", true)]) : /self|auto|both|switch|change/.test(t) ? R("It'll be light in the day and dark in the evening.", cfg("darkAuto", true)) : /light|white|bright|day/.test(t) ? R("Light it is.", [cfg("darkAuto", false), cfg("dark", false)]) : null },
    { q: "What's your favorite color?", chips: ["Blue", "Mint", "Violet", "Coral", "Rose"], f: t => { const c = closest(t.replace(/^(?:i like |my favorite (?:color )?is |maybe |it's )/, "").replace(/ (?:please|one|color)$/, ""), COLORS.map(x => [[x[0]], x]), .7); return c ? R("Nice, " + c.it[0].toLowerCase() + ".", [cfg("accentAuto", false), cfg("accent", c.it[1])]) : null } },
    { q: "Where do you want the dock?", chips: ["Bottom", "Left", "Right"], f: t => { const c = closest(t.replace(/^(?:on |at |to )?(?:the )?/, "").replace(/ side$/, ""), [[["bottom", "down", "below", "underneath"], "bottom"], [["left"], "left"], [["right"], "right"]], .6); return c ? R("The dock is " + (c.it === "bottom" ? "at the bottom" : "on the " + c.it) + ".", cfg("dockSide", c.it)) : null } },
    { q: "Pick a wallpaper.", chips: ["Flow", "Ocean", "Forest", "Sunset", "Aurora", "Surprise me"], f: (t, S) => { if (/surprise|random|any|you (?:pick|choose)|don't care|whatever/.test(t)) return R("Here's one I like.", { a: "paper", v: "" }); const p = paper(t, S); return p ? R("There you go.", { a: "paper", v: p }) : null } },
    { q: "Should I open Firefox every time you sign in?", chips: ["Yes", "No"], f: t => YES.test(t) ? R("OK, it'll be there when you sign in.", { a: "startup", v: "firefox-esr" }) : NO.test(t) ? R("OK, no.") : null },
    { q: "Want to link your phone, so you can call and text from here?", chips: ["Yes", "Not now"], f: t => YES.test(t) ? R("I'll open that for you when we're done.", { a: "later", v: { a: "settings", v: "phone" } }) : NO.test(t) || /later/.test(t) ? R("OK, maybe later.") : null }]
function setup(i, before) { const s = SETUP[i]; return s ? { say: (before ? before + " " : "") + s.q, do: [], ask: { k: "setup", i: i }, chips: s.chips.concat(i ? ["Stop here"] : ["Skip"]), card: { t: "steps", n: SETUP.length, i: i } } : { say: (before ? before + " " : "") + "That's everything. Just ask if you want to change something.", do: [{ a: "now" }] } }
function paper(q, S) { q = q.replace(/ (?:wallpaper|background|picture|one)$/, ""); const l = S.papers.map(p => [[p, p.replace(/ (?:light|dark)$/i, "")], p]); const c = closest(q, l, .72); return c ? c.it : "" }

// ------------------------------------------------------------------ everything Nesu can do
// Each takes the tidied sentence t, the original r, and the state S. Order matters: the first answer wins.
const SKILLS = []
const on = (re, f) => SKILLS.push((t, r, S) => { const m = t.match(re); return m ? f(m, r, S, t) : null })

on(QUIT, () => R("", { a: "hide" }))
on(/^(?:hi|hello|hey|hey there|hi there|good (?:morning|afternoon|evening)|yo|howdy|sup|what's up)$/, (m, r, S) => R(pick(["Hi" + (S.user ? " " + S.user : "") + "! What can I do for you?", "Hey! What do you need?", "Hello! How can I help?"]), null, { again: true }))
on(/^(?:no|nope|nah|yes|yeah|ok|okay|sure)$/, (m, r, S, t) => /^n/.test(t) ? R("OK.") : R("What can I do for you?", null, { again: true }))
on(/^(?:are you (?:there|awake|listening)|can you hear me|hello are you there)$/, () => R("I'm here. What do you need?", null, { again: true }))
on(/^how old are you$|^when(?:'s| is) your birthday$/, () => R("I was born with Nexos 1.4, in December 2026. I'm still learning."))
on(/^where (?:do you live|are you)$/, () => R("Right here, inside your computer."))
on(/^how (?:do|can) i (.+)$|^how to (.+)$/, (m, r, S) => { const q = m[1] || m[2]; if (/screen ?shot|picture of (?:my|the) screen/.test(q)) return R("Press Super, Shift and 5, and pick what you want. Or just tell me to take a screenshot, or to record the screen."); const x = first(q, r.replace(/^how (?:do|can) i |^how to /i, ""), S); return x && !x.ask && x.do.length && x.do.every(a => a.a === "settings" || a.a === "scantext" || a.a === "run" && a.v[0] === "nexos") ? x : null })
on(/^(?:how are you|how's it going|how do you feel|are you ok(?:ay)?)/, () => R(pick(["I'm great, thanks for asking!", "All my circuits are happy. How can I help?"])))
on(/^(?:thanks?|thank you|thank you (?:so|very) much|thanks a lot|cheers|good job|nice|cool|awesome|well done|great|perfect|good (?:girl|boy|bot))$/, () => R(pick(["You're welcome!", "Any time!", "Happy to help."])))
on(/^(?:who are you|what are you|what's your name|introduce yourself|are you (?:a )?(?:robot|human|real|siri|alexa|ai))/, () => R("I'm Nesu. I live in this computer, and I can open apps, change settings, set timers, answer questions, and call or text your friends. What you say to me stays here."))
on(/^(?:who made you|who created you|who built you)/, () => R("I came with Nexos."))
on(/^(?:help|what can (?:you|i) (?:do|say|ask).*|what do you do|what else can you do|show me what you can do|commands|help me)$/, () => R("Here are some things you can ask me.", null, { card: { t: "help", rows: HELP } }))
on(/^(?:(?:tell|crack|say|give|make)(?: me)?(?: (?:a|an|another|one))?(?: (?:good|bad|funny|dad|more))* ?jokes?(?: (?:for|to) me)?|(?:another|a) joke|make me laugh|(?:say|tell me) something funny|joke|another one please)$/, () => R(pick(JOKES)))
on(/^(?:tell me (?:a )?(?:story|bedtime story))$/, () => R("Once upon a time there was a little computer that was very slow. Then someone gave it Nexos, and it lived happily, and quickly, ever after."))
on(/^(?:sing|sing (?:me )?(?:a )?song)/, () => R("La, la, la. I should stick to opening apps."))
on(/^(?:i love you|marry me|do you love me)/, () => R("That's sweet! I like helping you."))
on(/^(?:flip|toss) (?:a |the )?coin|^heads or tails/, () => R(pick(["Heads.", "Tails."])))
on(/^roll (?:a |the )?(?:dice|die|2 dice)/, (m, r, S, t) => /2/.test(t) ? R("I rolled " + (1 + Math.floor(Math.random() * 6)) + " and " + (1 + Math.floor(Math.random() * 6)) + ".") : R("I rolled a " + (1 + Math.floor(Math.random() * 6)) + "."))
on(/^(?:pick|choose|give me|say) a (?:random )?number(?: (?:between|from) (\d+) (?:and|to) (\d+))?/, m => { const a = Number(m[1] || 1), b = Number(m[2] || 10); return R("How about " + (Math.min(a, b) + Math.floor(Math.random() * (Math.abs(b - a) + 1))) + "?") })
on(/^undo(?: (?:that|it|this))?$|^(?:change|put|turn) (?:it|that) back$|^go back$/, () => ({ say: "", do: [{ a: "undo" }] }))
on(/^(?:repeat|repeat that|say (?:it|that) again|what did you say|pardon|what)$/, (m, r, S) => R(S.last || "I haven't said anything yet."))

// ---- setting up
on(/^(?:help me )?(?:set ?up|setup|personalize|customize)(?: (?:my|the|this|a))?(?: new)?(?: (?:computer|pc|nexos|laptop|desktop|system|everything|things|stuff|it|this))?(?: up)?$|^help me set (?:things |everything |it |this )?up/, () => setup(0, "Let's make this computer yours. You can skip any question."))
on(/^(?:help me )?(?:set ?up|connect|link|pair|add)(?: (?:my|the|a|an|your))?(?: new)? (?:phone|iphone|android phone|cell ?phone|samsung|pixel|texting|calling|messages|text messages)(?: up)?$/, () => R("Let's link your phone. Follow the steps here.", { a: "settings", v: "phone" }))
on(/^(?:connect|join|get on)(?: me)?(?: to)?(?: the)? (?:wifi|internet)(?: (?:network )?(?:called |named )?(.+))?$|^connect to (?:the )?(.+?) wifi$|^(?:connect|switch) to (?:the )?(?:network )?(.+)$/, (m, r, S) => { const n = m[1] || m[2] || m[3]; if (m[3]) { const c = closest(n, S.nets.map(x => [[x], x]), .8); return c ? R("Connecting to " + c.it + ".", { a: "join", v: c.it }) : null } if (n) { const c = closest(n, S.nets.map(x => [[x], x]), .7); if (c) return R("Connecting to " + c.it + ".", { a: "join", v: c.it }) } return R("Pick your network here.", { a: "settings", v: "network" }) })
on(/^(?:connect|pair|set ?up|link)(?: (?:my|the|a|some))?(?: new)?(?: bluetooth)? (?:headphones|headset|earbuds|airpods|speaker|controller|bluetooth(?: device)?|mouse|keyboard|gamepad)$/, () => R("Turn it on and pick it from the list here.", [{ a: "radio", k: "bluetooth", v: true }, { a: "settings", v: "bluetooth" }]))
on(/^(?:help me )?(?:set ?up|configure|change|adjust)(?: (?:my|the|an?|some))? (.+?)(?: settings?)?$/, (m, r, S, t) => { if (/^(?:timer|alarm|reminder)/.test(m[1]) || / (?:to|for) /.test(m[1])) return null; if (/^(?:wallpaper|background)$/.test(m[1]) && /^change/.test(t)) return R("Here's a new one.", { a: "paper", v: "" }, { chips: ["Another one", "Show all wallpapers"] }); if (/^android/.test(m[1])) return R("This is where you set up Android apps.", { a: "settings", v: "android" }); const p = findPage(m[1]); return p ? R("Here you can change that.", { a: "settings", v: p[0] }) : null })
on(/^another (?:one|wallpaper|background)$/, () => R("How about this one?", { a: "paper", v: "" }, { chips: ["Another one", "Show all wallpapers"] }))
on(/^show (?:me )?(?:all )?(?:the )?wallpapers$/, () => R("Here they are.", { a: "settings", v: "wallpaper" }))

// ---- phone
const NOPHONE = S => S.phone.linked ? null : R("Your phone isn't linked yet. Let's do that first.", { a: "settings", v: "phone" })
function callTo(name, num, S) {
    if (/^(?:911|112|999|000)$/.test(num)) return confirm("Call " + num + "? In an emergency your phone itself is faster.", R("Calling " + num + ".", { a: "call", n: num, name: "Emergency" }))
    const who = name || pretty(num); return R(S.phone.calls === "dial" ? who + " is ready on your phone. Tap the green button there." : "Calling " + who + ".", { a: "call", n: num, name: name || "" }, { card: { t: "person", name: who, sub: name ? pretty(num) : "" } })
}
function ring(q, S, sure) {
    const no = NOPHONE(S); if (no) return no; if (!S.phone.calls) return R("Your phone is linked for texting only. Look here for how to turn on calls.", { a: "settings", v: "phone" })
    const n = number(q); if (n) return callTo("", n, S)
    const p = findPerson(q, S, sure === false ? .78 : .66)
    if (!p) return sure === false ? null : R("I couldn't find " + cap(q) + " in your contacts. Who do you want to call?", null, { ask: { k: "callwho" }, chips: S.contacts.slice(0, 4).map(c => c.name) })
    const num = mobile(p.it); if (!num) return R(p.it.name + " has no phone number.")
    return p.score < .86 || sure === false ? confirm("Call " + p.it.name + "?", callTo(p.it.name, num, S), { card: { t: "person", name: p.it.name, sub: pretty(num) } }) : callTo(p.it.name, num, S)
}
on(/^(?:hang up|end (?:the |this )?call|hang up the phone|stop the call)$/, (m, r, S) => S.phone.call ? R("", [{ a: "hangup" }, { a: "hide" }]) : R("There's no call right now."))
on(/^(?:answer|pick up|answer (?:the |my )?(?:call|phone|it)|pick it up|pick up the phone|accept(?: the call)?)$/, (m, r, S) => S.phone.call && S.phone.call.state === "ringing" ? R("", [{ a: "answer" }, { a: "hide" }]) : R("Nobody is calling right now."))
on(/^(?:decline|reject|ignore|don't answer)(?: (?:the |this |that )?(?:call|it))?$/, (m, r, S) => S.phone.call ? R("", [{ a: "hangup" }, { a: "hide" }]) : null)
on(/^(?:who called|who called me|missed calls?|did (?:anyone|anybody|someone) call(?: me)?|do i have (?:any )?missed calls)$/, (m, r, S) => { const no = NOPHONE(S); if (no) return no; const l = S.missed || []; return l.length ? R("You missed " + (l.length === 1 ? "a call from " + l[0].name : plural(l.length, "call") + ", the last from " + l[0].name) + ".", null, { chips: ["Call back"], ask: { k: "back", n: l[0].n, name: l[0].name } }) : R("No missed calls.") })
on(/^(?:call|ring|dial|phone|face ?time|video call)(?: up)? (?:back )?(.+)$/, (m, r, S) => /^(?:back|them back)$/.test(m[1]) ? (S.missed && S.missed[0] ? callTo(S.missed[0].name, S.missed[0].n, S) : R("There's nobody to call back.")) : ring(m[1], S))
on(/^(?:make a (?:phone )?call|call someone|call|call a friend|phone call)$/, (m, r, S) => NOPHONE(S) || R("Who do you want to call?", null, { ask: { k: "callwho" }, chips: S.contacts.slice(0, 4).map(c => c.name) }))
function textTo(p, num, body, S) {
    const name = p ? p.name : pretty(num), n = num || mobile(p); if (!n) return R(name + " has no phone number.")
    if (!body) return R("What do you want to say to " + name + "?", null, { ask: { k: "body", n: n, name: p ? p.name : "" }, card: { t: "person", name: name, sub: p ? pretty(n) : "" } })
    body = cap(body.replace(/\bi\b/g, "I").replace(/\bi'(m|ll|d|ve)\b/g, "I'$1"))
    if (S.end && !/[?!.]$/.test(body)) body += S.end
    return R("Here's your message to " + name + ". Send it?", null, { ask: { k: "send", n: n, name: p ? p.name : "", body: body }, chips: ["Send", "Change it", "Cancel"], card: { t: "text", name: name, body: body } })
}
function text(rest, S, sure) { // "jake i'm on my way", "to mom saying hi"
    const no = NOPHONE(S); if (no) return no; if (!S.phone.texts) return R("Your phone is linked for calls only. Look here for how to turn on texting.", { a: "settings", v: "phone" })
    rest = rest.replace(/^(?:message |text )?(?:to )?/i, ""); if (!rest) return R("Who do you want to text?", null, { ask: { k: "textwho" }, chips: S.contacts.slice(0, 4).map(c => c.name) })
    const w = rest.split(" "), split = b => b.join(" ").replace(/^[,:]?\s*(?:(?:and )?(?:saying|say|tell (?:him|her|them)|to say|that says|that|ask (?:him|her|them))\b[,:]? *)/i, "").replace(/^[,:-] */, "")
    let i = 0, d = ""; while (i < w.length && /^[+\d()-]+$/.test(digits([w[i].toLowerCase()])[0])) d += digits([w[i++].toLowerCase()])[0]
    const n = number(d); if (n) return textTo(null, n, split(w.slice(i)), S)
    let best = null
    for (let k = Math.min(3, w.length); k > 0; k--) { const q = w.slice(0, k).join(" ").replace(/[,:]$/, ""); if (k > 1 && /^(?:i|i'm|that|saying|to|hey|hi|what|are|do|can|the|a)$/i.test(w[k - 1])) continue; const p = findPerson(q, S, .72); if (p && (!best || p.score > best.p.score + .04)) best = { p: p, k: k } }
    if (!best) return sure === false ? null : R("I couldn't find " + cap(w.slice(0, 1).join(" ")) + " in your contacts. Who should I text?", null, { ask: { k: "textwho", body: split(w.slice(1)) }, chips: S.contacts.slice(0, 4).map(c => c.name) })
    return textTo(best.p.it, "", split(w.slice(best.k)), S)
}
on(/^(?:read|check|show|open|play)(?: me)?(?: (?:my|the|any))?(?: (?:new|last|latest|unread|recent))? (?:texts?|messages?|text messages?|sms)(?: from (.+))?$|^(?:do i have|are there|have i got|any|did i get)(?: any)?(?: new)? (?:texts?|messages?|text messages?)$|^did (?:anyone|anybody|someone) (?:text|message|write)(?: me)?$|^what did (.+?) (?:say|text|write|send)(?: me)?$/, (m, r, S) => {
    const no = NOPHONE(S); if (no) return no; const q = m[1] || m[2]; let l = S.threads
    if (q) { const p = closest(q, l.map(x => [[x.name, x.name.split(" ")[0]], x]), .7); if (!p) return R("There are no messages from " + cap(q) + "."); l = [p.it] } else l = l.filter(x => x.unread)
    if (!l.length) return R(S.threads.length ? "No new messages." : "There are no messages here yet.", null, S.threads.length ? { chips: ["Open messages"] } : {})
    const f = l[0]; return R((q ? "" : l.length > 1 ? "You have new messages from " + list(l.slice(0, 3).map(x => x.name)) + ". " : "") + f.name + (f.me ? ": you wrote " : " says: ") + "“" + f.text + "”", { a: "read", id: f.id }, { chips: ["Reply", "Open messages"], ask: { k: "reply", n: f.n, name: f.name } }) })
on(/^(?:send (?:a |an )?(?:text(?: message)?|message|sms)|text|message|write (?:a |an )?(?:text(?: message)?|message))(?: to)?(?: (.+))?$/, (m, r, S) => text(r.replace(/^(?:send (?:an? )?(?:text(?: message)?|message|sms)|text|message|write (?:an? )?(?:text(?: message)?|message))(?: to)?(?: |$)/i, ""), S))
on(/^send (.+?) (?:a |an )(?:text(?: message)?|message|sms)(?: .+)?$/, (m, r, S) => { const k = r.match(/^send (.+?) an? (?:text(?: message)?|message|sms)(?: (.+))?$/i); return k ? text(k[1] + " " + (k[2] || ""), S) : null })
on(/^tell (.+)$/, (m, r, S) => { if (!S.phone.linked || !S.phone.texts || /^(?:me|us|a|the)\b/.test(m[1])) return null; const w = m[1].split(" "); for (const n of [2, 1]) { if (w.length <= n) continue; const p = findPerson(w.slice(0, n).join(" "), S, .86); if (p) return textTo(p.it, "", r.split(" ").slice(n + 1).join(" ").replace(/^(?:that|to) /i, m2 => /to/i.test(m2) ? "please " : ""), S) } return null })
on(/^(?:tell|ask|let) (.+?) (?:that|to|if|know|i'm|i am|i'll|i will|we|we're|what|when|where|hi|hello|happy) ?/, (m, r, S) => { if (/^(?:me|us)\b/.test(m[1]) || !S.phone.linked) return null; const k = r.replace(/^(?:tell|ask|let) /i, ""); const p = findPerson(m[1], S, .75); return p ? text(k.replace(/ know(?: that)? /i, " "), S, false) : null })
on(/^(?:text|call) (?:him|her|them)(?: back)?$/, (m, r, S, t) => S.phone.last ? (/^text/.test(t) ? textTo(S.phone.last, S.phone.last.n, "", S) : callTo(S.phone.last.name, S.phone.last.n, S)) : null)

// ---- timers, alarms, reminders, notes
const CLOCKS = (S, k) => S.items.filter(i => i.kind === k).sort((a, b) => a.at - b.at)
on(/^(?:stop|turn off|cancel|dismiss|shut off|silence)(?: (?:the|my|that|this))? (?:alarm|timer|ringing|noise|sound)$|^(?:stop it|i'm awake|snooze.*)$/, (m, r, S, t) => {
    if (S.ringing) return /snooze/.test(t) ? R("I'll ring again in 9 minutes.", { a: "snooze" }) : R("", [{ a: "quiet" }, { a: "hide" }])
    const k = /timer/.test(t) ? "timer" : /alarm/.test(t) ? "alarm" : ""; if (!k) return null; const l = CLOCKS(S, k); return l.length ? R(l.length > 1 ? "I cancelled the next " + k + "." : "The " + k + " is cancelled.", { a: "drop", id: l[0].id }) : R("There's no " + k + " set.") })
on(/^(?:cancel|delete|remove|clear|stop)(?: (?:all|every|all of))?(?: (?:my|the))? (timers?|alarms?|reminders?)$/, (m, r, S) => { const k = m[1].replace(/s$/, ""), l = CLOCKS(S, k); return l.length ? R(l.length > 1 ? "All " + l.length + " " + k + "s are gone." : "The " + k + " is gone.", l.map(i => ({ a: "drop", id: i.id }))) : R("There are no " + k + "s.") })
on(/^(?:how (?:much|long)(?: time)?(?: (?:is|do i have|have i got))?(?: (?:left|remaining|there))?(?: (?:on|until|left on|for) .*(?:timer|alarm).*)?|how (?:much|long).*timer.*|(?:show|what are|what's|check|list|do i have)(?: me)?(?: (?:my|any|the))? (?:timers?|alarms?|reminders?)(?: (?:do i have|are set|left|at))?|when's my (?:alarm|reminder|timer)|(?:what|which) (?:timers?|alarms?|reminders?) (?:do i have|are (?:set|there|on)))$/, (m, r, S, t) => {
    const k = /alarm/.test(t) ? "alarm" : /remind/.test(t) ? "reminder" : "timer", l = CLOCKS(S, k); if (!l.length) return R("There are no " + k + "s.")
    const f = l[0], d = new Date(f.at); return R(k === "timer" ? long((f.at - S.now) / 1000) + " left." : (l.length > 1 ? plural(l.length, k) + ". The next is " : "Your " + k + " is ") + "at " + clock(d, S) + " " + dayName(d, S.now) + (f.text ? ": " + f.text : "") + ".", null, { card: { t: "items", rows: l } }) })
function addTimer(s, name, S) { if (s < 1 || s > 86400 * 2) return R("A timer can be up to 2 days long."); return R("Your timer for " + long(s) + " starts now.", { a: "add", kind: "timer", at: S.now.getTime() + s * 1000, len: s, text: name || "" }, { card: { t: "items" } }) }
on(/\btimer\b|^(?:count ?down|time me)\b/, (m, r, S, t) => { const s = span(t.replace(/(\d) (?:to|too|2) (?=minute)/, "$1 ")); if (s) { const n = s.rest.match(/(?:called|named|for (?:the |my )?)\s*([a-z ]+)$/); return addTimer(s.s, n && !/timer|^\s*$/.test(n[1]) ? cap(n[1].trim()) : "", S) } const b = t.match(/timer (?:for |of |to )?(\d+)$/); if (b) return addTimer(Number(b[1]) * 60, "", S); return R("For how long?", null, { ask: { k: "timer" }, chips: ["1 minute", "5 minutes", "10 minutes", "30 minutes"] }) })
function addAlarm(t, S) { const w = moment(/\b(?:at|for|in|by)\b/.test(t) ? t : t.replace(/(\d)/, "at $1"), S.now, "alarm"); if (!w || w.vague) return null; return R("Your alarm is set for " + atWhen(w, S) + ".", { a: "add", kind: "alarm", at: w.at.getTime(), rep: w.rep || null, text: "" }, { card: { t: "items" }, note: "It rings while the computer is on." }) }
on(/\balarm\b|^wake me(?: up)?\b/, (m, r, S, t) => { if (/^(?:turn off|stop|cancel)/.test(t)) return null; if (/^wake me/.test(t) && !/\b(?:am|pm|noon|evening|afternoon|tonight|in \d|in an?|minutes?|hours?)\b/.test(t)) t = t.replace(/(\d(?::\d\d)?(?: \d\d)?)(?= |$)/, "$1 am"); return addAlarm(t.replace(/^wake me(?: up)?/, "").replace(/.*\balarm\b/, "") || t, S) || addAlarm(t, S) || R("For what time?", null, { ask: { k: "alarm" }, chips: ["6:30 AM", "7:00 AM", "8:00 AM"] }) })
function addReminder(r, S) {
    const t = norm(r), w = moment(t, S.now, "reminder"); let what = clean(r)
    if (w) what = w.rest // the sentence without the time
    what = what.replace(/^(?:remind me|set a reminder|make a reminder|add a reminder|create a reminder|new reminder|don't let me forget)\b/i, "").replace(/\s+/g, " ").trim().replace(/^(?:for|about|that|to|saying)\s+/i, "").replace(/\b(?:at|on|by|in)$/i, "").replace(/^(?:to|that|about)\s+/i, "").trim().replace(/\bi\b/g, "I").replace(/^i have/i, "I have")
    // keep the capitals of what was typed
    const i = r.toLowerCase().indexOf(what.toLowerCase()); if (i >= 0) what = r.substr(i, what.length); what = cap(what.replace(/\bmy\b/gi, "your").replace(/\bI have to\b/i, "you have to"))
    if (w && w.past && what) return R(clock(w.at, S) + " is already over. When should I remind you?", null, { ask: { k: "remindwhen", text: what }, chips: ["In 10 minutes", "In 1 hour", "Tomorrow morning"] })
    if (!what) return R("What should I remind you about?", null, { ask: { k: "remind", when: w ? w.at.getTime() : 0, rep: w ? w.rep : null } })
    if (!w) return R("When?", null, { ask: { k: "remindwhen", text: what }, chips: ["In 10 minutes", "In 1 hour", "Tonight", "Tomorrow morning"], card: { t: "quote", text: what } })
    return R("OK, I'll remind you " + (w.rel && w.rel < 7200 ? "in " + long(w.rel) : "at " + atWhen(w, S)) + ".", { a: "add", kind: "reminder", at: w.at.getTime(), rep: w.rep || null, text: what }, { card: { t: "items" } })
}
on(/^(?:remind me|(?:set|make|add|create)(?: me)? (?:a )?(?:new )?reminder|new reminder|don't let me forget)\b/, (m, r, S) => addReminder(r, S))
on(/^(?:read|show|open|what's in|check|see)(?: me)?(?: (?:my|the))? notes?$|^what are my notes$/, (m, r, S, t) => /open|show/.test(t) ? R("Here are your notes.", { a: "notes" }) : { say: "", do: [{ a: "readnotes" }] })
on(/^(?:write|make|take|add|create|new|save|jot)(?: me)?(?: (?:a|an|this))?(?: (?:quick|new))? (?:down|note|note down|memo)\b|^(?:note|note down|write down|write this down|jot down|remember(?: that)?)\b|^add .+ to my notes$/, (m, r, S) => {
    const b = r.replace(/^add (.+) to my notes$/i, "$1").replace(/^(?:write|make|take|add|create|new|save|jot)?(?: me)? ?(?:(?:a|an|this) )?(?:(?:quick|new) )?(?:note down|down|note|memo|write down|write this down|jot down|remember(?: that)?)\b[:,.]? ?(?:(?:that says|saying|to|that|about)\b ?)?/i, "").trim()
    return b ? R("I wrote it down.", { a: "note", v: cap(b.replace(/\bi\b/g, "I")) }, { card: { t: "quote", text: cap(b.replace(/\bi\b/g, "I")) }, chips: ["Open notes"] }) : R("What should I write down?", null, { ask: { k: "note" } }) })

// ---- the time, dates, weather, sums
on(/^(?:what time is it|what's the time|time|tell me the time|do you know what time it is|what time's it|current time)(?: (?:right now|now))?$/, (m, r, S) => R("It's " + clock(S.now, S) + "."))
on(/^(?:what time is it|what's the (?:current )?time|time|current time|tell me the time)(?: (?:now|right now|at the moment))? in (?:the |a )?(.+?)(?: (?:now|right now))?$/, m => ({ say: "", do: [{ a: "timein", v: title(m[1]) }] }))
on(/^(?:what's|show me|read me|tell me|give me|open)?(?: ?(?:in|on))?(?: ?the)?(?: ?(?:latest|today's|new|top))? ?news(?: today)?$/, () => R("Here's the news.", { a: "url", v: "https://news.google.com" }))
on(/\b(?:exchange rate|stock price|share price|current price|price of|movies? (?:are )?(?:playing|times|schedule)|showtimes|near me|score of|who won|recipe)\b/, (m, r, S, t) => /^(?:search|google|look|open|remind|text|tell|call|write|add|find)/.test(t) ? null : R("Here's what the web says.", { a: "search", v: r }))
// a list for the shop
on(/^(?:buy|get|we need|we're out of) (.+)$/, (m, r, S, t) => { if (/^get\b/.test(t) && !/^get (?:some|more|milk|eggs|bread)\b/.test(t)) return null; const k = r.replace(/^(?:buy|get|we need|we're out of) (?:some |more |a |an )?/i, "").replace(/,? and /g, ", "), n = k.split(/, */).filter(x => x); return R("I put " + list(n) + " on your shopping list.", { a: "list", op: "add", v: k }) })
on(/^(?:what's on|read|show(?: me)?|open|check|what do i need from)(?: (?:my|the))? (?:(?:shopping|grocery) )?list$/, () => ({ say: "", do: [{ a: "list", op: "read" }] }))
on(/^(?:clear|empty|delete|erase)(?: (?:my|the))? (?:shopping|grocery) list$/, () => confirm("Clear the shopping list?", R("The shopping list is empty.", { a: "list", op: "clear" })))
on(/^(?:add|put|write|remove|delete|take|take off|cross off|take out) (.+?) (?:to|on|onto|in|from|off|off of)(?: (?:my|the|a))? (?:shopping|grocery) list$/, (m, r, S, t) => { const off = /^(?:remove|delete|take|cross)/.test(t), w = r.match(/^\w+ (.+?) (?:to|on|onto|in|from|off|off of)(?: (?:my|the|a))? (?:shopping|grocery) list/i), k = (w ? w[1] : m[1]).replace(/^(?:the|some|a|an|out|off) /i, "").replace(/,? and /g, ", "), n = k.split(/, */).filter(x => x); return R(off ? "I took " + list(n) + " off your shopping list." : "I put " + list(n) + " on your shopping list.", { a: "list", op: off ? "remove" : "add", v: k }) })
// ---- the calendar
const PUT = "(?:put|add|schedule|book|create|make|set|set up|new|plan|i have|i've got|i got|there's|there is)", KINDS = "(?:meeting|event|appointment|class|lesson|party|practice|game|exam|test|call|dinner|lunch|breakfast|birthday|interview|trip|flight|concert|movie|rehearsal|date)"
// The words of a sentence without its time, with the capitals it was typed with
function what(raw, w) {
    let k = w && w.rest !== undefined ? w.rest : norm(raw); k = k.replace(new RegExp("^" + PUT + "(?: (?:a|an|my|the|in|new|calendar|event))* "), "").replace(/^(?:called|named|about|for|that|to) /, "").replace(/ (?:to|on|in|onto)(?: (?:my|the))? calendar\b/, "").replace(/\s+/g, " ").trim().replace(/\b(?:at|on|by|in|for|from|to)$/, "").trim()
    const at = String(raw).toLowerCase().indexOf(k); if (at >= 0) k = String(raw).substr(at, k.length); return cap(k.replace(/\bi\b/g, "I")) }
function eventOf(raw, now) { // "Lunch with Sam on Friday from 12 to 1:30" -> { title, s, e, all, day, rep }
    let t = norm(raw), dur = 0; const ft = t.match(/\b(?:from )?(\d{1,2}(?::\d\d)?)(?: (am|pm))? (?:to|until|till) (\d{1,2}(?::\d\d)?)(?: (am|pm|oclock))?(?= |$)/)
    if (ft) { const v = x => { const p = x.split(":"); return Number(p[0]) + Number(p[1] || 0) / 60 }, half = ft[2] || ft[4] || ""; dur = ((v(ft[3]) - v(ft[1])) % 12 + 12) % 12 || 12; const flip = !ft[2] && ft[4] && v(ft[3]) % 12 <= v(ft[1]) % 12; t = t.replace(ft[0], "at " + ft[1] + (half && half !== "oclock" ? " " + (flip ? (half === "pm" ? "am" : "pm") : half) : "")) }
    const fr = t.match(/\bfor (?=(?:an?|\d+|half|quarter)\b[^,]*(?:minute|hour|day|week))/); if (fr && !dur) { const x = span(t.slice(fr.index + 4)); if (x) { dur = x.s / 3600; t = (t.slice(0, fr.index) + x.rest).trim() } }
    const w = moment(t, now, "reminder"); if (!w) return null; const o = { title: what(raw, w), past: w.past === true, w: w, rep: w.rep ? { f: "w", n: 1, days: w.rep } : null }, a = w.at
    if (w.vague) { o.all = true; o.day = a.getFullYear() + "-" + ("0" + (a.getMonth() + 1)).slice(-2) + "-" + ("0" + a.getDate()).slice(-2); o.len = Math.max(1, Math.round(dur / 24)) } else { o.s = a.getTime(); o.e = o.s + (dur || 1) * 36e5 } return o }
function addEvent(r, S) {
    const e = eventOf(r, S.now); if (!e || e.past) return null; if (!e.title || new RegExp("^(?:new )?event$", "i").test(e.title)) return R("What is it called?", null, { ask: { k: "event", e: { s: e.s, e: e.e, all: e.all, day: e.day, len: e.len, rep: e.rep } } })
    return booked(e, S) }
function booked(e, S) { const d = e.all ? new Date(e.day.split("-")[0], e.day.split("-")[1] - 1, e.day.split("-")[2], 12) : new Date(e.s); return R(e.title + " is on your calendar" + (e.all ? " " : " for " + clock(d, S) + " ") + (e.rep ? repName(e.rep.days) : dayName(d, S.now)) + ".", { a: "event", e: { title: e.title, s: e.s, e: e.e, all: e.all, day: e.day, len: e.len, rep: e.rep } }, { chips: ["Open calendar"] }) }
function row(o, S, days) { const d = new Date(o.s); return (days ? cap(DAYS[d.getDay()]).slice(0, 3) + " " + d.getDate() + ", " : "") + (o.all ? "all day" : clock(d, S)) + ": " + o.t }
function planOf(from, to, name, S) { const l = S.events.filter(o => o.s < to && o.e > from); if (!l.length) return R("Nothing's planned " + name + ".", null, { chips: ["Open calendar"] }); const long_ = to - from > 9e7
    return R((l.length === 1 ? "One thing" : plural(l.length, "thing")) + " " + name + ": " + list(l.slice(0, 4).map(o => o.t + (o.all ? "" : " at " + clock(new Date(o.s), S)))) + (l.length > 4 ? ", and more" : "") + ".", null, { card: { t: "list", rows: l.slice(0, 8).map(o => row(o, S, long_)) }, chips: ["Open calendar"] }) }
function theDay(t, S) { const m0 = new Date(S.now.getFullYear(), S.now.getMonth(), S.now.getDate()), at = n => new Date(m0.getFullYear(), m0.getMonth(), m0.getDate() + n).getTime()
    if (/\bnext week\b/.test(t)) { const s = 7 - m0.getDay(); return [at(s), at(s + 7), "next week"] } if (/\b(?:this|the) week\b/.test(t)) return [S.now.getTime(), at(7 - m0.getDay()), "this week"]; if (/\bweekend\b/.test(t)) { const s = (6 - m0.getDay() + 7) % 7; return [at(s), at(s + 2), "this weekend"] } if (/\bthis month\b/.test(t)) return [S.now.getTime(), new Date(m0.getFullYear(), m0.getMonth() + 1, 1).getTime(), "this month"]
    const d = dayIn(t, S.now), n = d ? d.days : 0; return [n ? at(n) : S.now.getTime(), at(n + 1), dayName(new Date(at(n) + 36e5), S.now)] }
on(/^(?:what's|what is|what do i have|what have i got|do i have|have i got|is there|are there|show(?: me)?|read|check|anything|any plans|what are)\b.*\b(?:calendar|schedule|agenda|planned|plans|events?|appointments?|meetings?|going on)\b|^(?:do i have|have i got|is there) (?:anything|something|plans)\b|^what(?:'s| am i doing| do i have)(?: (?:on|planned|to do))?(?: (?:for|on))? (?:today|tomorrow|tonight|this week|next week|this weekend|(?:sunday|monday|tuesday|wednesday|thursday|friday|saturday))$|^my (?:day|schedule|calendar|plans)$/, (m, r, S, t) => { if (/\bnext (?:event|appointment|meeting)\b|weather|forecast|\bdate\b/.test(t) || /^open/.test(t)) return null; if (/^what's (?:today|tomorrow|tonight)$/.test(t)) return null; const d = theDay(t, S); return planOf(d[0], d[1], d[2], S) })
on(/^am i (?:free|busy|available)\b/, (m, r, S, t) => { const w = moment(t, S.now, "reminder"); if (w && !w.vague) { const a = w.at.getTime(), l = S.events.filter(o => !o.all && o.s < a + 36e5 && o.e > a); return R(l.length ? "No, there's " + l[0].t + " at " + clock(new Date(l[0].s), S) + "." : "Yes, you're free then.", null, { chips: ["Open calendar"] }) } const d = theDay(t, S), l = S.events.filter(o => o.s < d[1] && o.e > d[0] && !o.h); return l.length ? planOf(d[0], d[1], d[2], S) : R("Yes, nothing's planned " + d[2] + ".") })
on(/^(?:when(?:'s| is)|what(?:'s| is)) (?:my |the )?next (?:event|appointment|meeting|thing|class|lesson|plan)(?: .*)?$/, (m, r, S) => { const o = S.events.filter(x => !x.all && x.s > S.now.getTime())[0]; return o ? R("Next is " + o.t + ", at " + clock(new Date(o.s), S) + " " + dayName(new Date(o.s), S.now) + (o.p ? ", at " + o.p : "") + ".", null, { chips: ["Open calendar"] }) : R("Nothing's coming up in the next weeks.", null, { chips: ["Open calendar"] }) })
on(/^when(?:'s| is) (?:my |the )?(.+?)(?: (?:event|appointment))?$/, (m, r, S) => { const c = closest(m[1], S.events.map(o => [[o.t.toLowerCase(), o.t.toLowerCase().split(" ")[0]], o]), .85); return c ? R(c.it.t + " is " + (c.it.all ? "" : "at " + clock(new Date(c.it.s), S) + " ") + dayName(new Date(c.it.s), S.now) + ".", null, { chips: ["Open calendar"] }) : null })
on(/^(?:delete|remove|cancel|take|drop|clear) (?:my |the )?(.+?)(?: (?:event|appointment))?(?: (?:from|off|on|in)(?: (?:my|the))? calendar)?$/, (m, r, S, t) => { if (!/calendar|event|appointment|meeting|class|lesson|party|practice/.test(t) && !S.events.some(o => o.t.toLowerCase() === m[1])) return null; const c = closest(m[1], S.events.filter(o => o.id && !o.h).map(o => [[o.t.toLowerCase(), o.t.toLowerCase().split(" ")[0]], o]), .75); return c ? confirm("Take " + c.it.t + " (" + dayName(new Date(c.it.s), S.now) + ") off your calendar?" + (c.it.rep ? " It repeats, and all of it goes." : ""), R(c.it.t + " is off your calendar.", { a: "unevent", id: c.it.id })) : /calendar|event/.test(t) ? R("I can't find that on your calendar.", null, { chips: ["Open calendar"] }) : null })
on(new RegExp("^" + PUT + "(?: (?:a|an|my|the|in|to))*(?: (?:new|event|calendar|\\w+))*? " + KINDS + "\\b.*|^" + PUT + " .+ (?:to|on|in|onto) (?:my |the )?calendar\\b.*|^" + PUT + " (?:a |an )?(?:new )?event\\b.*|^(?:schedule|book) .+|^" + KINDS + " (?:with|at|for|on|tomorrow|today|tonight|next|from|every)\\b.*"), (m, r, S, t) => { if (S.ask || /reminder|widget|timer|alarm|\blist\b|^set (?:the|my)|^make a (?:call|video)/.test(t)) return null; const e = addEvent(r, S); if (e) return e; if (moment(t, S.now, "reminder")) return R("That time is already over. When is it?", null, { ask: { k: "eventwhen", title: what(r, null) } }); if ((new RegExp("^" + KINDS + "\\b").test(t) || /^(?:there's|i have|i've got|i got|make|set|book)\b/.test(t)) && !/calendar|event|meeting|appointment/.test(t)) return null; const k = what(r, null); return /^(?:event|calendar)?$/i.test(k) ? R("What is it, and when?", null, { ask: { k: "eventall" } }) : R("When is it?", null, { ask: { k: "eventwhen", title: k }, chips: ["Today at 5 PM", "Tomorrow at 9 AM"] }) })
on(/^what(?:'s| day is| date is)(?: it)? (?:the (?:day|date) )?(?:of )?(tomorrow|the day after tomorrow)$/, (m, r, S) => { const d = new Date(S.now.getFullYear(), S.now.getMonth(), S.now.getDate() + (/after/.test(m[1]) ? 2 : 1)); return R(cap(m[1]) + " is " + cap(DAYS[d.getDay()]) + ", " + cap(MONTHS[d.getMonth()]) + " " + d.getDate() + ".") })
on(/^(?:what's (?:the date|today's date|today|the day)(?: today)?|what day is (?:it|today)|what date is it|what's the date today|today's date)$/, (m, r, S) => R("It's " + cap(DAYS[S.now.getDay()]) + ", " + cap(MONTHS[S.now.getMonth()]) + " " + S.now.getDate() + "."))
on(/^(?:how (?:many days|long)(?: (?:is it|are there|left))?|days) (?:until|till|to|before) (.+)$/, (m, r, S) => { const n = S.now, F = { christmas: [11, 25], "christmas eve": [11, 24], "new year": [0, 1], "new years": [0, 1], "new year's": [0, 1], "new year's day": [0, 1], "new year's eve": [11, 31], halloween: [9, 31], "valentine's day": [1, 14], "valentines day": [1, 14], "independence day": [6, 4], "4th of july": [6, 4], "saint patrick's day": [2, 17] }; const f = F[m[1].trim()]; let d
    if (f) { d = new Date(n.getFullYear(), f[0], f[1]); if (d < new Date(n.getFullYear(), n.getMonth(), n.getDate())) d.setFullYear(d.getFullYear() + 1) } else { const k = dayIn(m[1], n); if (!k) return null; d = new Date(n.getFullYear(), n.getMonth(), n.getDate() + k.days) }
    const c = Math.round((d - new Date(n.getFullYear(), n.getMonth(), n.getDate())) / 864e5); return R(c === 0 ? "That's today!" : plural(c, "day") + " until " + cap(m[1].trim()) + ".") })
on(/\bweather\b|\bforecast\b|^(?:will it|is it (?:going to|gonna)|is it|does it) (?:rain|snow|be (?:hot|cold|sunny|warm|windy)|raining|snowing|cold|hot|warm|sunny|windy)|^(?:how|what)(?:'s| is|) ?(?:hot|cold|warm|the temperature|the temp)(?! of the (?:cpu|computer))|^(?:do i need|should i (?:take|bring|wear)) (?:an? )?(?:umbrella|jacket|coat)|^temperature(?: outside)?$/, (m, r, S, t) => {
    const d = dayIn(t, S.now) || (/this week|weekend|week/.test(t) ? { days: -1 } : { days: 0 }); let c = (d.rest || t).match(/\b(?:in|for|at) (?!the\b|this\b|degrees|celsius|fahrenheit)([a-z][a-z .']+?)(?: (?:today|now|right now|like|outside|be like))*$/)
    if (c && /^(?:today|now|morning|the)/.test(c[1])) c = null
    return { say: "", do: [{ a: "weather", city: c ? title(c[1].trim()) : "", day: d.days, q: /rain|umbrella/.test(t) ? "rain" : /snow/.test(t) ? "snow" : "" }] } })
on(/\d|\ban? \w+/, (m, r, S, t) => { const u = convert(t); if (u) return R(u); const v = calc(t); if (v === null) return null; if (!isFinite(v)) return R("That can't be worked out."); return R("That's " + round(v) + ".", null, { card: { t: "big", text: round(v), copy: round(v).replace(/,/g, "") } }) })

// ---- sound, light and power
on(/^(?:unmute|un mute|turn (?:the )?(?:sound|volume) (?:back )?on|sound on)(?: .*)?$/, () => R("Sound is on.", { a: "mute", v: false }))
on(/^(?:mute|silence|be silent|turn off the (?:sound|volume)|turn (?:the )?(?:sound|volume) off|sound off|no sound|mute (?:the )?(?:sound|volume|computer|everything|it))$/, () => R("Muted.", { a: "mute", v: true }))
const STEP = (what, up, n, S, a) => { const v = Math.max(0, Math.min(100, (S[what] || 0) + (up ? n : -n))); return R((what === "volume" ? "Volume" : "Brightness") + " is at " + v + "%.", { a: what, v: v }) }
on(/\b(volume|sound|brightness|screen)\b.*?\b(?:to|at|2)? ?(\d{1,3})(?: ?%)?$|^(volume|brightness) (\d{1,3})(?: ?%)?$/, (m, r, S, t) => { if (/timer|alarm|remind|open|corner/.test(t)) return null; const w = /bright|screen/.test(m[1] || m[3]) ? "brightness" : "volume"; let n = Math.min(100, Number(m[2] || m[4])); if (/\bby\b/.test(t)) return STEP(w, !/down|lower|decrease|reduce/.test(t), n, S); if (w === "brightness" && !S.hasBrightness) return R("I can't change the brightness of this screen. Use the buttons on the monitor."); return R((w === "volume" ? "Volume" : "Brightness") + " is at " + n + "%.", { a: w, v: n }) })
on(/^(?:(?:turn|make|put) (?:it |the volume |the sound |the music |volume |sound |music )?(up|down|louder|quieter|softer)(?: a (?:bit|little))?(?: the volume)?|(louder|quieter|softer)|volume (up|down)|(?:turn|put) (up|down) the (?:volume|sound|music)|(raise|lower|increase|decrease|reduce) the (?:volume|sound)|make (?:it|the (?:volume|sound|music)) (louder|quieter|softer))$/, (m, r, S) => STEP("volume", /up|louder|raise|increase/.test(m[0]), 15, S))
on(/^(?:max(?:imum)?|full) (?:volume|sound)$|^(?:turn|set|put) (?:the )?(?:volume|sound) (?:to |all the way )(?:max(?:imum)?|full|up)$/, () => R("Volume is at 100%.", { a: "volume", v: 100 }))
on(/\bbright(?:er|ness)?\b|\bdimm?(?:er)?\b/, (m, r, S, t) => { if (!S.hasBrightness) return R("I can't change the brightness of this screen. Use the buttons on the monitor."); if (/max|full|all the way up/.test(t)) return R("Brightness is at 100%.", { a: "brightness", v: 100 }); return STEP("brightness", !/down|dim|lower|less|reduce|decrease|not so/.test(t), 20, S) })
on(/^(?:lock|(?:lock|look|log|luck|block)(?: up)? (?:the |my |this )?(?:computer|screen|pc|laptop|it|desktop))$/, () => R("", [{ a: "hide" }, { a: "power", v: "lock" }]))
on(/^(?:go to sleep|sleep|put (?:the |my |this )?(?:computer|pc|laptop|it) to sleep|suspend)$/, () => R("Good night.", { a: "power", v: "sleep" }))
on(/^(?:good ?night|night night|sweet dreams|i'm going to bed)$/, () => confirm("Good night! Should I put the computer to sleep?", R("Sleep well.", { a: "power", v: "sleep" })))
on(/^(?:restart|reboot|re start)(?: (?:the |my |this )?(?:computer|pc|laptop|system|nexos|machine|it))?$/, () => confirm("Restart the computer? Save your work first.", R("Restarting.", { a: "power", v: "restart" }), { chips: ["Restart", "Cancel"] }))
on(/^(?:shut ?down|turn off|power off|power down|switch off)(?: (?:the |my |this )?(?:computer|pc|laptop|system|nexos|machine))?$|^(?:shut|turn|power) (?:the |my |this )?(?:computer|pc|laptop|system|it) (?:down|off)$/, () => confirm("Shut down the computer? Save your work first.", R("Goodbye.", { a: "power", v: "shutdown" }), { chips: ["Shut Down", "Cancel"] }))
on(/^(?:log ?out|log off|sign out|sign off|log me out)$/, () => confirm("Log out? Your open apps will close.", R("See you soon.", { a: "power", v: "logout" }), { chips: ["Log Out", "Cancel"] }))
on(/^empty (?:the |my )?(?:trash|recycle bin|bin|trash can)$/, () => confirm("Empty the Trash? You can't get those files back.", R("The Trash is empty.", { a: "trash" }), { chips: ["Empty Trash", "Cancel"] }))
on(/^(?:take|make|grab|capture)(?: (?:a|an|the))? (?:screen ?shot|screen ?cap|picture of (?:the|my) screen|screen)$|^screen ?shot(?: (?:this|that|it))?$/, () => R("", [{ a: "hide" }, { a: "shot" }]))
on(/^(?:stop|end|finish)(?: the| my)? (?:screen )?(?:recording|filming|video)$|^stop recording(?: (?:the|my) screen)?$/, (m, r, S) => S.filming ? R("", [{ a: "hide" }, { a: "msg", v: "record" }]) : R("I'm not recording the screen."))
on(/^(?:record|film|capture|start (?:recording|filming))(?: (?:a video of )?(?:the|my|this) (?:screen|desktop|display|computer))$|^(?:start|make|take|do)(?: a| the)? (?:screen (?:recording|video|capture)|recording of (?:my|the) screen|video of (?:my|the) screen)$|^screen recording$/, (m, r, S) => S.filming ? R("I'm already recording. Say “stop recording” when you're done.") : R("", [{ a: "hide" }, { a: "film" }]))
on(/^(?:transfer|move|copy|migrate|bring(?: over)?|get)(?: (?:all|over))*(?: (?:my|the))?(?: old)? (?:data|files|stuff|things|everything)(?: over)? (?:to|onto|from) (?:a|an|my|the|another)(?: (?:new|old|other))* (?:computer|pc|laptop|windows(?: (?:pc|computer))?|machine)$|^(?:switch|change) computers$/, (m, r, S, t) => R("This app does that, with a USB stick or a hard drive.", { a: "run", v: ["nexos", "transfer", /\bfrom\b/.test(t) ? "bring" : "pack"] }))
on(/^(?:back ?up|save a copy of)(?: (?:all|everything|of|my|the|this))*(?: (?:computer|pc|laptop|files|data|stuff|photos|documents|system))?(?: (?:now|please))?$|^(?:make|start|do|run|create)(?: (?:a|an|the|my|new))* back ?up(?: (?:now|of (?:my |the )?(?:computer|files|data|everything)))?$|^(?:when (?:was|is) (?:my|the) (?:last|latest|next) back ?up|(?:show|open)(?: me)?(?: my| the)? back ?ups?|is my (?:computer|data|stuff) backed up)$/, () => R("Here are your backups.", { a: "run", v: ["nexos", "backup"] }))
on(/^(?:get|bring|restore|find|recover)(?: me)?(?: back)?(?: (?:a|an|my|the|old|deleted|lost|older))* (?:files?|versions?|documents?)(?: back)?(?: (?:i (?:deleted|lost)|from (?:a |the |my )?back ?ups?|from (?:yesterday|last week)))?$/, (m, r, S, t) => /\b(?:restore|recover|deleted|lost|back ?ups?|old|older|yesterday|last week|versions?)\b/.test(t) ? R("Look for it in your backups. If you only just deleted it, it may still be in the Trash.", { a: "run", v: ["nexos", "backup"] }) : null)
on(/^(?:send|share|air ?drop|drop|beam)(?: (?:a|an|the|this|that|some|my|these))* (?:files?|photos?|pictures?|videos?|documents?|folders?)(?: (?:to|with) .+| nearby)?$|^air ?drop(?: (?:this|that|it|something))?$|^(?:share|send) (?:something|it|this|that) nearby$/, () => R("Pick what to send and who gets it.", { a: "run", v: ["nexos", "share"] }))
on(/^(?:show|mirror|put|cast|display|see|open|airplay)(?: me)? (?:my |the )?(?:iphone|ipad)(?:'s)?(?: screen)?(?: (?:on|to|onto|in|here)\b.*)?$|^(?:airplay|screen mirroring)$/, () => R("On the iPhone, open Screen Mirroring and pick this computer.", { a: "run", v: ["nexos", "mirror", "iphone"] }))
on(/^(?:block|stop|hide|remove|turn off|disable|get rid of|no more)(?: all)?(?: (?:the|these|those|my))? (?:ads?|adverts?|advertisements?|commercials|trackers?|tracking|ad ?blocker)(?: (?:everywhere|please|on .+|in .+))?$|^(?:unblock|allow) (?:the )?ads$|^(?:turn on|use|enable) (?:the |an )?ad ?block(?:er|ing)?$/, () => R("Here's the switch for ads, in every app at once.", { a: "settings", v: "network" }))
on(/^print(?: (?:something|a |an |this|that|it|my |the |out).*)?$|^i (?:want|need) to print\b.*$/, () => R("Pick what you want on paper.", { a: "run", v: ["nexos", "print"] }))
on(/^(?:how much|check|do i have(?: enough)?|is there(?: any)?|what's)(?: (?:my|the))? (?:ink|toner)\b.*$|^(?:add|set ?up|connect|find|install)(?: (?:my|a|the|new))* printer$/, () => R("Here are your printers.", { a: "settings", v: "printers" }))
on(/^(?:copy|read|get|grab|take|extract|scan|recognize)(?: me)? (?:the |some |this )?text(?: (?:on|from|off|in|out of|here|with)\b.*)?$/, () => R("Draw a box around the text.", { a: "scantext" }))
on(/^(?:undo|revert|roll ?back|take back|remove|uninstall) (?:the |that |this |an? )?(?:last |latest |new )?(?:nexos |system )?update$|^go back (?:to )?(?:(?:the |an? )?(?:old|older|previous|last|earlier) (?:version|nexos|update|system)|before the (?:last )?update)\b.*$/, () => R("Under “Go back”, pick the day you want.", { a: "settings", v: "update" }))
on(/^(?:find|show|delete|remove|look for)(?: me)?(?: (?:my|the|all|any))? (?:duplicates?|doubles|duplicate (?:files|photos|pictures)|double files|same files)$/, () => R("Let's look for doubles.", { a: "run", v: ["nexos", "storage", "doubles"] }))
on(/^(?:find|show)(?: me)?(?: (?:my|the))? (?:big|biggest|large|largest|huge) files$/, () => R("Here are your biggest files.", { a: "run", v: ["nexos", "storage", "big"] }))
on(/^(?:find|show)(?: me)? (?:similar|look[- ]?alike|almost the same) (?:pictures|photos|images)$/, () => R("Let's look for them.", { a: "run", v: ["nexos", "storage", "alike"] }))
on(/^(?:free up|get back|make|get|i need)(?: (?:some|more|me))* (?:disk |storage )?(?:space|room|storage)(?: (?:on|back)\b.*)?$|^(?:clean|clean up|tidy|tidy up|clear)(?: (?:my|the|this|up))* (?:computer|pc|disk|hard drive|drive|storage|cache|caches)(?: up)?$|^(?:my |the )?(?:disk|computer|pc|storage|hard drive) is (?:almost )?full$|^what(?:'s| is) (?:taking|using|eating)(?: up)?(?: (?:all|my|the|so much|of))* (?:space|storage|disk|room)$/, () => R("Let's see what takes up space.", { a: "run", v: ["nexos", "storage"] }))
on(/^(?:set ?up|connect|link|use|play|start|open)(?: (?:my|a|the|in|with|on|some))* (?:vr|pc ?vr|virtual reality|vr (?:headset|games?|glasses)|(?:meta |oculus )?quest(?: (?:\d|pro|headset))*|oculus)$/, () => R("Here's everything for your headset.", { a: "settings", v: "vr" }))
on(/^(?:play|run|open|install)(?: (?:a|my|some))? windows games?$/, () => R("Double-click the game's .exe file in Files, then press “It's a game”.", { a: "settings", v: "gaming" }))
on(/^(?:show|mirror|put|cast|display|see|open|control|use)(?: me)? (?:my |the )?(?:android )?(?:phone|phone's screen|phone screen)(?: screen)? (?:on|to|onto|in|from) (?:the|my|this|here)?(?: ?(?:screen|computer|pc|laptop|desktop|window|here))?$|^(?:mirror|cast) (?:my |the )?(?:android )?phone(?: screen)?$|^(?:show|open)(?: me)?(?: my| the)? phone screen$/, () => R("Let's get your phone on this screen.", { a: "run", v: ["nexos", "mirror"] }))
on(/^(?:take|make|snap|shoot)(?: (?:a|an|my|another|quick))* (?:selfie|photo|picture|pic|video)(?: (?:of|with) (?:me|us|myself|my face|the (?:web ?cam|camera)))?$|^(?:turn on|start|open) (?:the |my )?web ?cam$/, () => R("Say cheese!", { a: "run", v: ["nexos", "camera"] }))
on(/^(?:record|make|take|start|leave)(?: (?:a|an|my|new|another|quick))* (?:voice (?:memo|note|recording|message)|audio(?: recording)?|sound recording|memo)$|^record (?:my voice|audio|sound|a sound|the lecture|this)$/, () => R("Press the red button when you're ready.", { a: "run", v: ["nexos", "memos"] }))
on(/^(?:what's|what is|show me|find|look up|tell me|get|i forgot|do you know)(?: (?:my|the))+ (?:.+ )?pass ?words?(?: (?:for|to|on|of) .+)?$|^(?:save|store|remember|add|make|create|generate|give me)(?: (?:a|an|my|this|new|strong|good|random|the))* pass ?words?(?: (?:for|to|on) .+)?$/, (m, r, S, t) => /\b(?:wi ?fi|internet|router)\b/.test(t) ? R("I can't see that one. It's usually on a sticker on the router.") : R(/^(?:save|store|remember|add|make|create|generate|give)/.test(t) ? "The Passwords app does that. Press the plus." : "I never read passwords out loud. They're in the Passwords app, behind your main password.", { a: "run", v: ["nexos", "passwords"] }))
on(/^(?:(?:turn|switch) (on|off)|start|stop|end|enable|disable|activate|enter|leave|exit|quit)(?: the)? game mode(?: (on|off))?$|^game mode (on|off)$/, (m, r, S, t) => { const off = /\b(?:off|stop|end|disable|leave|exit|quit)\b/.test(t); return R(off ? "Game Mode is off." : "Game Mode is on. Have fun!", [{ a: "msg", v: "game\n" + (off ? "off" : "on") }]) })
on(/^(?:how (?:long|much)|how much time) (?:have i (?:been (?:on|using)|used|spent on)|did i (?:use|spend on)|was i on)(?: (?:the|my|this))?(?: (?:computer|pc|laptop|screen|nexos|it))?(?: today)?$|^(?:what's|what is|show(?: me)?|how much is)? ?(?:my |the )?(?:screen ?time|time on the computer)(?: (?:today|for today))?$/, () => ({ say: "", do: [{ a: "info", v: "usage" }] }))
on(/^(?:i (?:want|wanna|would like|'d like) to |let's |help me (?:to )?|can (?:i|you) )?(?:make|build|create|design|code|program)(?: me)?(?: (?:a|an|my|our|own|new|little|simple|video))* (?:game|app|apps|games|application|platformer|quiz)(?: myself)?$/, () => R("Let's build something! Pick a start and change everything.", { a: "run", v: ["nexos", "maker"] }))
on(/^(?:submit|send in|upload|publish|share|put|add)(?: (?:my|an?|our|own|the))* (?:app|game)(?: (?:in|into|to|on)(?: the)? (?:app )?store)?$/, () => R("Fill this in, and once it's checked, everybody with Nexos can get it.", { a: "run", v: ["nexos", "store", "send"] }))
on(/^(?:add|make|create|new|set up)(?: (?:a|an|another|new|second))* (?:user|account|person|user account|profile)(?: (?:for|called|named) .+)?$/, () => R("You can add somebody here.", { a: "settings", v: "people" }))
on(/^(?:set|add|make|put)(?: (?:a|an|the|up|on|some))* (?:time limits?|screen time limits?|limits?|bedtime|parental controls?)(?: (?:for|on) .+)?$|^limit .*(?:screen time|computer time)$/, () => R("That's under Screen Time.", { a: "settings", v: "usage" }))
on(/^(?:let's |i (?:want|wanna) (?:to )?)?(?:play|show|open|see)(?: me)?(?: (?:some|a|my|all|the|of))* games?$|^(?:what|which) games (?:do i have|can i play|are (?:there|installed|here))$|^i'm bored$/, () => R("Here are your games.", { a: "open", id: "nexos-games" }))
on(/^(?:start|show|run|turn on|play|open|begin)(?: (?:the|my|a))? screen ?savers?(?: now)?$|^screen ?saver$/, () => R("", [{ a: "hide" }, { a: "saver" }]))
on(/^(?:turn (?:on|off)|make it|let it|start|stop|i want)(?: the)? (snow|rain|fireflies|bubbles|shooting stars)(?:ing)?(?: (?:on|off))?$|^(?:make it|let it) (snow|rain)$|^(?:start|stop) (snowing|raining)$/, (m, r, S, t) => { const w = (m[1] || m[2] || m[3]).replace(/ing$/, ""), off = /\b(?:off|stop)\b/.test(t), k = w === "shooting stars" ? "stars" : w; return R(off ? "OK, it's calm again." : ({ snow: "Let it snow!", rain: "Here comes the rain.", fireflies: "Fireflies are out.", bubbles: "Bubbles!", stars: "Make a wish." })[k], cfg("wallpaperFx", off ? "" : k)) })
on(/^(?:open|show|give)(?: me)?(?: (?:the|my|all|an?))* (?:emojis?|emoji (?:picker|panel|list|keyboard)|smileys)$|^emojis?$/, () => R("", [{ a: "hide" }, { a: "msg", v: "emoji" }]))
on(/^(?:how (?:do|can|would) (?:i|you) (?:type|write|make|get|insert|put)|where(?:'s| is| are| can i find)|(?:find|show|give|get|copy|insert|look up)(?: me)?)(?: (?:an?|the|this|some))* (?:letter (\S+)|(?!an? )(.+?) (?:sign|symbol|character|letter)s?)(?: (?:on|with|in) (?:my |the |this )?(?:keyboard|computer|nexos))?$/, m => /^(?:me )?(?:an?|the|me)$/.test(m[2] || "") ? null : R("Here it is.", { a: "run", v: ["nexos", "characters", (m[1] || m[2]).replace(/^(?:special|weird|unicode|strange)$/, "latin")] }))
on(/^(?:open|show|what's (?:in|on))(?: me)?(?: (?:the|my))* (?:clip ?board(?: history)?|copied things)$|^what did i copy$|^clip ?board(?: history)?$/, () => R("", [{ a: "hide" }, { a: "msg", v: "clips" }]))
on(/^(?:battery|how(?:'s| is|) ?(?:much|my|the)? ?(?:battery|charge|power).*|what's (?:my|the) battery.*|battery (?:level|percentage|life))$/, (m, r, S) => S.hasBattery ? R("The battery is at " + S.battery + "%" + (S.charging ? " and charging." : ".")) : R("This computer has no battery."))
on(/^(?:how much|what's my|check(?: my)?)(?: (?:free|disk))*(?: (?:space|storage|room))(?: .*)?$|^(?:storage|disk space|free space)$/, () => ({ say: "", do: [{ a: "info", v: "disk" }] }))
on(/^(?:how much|what's my)(?: (?:free))?(?: (?:memory|ram))(?: .*)?$|^why is (?:my |the |this )?(?:computer|pc|it|laptop) (?:so )?slow$/, (m, r, S, t) => /slow/.test(t) ? R("Task Manager shows what's using the most.", { a: "open", id: "nexos-monitor" }) : { say: "", do: [{ a: "info", v: "memory" }] })
on(/^(?:what(?:'s)?|which|show|tell me)? ?(?:my|the)? ?(?:ip(?: address)?|(?:nexos |system )?version(?: of nexos)?|nexos version)(?: is this| do i have| am i (?:on|running|using)| am i on)?$/, (m, r, S, t) => /ip/.test(t) ? { say: "", do: [{ a: "info", v: "ip" }] } : /version/.test(t) ? R("This is Nexos " + S.version + ".") : null)
on(/^(?:am i (?:online|connected)|is the (?:internet|wifi) (?:working|on)|(?:what|which) (?:wifi|network) am i (?:on|connected to|using)|check (?:my |the )?(?:internet|connection))/, () => ({ say: "", do: [{ a: "info", v: "net" }] }))
on(/^(?:update|check for updates|update (?:the |my |this )?(?:computer|pc|system|nexos|software|everything)|are there (?:any )?updates|install (?:the )?updates?|is there an update)$/, () => R("Here you can check for updates.", { a: "settings", v: "update" }))

// ---- music and videos
on(/^(?:pause|pause (?:the |this |my )?(?:music|song|video|movie|it|playback)|stop (?:the |this |my )?(?:music|song|video|playing))$/, () => ({ say: "", do: [{ a: "media", v: "pause" }] }))
on(/^(?:play|resume|unpause|continue|keep playing|play (?:the |my |some )?(?:music|song|video|it)|resume (?:the )?(?:music|song|video))$/, () => ({ say: "", do: [{ a: "media", v: "play" }] }))
on(/^(?:next|skip|next (?:song|track|video|one)|skip (?:this|the|to the next)(?: (?:song|track|one))?)$/, () => ({ say: "", do: [{ a: "media", v: "next" }] }))
on(/^(?:previous|last|previous (?:song|track|one)|play (?:the )?(?:last|previous) (?:song|track|one)(?: again)?|go back a song)$/, () => ({ say: "", do: [{ a: "media", v: "previous" }] }))
on(/^(?:what's (?:playing|this song|the song|the name of this song|this)|what song is this|what am i listening to|who sings this)$/, () => ({ say: "", do: [{ a: "media", v: "what" }] }))
on(/^(?:play|put on|watch|show me) (.+?)(?: on youtube| video| videos)$|^(?:play|put on) (.+)$/, (m, r, S) => { const q = (m[1] || m[2]).trim(); if (!m[1]) { const a = findApp(q, S, .86); if (a) return R("Opening " + a.it.name + ".", { a: "open", id: a.it.id }); if (NICK.some(n => Array.isArray(n) && n.indexOf(q) >= 0)) return R(cap(q) + " isn't on this computer yet. Should I look in the Store?", null, { ask: { k: "yes", yes: { say: "Let me look in the Store.", do: [{ a: "find", v: q }] } }, chips: ["Yes", "No", "Play " + q + " on YouTube"] }) } return R("Here's " + q + " on YouTube.", { a: "url", v: "https://www.youtube.com/results?search_query=" + encodeURIComponent(q) }) })

// ---- the web
on(/^(?:search|google|look up|search up|look|find|duckduckgo|bing)(?: (?:the web|online|the internet|google|on google|youtube|wikipedia))?(?: for)? (.+)$/, (m, r, S, t) => { if (/^find (?:my |the )?(?:file|folder|document)/.test(t)) return null; const q = r.replace(/^(?:search up|look up|search|google|look|find|duckduckgo|bing)(?: (?:the web|online|the internet|google|on google|youtube|wikipedia))?(?: for)? /i, "").replace(/ on (?:the web|google|the internet|youtube)$/i, ""); return /youtube/.test(t) ? R("Here's " + q + " on YouTube.", { a: "url", v: "https://www.youtube.com/results?search_query=" + encodeURIComponent(q) }) : /wikipedia/.test(t) ? { say: "", do: [{ a: "lookup", q: q }] } : R("Here's what the web says about " + q + ".", { a: "search", v: q }) })
on(/^(?:go to|open|visit|take me to|show me) (?:the )?(?:website |site |web ?page )?([a-z0-9-]+(?: ?(?:\.| dot ) ?[a-z0-9-]+)* ?(?:\.| dot ) ?(?:com|org|net|edu|gov|io|tv|co|us|uk|de|app|dev|gg|me|info))$/, m => { const u = m[1].replace(/ ?(?: dot |\.) ?/g, ".").replace(/ /g, ""); return R("Opening " + u + ".", { a: "url", v: "https://" + u }) })

// ---- looks
on(/^(?:(?:change|set|make|use|switch|put|give me|pick|turn)(?: me)?(?: to)?(?: (?:the|my|a|an|this))?(?: (?:accent|main|theme|highlight|system))?(?: colou?r)?s?(?: scheme)?(?: (?:to|as|be))? ?)(?:the )?(?:colou?r )?([a-z]+)(?: (?:the )?(?:accent|theme|main)?(?: ?colou?r)?)?$/, (m, r, S, t) => { if (!/colou?r|accent|theme/.test(t)) return null; const c = closest(m[1], COLORS.map(x => [[x[0]], x]), .75); return c ? R(c.it[0] + " it is.", [cfg("accentAuto", false), cfg("accent", c.it[1])]) : null })
on(/\b(?:wallpaper|background|desktop picture)\b/, (m, r, S, t) => { if (/^(?:turn|open|show)/.test(t)) return null; const k = t.match(/(?:to|use|set|put|make|want)(?: (?:the|my|a|an|it))?(?: (?:wallpaper|background|desktop picture))?(?: (?:to|as|be))?(?: (?:the|a|an))? (.+?)(?: (?:wallpaper|background|picture|desktop picture|as (?:my |the )?(?:wallpaper|background)))?$/); const n = k && !/^(?:wallpaper|background|new|different|something else|another|random)/.test(k[1]) ? k[1] : ""; if (/colou?r|solid|plain/.test(n) || (n && closest(n, COLORS.map(x => [[x[0]], x]), .9) && !paper(n, S))) { const c = closest(n.replace(/(?:solid|plain|colou?r)/g, "").trim(), COLORS.map(x => [[x[0]], x]), .75); if (c) return R(c.it[0] + " it is.", { a: "paper", v: c.it[1] }) } const p = n ? paper(n, S) : ""; return p ? R("There you go.", { a: "paper", v: p }) : R(n ? "I don't have that one, so here's another." : "Here's a new one.", { a: "paper", v: "" }, { chips: ["Another one", "Show all wallpapers"] }) })
on(/^(?:use|switch to|set|change|try|give me|apply|make it|put on)(?: (?:the|my|to|a))*(?: (?:look|theme|style))?(?: to)? (.+?)(?: (?:look|theme|style))?$/, (m, r, S, t) => { if (!/look|theme|style/.test(t)) return null; const c = closest(m[1].replace(/^(?:the |to )+/, ""), S.looks.map(l => [[l], l]), .75); return c ? R("Here's the " + c.it + " look.", { a: "look", v: c.it }, { chips: ["Undo"] }) : null })
on(/\bdock\b/, (m, r, S, t) => {
    const s = t.match(/\b(left|right|bottom|botom|button|side)\b/); if (s && /move|put|place|set|dock (?:to|on|at)|make|have|want|change|bring/.test(t)) { const v = /bot|button/.test(s[1]) ? "bottom" : s[1] === "side" ? "left" : s[1]; return R("The dock is " + (v === "bottom" ? "at the bottom" : "on the " + v) + " now.", cfg("dockSide", v)) }
    if (/bigger|larger|increase|grow/.test(t)) return R("I made the dock bigger.", cfg("dockSize", Math.min(88, S.cfg.dockSize + 12))); if (/smaller|shrink|decrease|reduce/.test(t)) return R("I made the dock smaller.", cfg("dockSize", Math.max(30, S.cfg.dockSize - 12)))
    if (/^(?:hide|auto ?hide)/.test(t)) return R("The dock hides until you point at the edge of the screen.", cfg("dockAutohide", true)); if (/^(?:show|always show|unhide|stop hiding)/.test(t)) return R("The dock stays on screen.", cfg("dockAutohide", false))
    let k = t.match(/^(?:add|put|keep|pin) (.+?) (?:to|in|on) the dock$/); if (k) { const a = findApp(k[1], S); return a ? R(a.it.name + " is in the dock.", { a: "dock", id: a.it.id, v: true }) : null } k = t.match(/^(?:remove|take|unpin|delete) (.+?) (?:from|off|out of) the dock$/); if (k) { const a = findApp(k[1], S); return a ? R(a.it.name + " is out of the dock.", { a: "dock", id: a.it.id, v: false }) : null } return null })
on(/^(?:move|put|make|set) (?:the )?(?:window |close )?buttons (?:to|on)(?: the)? (left|right)(?: side)?$/, m => R("The window buttons are on the " + m[1] + ".", cfg("buttonsSide", m[1])))
on(/^(?:make|set|turn) (?:the |my )?(?:text|font|letters|everything|screen|icons|mouse pointer|mouse cursor|pointer|cursor|mouse)(?: size)? (bigger|larger|smaller|big|huge|normal)$/, (m, r, S, t) => /pointer|cursor|mouse/.test(t) ? R("I changed the pointer size.", cfg("cursorSize", /smaller|normal/.test(m[1]) ? 24 : /huge/.test(m[1]) || S.cfg.cursorSize === 32 ? 48 : 32)) : R("Change “Scale” here to make everything bigger or smaller.", { a: "settings", v: "display" }))
on(/^(?:add|put|show|place)(?: (?:a|an|the))? (.+?) (?:widget|to (?:my|the) desktop|on (?:my|the) desktop)(?: (?:to|on) (?:my|the) desktop)?$/, m => { const c = closest(m[1].replace(/ widget$/, ""), [[["clock", "digital clock", "time"], ["clock", "Clock"]], [["analog clock", "round clock", "wall clock"], ["analog", "Clock"]], [["calendar", "date"], ["calendar", "Calendar"]], [["system", "cpu", "performance", "memory", "processor"], ["system", "System"]], [["note", "sticky note", "notes"], ["note", "Note"]]], .7); return c ? R(c.it[1] + " added. Drag it where you like.", { a: "widget", v: c.it[0] }) : null })
on(/^(?:remove|delete|clear|hide|take off) (?:all )?(?:the |my )?widgets$/, () => R("The widgets are gone.", cfg("widgets", []), { chips: ["Undo"] }))
on(/^(?:play|show)(?: me)? (?:the )?(?:startup|boot|start up|intro) animation$/, () => R("", [{ a: "hide" }, { a: "intro" }]))
on(/^(?:turn |switch |put )?(?:the )?lights? (on|off|out)$|^turn (on|off) the lights?$/, (m, r, S) => setTo(SWITCH[0], !/on/.test(m[1] || m[2]), S))
on(/^(?:i want|i'd like|i would like|give me|can i have|make it|make everything|use)(?: (?:a|the|my))? ([a-z]+)(?: (?:theme|accent|colou?r|colou?rs|design))?$/, (m, r, S, t) => { const c = closest(m[1], COLORS.map(x => [[x[0]], x]), .9); return c && !/^(?:make it|use) (?:light|dark)/.test(t) ? R(c.it[0] + " it is.", [cfg("accentAuto", false), cfg("accent", c.it[1])]) : null })
on(/^(?:put|move|show|set) the clock (?:in|to|on|at)(?: the)? (middle|center|centre|right)(?: side)?(?: of .*)?$/, m => R("The clock is " + (m[1] === "right" ? "on the right" : "in the middle") + ".", cfg("barClock", m[1] === "right" ? "right" : "center")))
on(/^(?:use|switch to|set|show|change to)(?: (?:the|a|my))?(?: clock to)? ?(24|12) hour(?: (?:time|clock|format))?$/, m => R("The clock shows " + m[1] + "-hour time.", cfg("clock24", m[1] === "24")))
on(/^(?:light mode|(?:turn on|use|switch to|set|go to|make it|change to) (?:the )?(?:light|bright|day)(?: (?:mode|theme))?|lights on)$/, (m, r, S) => S.cfg.dark ? R("Light mode is on.", cfg("dark", false)) : R("Light mode is already on."))
on(/^(?:dark mode|(?:use|switch to|set|go to|make it|change to|go) (?:the )?dark(?: (?:mode|theme))?|lights off|night mode)$/, (m, r, S) => setTo(SWITCH[0], true, S))

// ---- windows
on(/^(?:minimi[sz]e|hide)(?: (?:this|the|that|it|my))?(?: (?:window|app))?$/, () => R("", [{ a: "hide" }, { a: "win", v: "min" }]))
on(/^(?:maximi[sz]e|zoom|make (?:this|it|the window) (?:big|bigger|full ?screen|larger)|full ?screen)(?: (?:this|the|it))?(?: (?:window|app))?$/, (m, r, S, t) => R("", [{ a: "hide" }, { a: "win", v: /full/.test(t) ? "full" : "max" }]))
on(/^(?:close|quit|exit)(?: (?:this|the|that|current|it))+(?: (?:window|app|one))?$|^close (?:window|it)$/, () => R("", [{ a: "hide" }, { a: "win", v: "close" }]))
on(/^(?:close|quit|exit)(?: (?:all|every|everything))(?: (?:of )?(?:my|the|open))*(?: (?:windows?|apps?|open apps))?$/, () => confirm("Close every window?", R("All closed.", { a: "win", v: "closeall" })))
on(/^(?:show|go to|see)(?: me)?(?: (?:the|my))? desktop$|^(?:hide|minimi[sz]e) (?:all|everything|all (?:the )?windows)$/, () => R("", [{ a: "hide" }, { a: "win", v: "desktop" }]))
on(/^(?:show|see)(?: me)?(?: all)?(?: (?:my|the|open))* (?:windows|open apps)$|^overview$/, () => R("", [{ a: "hide" }, { a: "win", v: "overview" }]))
on(/^type (.+)$/, (m, r) => R("", [{ a: "hide" }, { a: "type", v: r.replace(/^type /i, "") }]))

// ---- switches: "turn on dark mode"
on(/^(?:turn|put|set) (on|off) (.+)$|^(?:turn|put|set) (.+?) (on|off)$|^(?:(start|stop|hide|show)) (.+)$/, (m, r, S, t) => { const w = m[2] || m[3] || m[6], v = m[1] || m[4] || (/start|show/.test(m[5]) ? "on" : "off"); if (!w) return null; const k = findSwitch(w); if (!k || (m[5] && k.score < .95)) return null; return setTo(k.it, v === "on", S) })
on(/^(?:is|are) (.+?) (on|off)$/, (m, r, S) => { const k = findSwitch(m[1]); if (!k || k.it[0] === "animations") return null; const v = k.it[0] in S.cfg ? S.cfg[k.it[0]] === true : null; return v === null ? null : R(k.it[1] + " is " + (v ? "on" : "off") + ".") })

// ---- apps
const NAMES = { "com.discordapp.Discord": 1 }
function install(q, S) { const a = findApp(q, S, .88); if (a) return R(a.it.name + " is already here.", null, { chips: ["Open " + a.it.name] }); return R("Let me look in the Store.", { a: "find", v: q }) }
on(/^(?:install|download|get|get me|add)(?: (?:the|an?|me))? (.+?)(?: (?:from the (?:app )?store|app|game|on (?:my|this) computer))?$/, (m, r, S, t) => /^(?:add|get)\b/.test(t) && !/store|app$|game$/.test(t) && !NICK.some(n => Array.isArray(n) && n.indexOf(m[1]) >= 0) ? null : install(m[1], S))
on(/^(?:uninstall|remove|delete)(?: (?:the|my))? (.+?)(?: (?:app|game))?$/, (m, r, S, t) => { const a = findApp(m[1], S, .8); if (!a && !/^uninstall/.test(t)) return null; return R("You can remove apps here.", { a: "storepage", v: "mine" }) })
on(/^(?:close|quit|exit|kill|stop|shut|end) (?:the |my )?(.+?)(?: (?:app|window))?$/, (m, r, S) => { const a = findApp(m[1], S, .74); if (!a) return null; if (S.open.indexOf(a.it.id) < 0) { const o = closest(m[1], S.apps.filter(x => S.open.indexOf(x.id) >= 0).map(x => [[x.name], x]), .62); return o ? R("Closing " + o.it.name + ".", { a: "close", id: o.it.id }) : R(a.it.name + " isn't open.") } return R("Closing " + a.it.name + ".", { a: "close", id: a.it.id }) })
on(/^(?:open|launch|start|run|bring up|pull up|show(?: me)?|go to|switch to|fire up|load|boot up|view|take me to|use)(?: up)?(?: (?:the|my|a|an))? (.+)$/, (m, r, S, t) => {
    const q = m[1].replace(/ (?:please|app)$/, "").trim(), sett = /settings?|options|preferences$/.test(q), soft = /^(?:show|go to|switch|take|view|use)/.test(t)
    if (sett && q !== "settings" && !/^system settings?$/.test(q)) { const p = findPage(q); if (p) return R("Here are the " + p[1] + " settings.", { a: "settings", v: p[0] }) }
    const F = { downloads: "Downloads", documents: "Documents", pictures: "Pictures", desktop: "Desktop", music: "Music", videos: "Videos", home: "", trash: "trash:///" }, f = q.replace(/ (?:folder|directory|files)$/, "").replace(/^(?:my|the) /, ""); if (f in F && !(f === "pictures" && /photos/.test(q))) return R("Here's " + (f === "trash" ? "the Trash" : f === "home" ? "your home folder" : "your " + F[f] + " folder") + ".", { a: "folder", v: F[f] })
    if (f === "notes") return R("Here are your notes.", { a: "notes" }); if (f === "search") return R("", [{ a: "hide" }, { a: "msg", v: "search" }]); if (/^(?:control cent(?:er|re)|quick settings)$/.test(f)) return R("", [{ a: "hide" }, { a: "msg", v: "control" }]); if (/^notifications?(?: cent(?:er|re))?$/.test(f)) return R("", [{ a: "hide" }, { a: "msg", v: "notes" }])
    const two = q.split(/ and (?:then )?(?:open )?/); if (two.length > 1) { const l = two.map(x => findApp(x, S)); if (l.every(x => x)) return R("Opening " + list(l.map(x => x.it.name)) + ".", l.map(x => ({ a: "open", id: x.it.id }))) }
    const a = findApp(q, S, .7), site = SITES[f] ? { u: SITES[f], n: siteName(f) } : null
    if (a && (a.score > .9 || !site)) return a.score > .74 ? R((S.open.indexOf(a.it.id) >= 0 && soft ? "Here's " : "Opening ") + a.it.name + ".", { a: "open", id: a.it.id }) : confirm("Do you mean " + a.it.name + "?", R("Opening " + a.it.name + ".", { a: "open", id: a.it.id }))
    if (site) return R("Opening " + site.n + ".", { a: "url", v: site.u })
    const p = findPage(q); if (p && (soft || p[1].length > 0)) return R("Here are the " + p[1] + " settings.", { a: "settings", v: p[0] })
    if (soft) return null
    const s = closest(f, Object.keys(SITES).map(k => [[k], k]), .8); if (s) return R("Opening " + siteName(s.it) + ".", { a: "url", v: SITES[s.it] })
    return R("I don't have an app called " + cap(m[1]) + ". Should I look in the Store?", null, { ask: { k: "yes", yes: { say: "Let me look in the Store.", do: [{ a: "find", v: m[1] }] } }, chips: ["Yes", "No"] }) })
on(/\b(?:cpu|processor|memory|ram|what's using|task manager)\b/, () => R("Task Manager shows what's using the most.", { a: "open", id: "nexos-monitor" }))

// ---- questions for an encyclopedia, and for the web
on(/^(?:(?:who|what|where|when)(?:'s| was| were| are| is| did)|how (?:tall|big|old|far|high|deep|heavy|fast|large|wide)(?: is| are| was)|tell me about|define|explain|what does|do you know) (.+)$/, (m, r) => { const q = r.replace(/^(?:who|what|where|when|how (?:tall|big|old|far|high|deep|heavy|fast|large|wide))(?:'s|s| is| was| were| are| did) (?:the |a |an )?|^(?:tell me about|define|explain|do you know|what does) (?:the |a |an )?/i, "").replace(/ mean$/i, "").replace(/ (?:born|die|died|live|invented|built|made|from|located)$/i, ""); return q.split(" ").length > 6 ? R("Here's what the web says.", { a: "search", v: r }) : { say: "", do: [{ a: "lookup", q: q, full: r }] } })
on(/^(?:who|what|where|when|why|how|which|whose|is|are|does|do|did|can|should|will)\b.+/, (m, r) => R("Here's what the web says.", { a: "search", v: r }))

// ------------------------------------------------------------------ answers to a question Nesu asked
function reply(t, r, A, S) {
    const no = NO.test(t) || QUIT.test(t)
    switch (A.k) {
    case "yes": if (YES.test(t) || (S.chips || []).slice(0, 1).some(c => norm(c) === t)) return A.yes; if (no || /^(?:no|nope|don't|cancel)\b/.test(t)) return R("OK."); return null
    case "setup": { if (/^(?:stop|stop here|quit|cancel|never ?mind|enough|that's (?:all|it|enough)|i'm done|done|exit)$/.test(t)) return { say: "OK. Say “set up my computer” to go on another time.", do: [{ a: "now" }] }; if (/^(?:skip|next|skip (?:it|this)|pass|i don't (?:know|care)|no preference)$/.test(t)) return setup(A.i + 1); const x = SETUP[A.i].f(t, S); if (x) { const n = setup(A.i + 1, x.say); n.do = x.do.concat(n.do); return n } return null }
    case "timer": { if (no) return R("OK."); const s = span(t); if (s) return addTimer(s.s, "", S); const n = t.match(/^(?:for )?(\d+)$/); return n ? addTimer(Number(n[1]) * 60, "", S) : null }
    case "alarm": return no ? R("OK.") : addAlarm(/^(?:at|for|in)\b/.test(t) ? t : "at " + t, S)
    case "remind": { if (no) return R("OK."); if (A.when) return R("OK, I'll remind you at " + atWhen({ at: new Date(A.when), rep: A.rep }, S) + ".", { a: "add", kind: "reminder", at: A.when, rep: A.rep, text: cap(r.replace(/^to /i, "")) }, { card: { t: "items" } }); return addReminder("remind me to " + r.replace(/^to /i, ""), S) }
    case "remindwhen": { if (no) return R("OK."); let w = moment(/^(?:in|at|on|by|every|tomorrow|today|tonight|next|this)\b/.test(t) || dayIn(t, S.now) ? t : /^(?:an?|\d+|half).*(?:minute|hour|day|second|week)/.test(t) ? "in " + t : "at " + t, S.now, "reminder"); if (!w) return null; return R("OK, I'll remind you " + (w.rel && w.rel < 7200 ? "in " + long(w.rel) : "at " + atWhen(w, S)) + ".", { a: "add", kind: "reminder", at: w.at.getTime(), rep: w.rep || null, text: A.text }, { card: { t: "items" } }) }
    case "city": { if (no) return R("OK."); const c = title(r.replace(/^(?:i'm in|i am in|i live in|it's|in|near) /i, "")); return { say: "", do: [{ a: "config", k: "nesuCity", v: c }, { a: "weather", city: c, day: A.day, q: A.q }] } }
    case "event": return no ? R("OK.") : booked(Object.assign({ title: cap(r) }, A.e), S)
    case "eventwhen": { if (no) return R("OK."); const e = eventOf(/^(?:at|on|from|in|tomorrow|today|tonight|next|this|every)\b/.test(t) || dayIn(t, S.now) ? t : "at " + t, S.now); if (!e || e.past) return null; e.title = A.title; return booked(e, S) }
    case "eventall": return no ? R("OK.") : addEvent(r, S)
    case "note": return no ? R("OK.") : R("I wrote it down.", { a: "note", v: cap(r) }, { card: { t: "quote", text: cap(r) } })
    case "callwho": return no ? R("OK.") : ring(t.replace(/^call /, ""), S)
    case "textwho": { if (no) return R("OK."); return text(r.replace(/^(?:text|to) /i, "") + (A.body ? " " + A.body : ""), S) }
    case "body": return no ? R("OK, I won't send anything.") : textTo({ name: A.name || pretty(A.n) }, A.n, r, S)
    case "send": if (YES.test(t)) return R("Sent.", { a: "text", n: A.n, name: A.name, body: A.body }); if (/^(?:change|edit|no change|change (?:it|that)|something else|rewrite)\b/.test(t)) return textTo({ name: A.name || pretty(A.n) }, A.n, "", S); if (no || /^(?:no|don't)\b/.test(t)) return R("OK, I didn't send it."); return null
    case "reply": if (/^(?:reply|yes|answer|yeah|respond|write back)$/.test(t)) return textTo({ name: A.name }, A.n, "", S); { const k = r.match(/^(?:reply|answer|respond|write back)(?: (?:with|saying|that))? (.+)$/i); if (k) return textTo({ name: A.name }, A.n, k[1], S) } if (/^call(?: (?:back|him|her|them))?$/.test(t)) return callTo(A.name, A.n, S); return no ? R("OK.") : null
    case "back": return /^(?:yes|yeah|call back|call(?: (?:him|her|them))?(?: back)?|sure)$/.test(t) ? callTo(A.name, A.n, S) : no ? R("OK.") : null
    }
    return null
}
function first(t, r, S) { for (const f of SKILLS) { const x = f(t, r, S); if (x) return x } return null }

// Words the microphone likes to get wrong at the start of a sentence, and what was meant
const VERBS = [["open", "opened", "open the", "opening", "hoping", "up in", "oh pen", "upon", "often", "ocean"], ["close", "clothes", "post", "closed", "clause", "goes", "chose", "quote", "class", "clue"], ["call", "paul", "cole", "hall", "col", "cal", "carl", "coal", "all", "pull", "tall", "fall", "kall", "cold"], ["text", "test", "next", "texts", "tech", "tex", "taxed", "takes", "tax", "text to"], ["turn on", "turn in", "turned on", "turn un", "turn and", "turnurn on", "turn", "turning", "to on", "turn u"], ["turn off", "turn of", "turned off", "to off", "turn up of"], ["lock", "log", "look", "luck", "loock", "block"], ["restart", "rart", "we start", "to start", "restarts", "three start", "the start", "rest art"], ["set", "said", "sit", "sat", "that", "send", "seth"], ["set a", "sit a", "said a", "set the", "said the"], ["what's", "what", "watts", "was", "once", "which"], ["remind me", "remember me", "rewind me", "mind me", "remained me", "rememind me"], ["move", "moved", "moo", "groove", "remove", "most"], ["write a note", "right a note", "write and note", "rightite a n", "write a no", "right and note"], ["play", "played", "blame", "clay", "place"], ["mute", "moot", "mood", "mewed"], ["take a screenshot", "take a screen shot", "a screenshot"], ["shut down", "shutdown", "shot down", "shut town"], ["what's the weather", "what the weather", "how's the weather", "what's the whether"], ["tell", "tail", "until", "dell"], ["install", "in stall", "instill", "and stall"]]
function guesses(t) { // other readings of the first words
    const w = t.split(" "), out = []
    for (const v of VERBS) { let best = 0, at = 0; for (let n = 1; n <= Math.min(3, w.length); n++) { const h = w.slice(0, n).join(" "); for (let i = 0; i < v.length; i++) { const s = h === v[i] ? 1.1 : i ? alike(h, v[i]) - .08 : alike(h, v[0]); if (s > best) { best = s; at = n } } } if (best > (v[0].indexOf(" ") > 0 && !/^turn|^shut|^set/.test(v[0]) ? .84 : .72) && w.slice(0, at).join(" ") !== v[0]) out.push([best, v[0], at]) }
    return out.sort((a, b) => b[0] - a[0]).slice(0, 5)
}
const VOCAB = ["dock", "volume", "timer", "alarm", "terminal", "wallpaper", "background", "firefox", "settings", "calculator", "computer", "brightness", "bluetooth", "wifi", "reminder", "message", "messages", "weather", "screenshot", "minutes", "minute", "hour", "seconds", "window", "windows", "desktop", "trash", "music", "calendar", "clock", "widget", "dark", "light", "mode", "disturb", "night", "animations", "bigger", "smaller", "percent", "store", "files", "photos", "left", "right", "bottom", "color", "restart", "open", "close", "phone", "contacts", "notes"]
const COMMON = " time times month months letter better movie movies music most must over open other another order under water winter white write right light night might sight fight later order never every even ever cover color call called close clothes class clean clear click like look long love live left life list last late lets make made many more mode move much name near need news next nice note notes number only place play player please point price put read real really reason same send sent show side sing song some start still stop such sure take talk tell test text than thank that their them then there these they thing think this those three through today told tomorrow took turn until used very wait walk want wanted warm wash watch week well went were what when where which while whole will window wish with without word work world would year yesterday young your about after again against also always animal answer around baby back ball because been before began being below best between bird book both boat body brother brought build busy came children city cold come could country days does done door down drink drive each early earth easy enough evening example face fall family fast father feel feet field find fire first fish five floor follow food four friend from front full game gave girl give glad goes good great green ground grow half hand happy hard have head hear heard heart help here high hold home horse house idea into just keep kind knew know land large laugh learn lunch dinner breakfast meeting event party birthday paper part people person picture plan plant quick rain ready remember rest ring river road room round school second seen sentence several shop short should sister sleep slow small smile snow sometimes soon sound south spell stand state stay story street strong study summer supper table teacher tree true uncle upon wanted while whose wind wood yellow yesterday "
const STRONG = a => ["open", "config", "settings", "url", "close", "call", "add", "event", "film", "saver", "radio", "volume", "brightness", "paper", "win", "power", "weather", "note", "list", "mute", "look", "dock", "widget", "shot", "folder", "media", "find", "notes"].indexOf(a.a) >= 0

function think(raw, S) {
    S.events = S.events || []; const r = clean(raw), t = norm(raw); S.end = (String(raw).match(/[?!]+\s*$/) || [""])[0].trim(); if (!t) return R("I'm listening.", null, { again: true })
    if (S.ask) { const x = reply(t, r, S.ask, S); if (x) return x }
    let x = first(t, r, S)
    const weak = !x || (x.do.length && x.do.every(a => a.a === "lookup" || a.a === "search")) || (x.ask && x.ask.k === "yes" && x.ask.yes.do[0] && x.ask.yes.do[0].a === "find")
    if (x && !weak) return x
    // Two things in one sentence
    const both = r.split(/ and then |, then | and also | and /i); if ((!x || (x.ask && x.ask.k === "yes")) && both.length === 2) { const a = first(norm(both[0]), clean(both[0]), S), b = first(norm(both[1]), clean(both[1]), S); if (a && b && a.do.length && b.do.length && !a.ask && !b.ask && a.do.every(STRONG) && b.do.every(STRONG)) return R([a.say, b.say].filter(s => s).join(" "), a.do.concat(b.do), b.card ? { card: b.card } : {}) }
    // Maybe it was misheard
    if (S.heard !== false) for (const g of guesses(t)) {
        const rest = t.split(" ").slice(g[2]).join(" "), u = (g[1] + " " + rest).trim(), y = g[1] === "call" ? (S.phone.linked && S.phone.calls && rest ? ring(rest, S, false) : null) : g[1] === "text" ? (S.phone.linked && S.phone.texts && rest ? text(r.split(" ").slice(g[2]).join(" "), S, false) : null) : first(norm(u), g[1] + " " + r.split(" ").slice(g[2]).join(" "), S)
        if (!y || (y.ask && y.ask.yes && y.ask.yes.do[0] && y.ask.yes.do[0].a === "find") || (y.do.length && !y.do.every(STRONG)) || (!y.do.length && !y.ask) || y.do.some(a => a.a === "url" && /search_query/.test(a.v))) continue
        const risky = y.do.some(a => a.a === "close" || a.a === "win" || a.a === "power" || a.a === "call"); return risky && g[0] < 1 && !y.ask ? confirm("Did you say “" + u + "”?", y) : y
    }
    // One odd word in the middle: "move the douck to the left"
    if (!x && S.heard !== false) { const w = t.split(" "); for (let i = 0; i < w.length; i++) { if (w[i].length < 4 || VOCAB.indexOf(w[i]) >= 0 || COMMON.indexOf(" " + w[i] + " ") >= 0) continue; const c = closest(w[i], VOCAB.map(v => [[v], v]), .74); if (!c) continue; const u = w.slice(); u[i] = c.it; const y = first(u.join(" "), u.join(" "), S); if (y && ((y.do.length && y.do.every(STRONG)) || y.ask) && !(y.ask && y.ask.yes && y.ask.yes.do[0] && y.ask.yes.do[0].a === "find")) return y.do.some(a => a.a === "close" || a.a === "power" || a.a === "call") && !y.ask ? confirm("Did you say “" + u.join(" ") + "”?", y) : y } }
    if (x) return x
    if (S.ask && !S.asked && (S.ask.k === "send" || (S.ask.k === "yes" && !(S.ask.yes.do[0] && S.ask.yes.do[0].a === "search")))) return { say: "Sorry, was that a yes or a no?", do: [], ask: S.ask, chips: S.chips, card: S.card, tried: true }
    if (S.ask && !S.asked && S.ask.k !== "yes" && S.ask.k !== "send" && S.ask.k !== "reply" && S.ask.k !== "back") return Object.assign({}, { say: "Sorry, I didn't get that. " + (S.last || ""), do: [], ask: S.ask, chips: S.chips, card: S.card, tried: true })
    // Just the name of an app
    const a = findApp(t, S, .86); if (a && t.split(" ").length < 4) return R("Opening " + a.it.name + ".", { a: "open", id: a.it.id })
    const p = findPage(t); if (p && t.split(" ").length < 4) return R("Here are the " + p[1] + " settings.", { a: "settings", v: p[0] })
    return R("I'm not sure what to do with that. Should I search the web for “" + r + "”?", null, { ask: { k: "yes", yes: R("Here's what I found.", { a: "search", v: r }) }, chips: ["Search the web", "What can you do?"], lost: true })
}

// ------------------------------------------------------------------ helpers for the parts that need the internet
const SKY = { 0: ["Clear", "sun"], 1: ["Mostly clear", "sun"], 2: ["Partly cloudy", "cloud"], 3: ["Cloudy", "cloud"], 45: ["Foggy", "cloud"], 48: ["Icy fog", "cloud"], 51: ["Light drizzle", "rain"], 53: ["Drizzle", "rain"], 55: ["Heavy drizzle", "rain"], 56: ["Freezing drizzle", "rain"], 57: ["Freezing drizzle", "rain"], 61: ["Light rain", "rain"], 63: ["Rain", "rain"], 65: ["Heavy rain", "rain"], 66: ["Freezing rain", "rain"], 67: ["Freezing rain", "rain"], 71: ["Light snow", "snow"], 73: ["Snow", "snow"], 75: ["Heavy snow", "snow"], 77: ["Snow grains", "snow"], 80: ["Light showers", "rain"], 81: ["Showers", "rain"], 82: ["Heavy showers", "rain"], 85: ["Snow showers", "snow"], 86: ["Heavy snow showers", "snow"], 95: ["Thunderstorms", "storm"], 96: ["Thunderstorms with hail", "storm"], 99: ["Thunderstorms with hail", "storm"] }
function weather(d, place, day, q, F) {
    const c = d.current, y = d.daily, u = F ? "°F" : "°C", n = v => Math.round(v), sky = k => SKY[k] || ["Unclear", "cloud"]
    const rows = y.time.slice(0, 5).map((s, i) => { const p = s.split("-"); return { day: i === 0 ? "Today" : cap(DAYS[new Date(p[0], p[1] - 1, p[2]).getDay()]).slice(0, 3), icon: sky(y.weather_code[i])[1], hi: n(y.temperature_2m_max[i]), lo: n(y.temperature_2m_min[i]), wet: y.precipitation_probability_max[i] || 0 } })
    const i = Math.max(0, Math.min(4, day)), wet = rows[i].wet, when = day <= 0 ? "today" : day === 1 ? "tomorrow" : "on " + cap(DAYS[new Date(y.time[i].split("-")[0], y.time[i].split("-")[1] - 1, y.time[i].split("-")[2]).getDay()]); let say
    if (q === "rain" || q === "snow") { const snow = sky(y.weather_code[i])[1] === "snow"; say = q === "snow" ? (snow ? "Yes, snow is expected " + when + " in " + place + "." : "No snow is expected " + when + " in " + place + ".") : wet >= 50 ? "Probably. There's a " + wet + "% chance of rain or snow " + when + " in " + place + "." : wet >= 20 ? "Maybe. The chance is " + wet + "% " + when + " in " + place + "." : "Probably not. The chance is only " + wet + "% " + when + " in " + place + "." }
    else if (day > 4) say = "I can only see five days ahead."
    else say = day <= 0 ? "It's " + n(c.temperature_2m) + "° and " + sky(c.weather_code)[0].toLowerCase() + " in " + place + ". Today goes up to " + rows[0].hi + "° and down to " + rows[0].lo + "°." : cap(when.replace("on ", "")) + " in " + place + ": " + sky(y.weather_code[i])[0].toLowerCase() + ", up to " + rows[i].hi + "° and down to " + rows[i].lo + "°."
    return { say: say, card: { t: "weather", place: place, now: n(c.temperature_2m) + u, sky: sky(c.weather_code)[0], icon: sky(c.weather_code)[1], rows: rows } }
}
// What to say out loud: no symbols
function spoken(s) { return s.replace(/°F\b/g, " degrees Fahrenheit").replace(/°C\b/g, " degrees Celsius").replace(/°/g, " degrees").replace(/(\d)%/g, "$1 percent").replace(/[“”]/g, "").replace(/\bGB\b/g, "gigabytes").replace(/\bMB\b/g, "megabytes").replace(/\bTB\b/g, "terabytes").replace(/Nesu/g, "Nessoo").replace(/Super\+N/g, "Super and N").replace(/\((\d{3})\) (\d)/g, "$1 $2").replace(/(\d)-(?=\d)/g, "$1 ").replace(/:00 (AM|PM)/g, " $1").replace(/ (AM|PM)\b/g, (m, a) => a === "AM" ? " A.M." : " P.M.").replace(/https?:\S+/g, "").replace(/\s+/g, " ").trim() }
function greet(d, name) { const h = d.getHours(); return (h < 5 ? "Hi" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening") + (name ? ", " + name : "") + "! How can I help?" }
// The first sentence or two of an article, short enough to say out loud
function lived(d, q) { const m = String(d.description || "").match(/\(((?:born |c\. )?\d{3,4}[^()]*)\)/); return m && /\bborn\b|\bdie[ds]?\b|^how old|\blive\b/i.test(q || "") ? d.title + ": " + m[1].replace(/[–-]/, " to ") + "." : "" }
function brief(s, q) { s = s.replace(/\s*\([^()]*(?:\([^()]*\)[^()]*)*\)/g, "").replace(/\s+/g, " ").replace(/ ,/g, ",").trim(); const p = s.match(/[^.!?]+(?:[.!?](?!\s+[A-Z“"]|$)[^.!?]*)*[.!?]?/g) || [s]; let o = p[0].trim()
    // "How tall…" and "when…" want the sentence with the number in it
    const want = /^how (?:tall|high|big|long|deep|large|wide)/i.test(q || "") ? /\d[\d,.]*\s*(?:m|ft|feet|met(?:er|re)s?|km|kilomet\w+|miles?|cm|inches|in)\b/ : /^how (?:old|far|heavy|fast)|^how many/i.test(q || "") ? /\d/ : /^when\b|\bborn\b/i.test(q || "") ? /\b(?:1\d{3}|20\d\d)\b/ : null
    if (want && !want.test(o)) { const k = p.find(x => want.test(x)); if (k) return k.trim() }
    if (p[1] && (o + " " + p[1].trim()).length < 260) o += " " + p[1].trim(); return o.length > 420 ? o.slice(0, o.lastIndexOf(" ", 400)) + "…" : o }
function shop(q) { q = q.toLowerCase().replace(/^(?:the|a|an) /, ""); return ({ word: "libreoffice", excel: "libreoffice", powerpoint: "libreoffice", "microsoft word": "libreoffice", office: "libreoffice", minecraft: "prism launcher", roblox: "sober", photoshop: "gimp", chrome: "chromium", "google chrome": "google chrome", obs: "obs studio" })[q] || q }
