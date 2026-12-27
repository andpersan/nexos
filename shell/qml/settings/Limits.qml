import QtQuick
import QtQuick.Layouts
import Nexos.Native
import "../common"
// One child: today, and the rules
ColumnLayout {
    id: l; required property var kid; required property var page; Layout.fillWidth: true; spacing: 8
    property var r: Object.assign({ on: true, day: 120, weekend: 180, from: 7, to: 21 }, kid.rules); property bool dirty: false; property string note: ""
    readonly property var t: kid.time && kid.time.day === page.key(new Date()) ? kid.time : null; readonly property int allowed: new Date().getDay() % 6 ? r.day : r.weekend; readonly property var apps: kid.time && kid.time.apps ? kid.time.apps[page.key(new Date())] || [] : []
    function set(k, x) { const o = Object.assign({}, r); o[k] = x; r = o; dirty = true; note = "" }
    readonly property var mins: [[0, "No limit"], [30, "30 minutes"], [45, "45 minutes"], [60, "1 hour"], [90, "1½ hours"], [120, "2 hours"], [150, "2½ hours"], [180, "3 hours"], [240, "4 hours"], [300, "5 hours"], [360, "6 hours"], [480, "8 hours"]]
    function hours(a, b) { const o = []; for (let h = a; h <= b; h++) o.push([h, Config.clock24 ? h + ":00" : h % 24 === 0 ? "Midnight" : (h + 11) % 12 + 1 + (h < 12 ? " AM" : " PM")]); return o }
    Txt { Layout.leftMargin: 4; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12; text: l.kid.name }
    Card { Row_ { text: "Today"; sub: l.t ? l.page.span(l.t.used) + (l.r.on && l.allowed ? " of " + l.page.span(l.allowed * 60) : "") + (l.apps.length ? ". Most of it: " + l.apps.slice(0, 3).map(a => a.name + " (" + l.page.span(a.sec) + ")").join(", ") : "") : "Not here yet today"; Btn { text: "+ 30 minutes"; onClicked: Sys.run(["pkexec", "/usr/libexec/nexos-helper", "time-more", l.kid.user, "30"], c => l.note = c ? "That didn't work." : l.kid.name + " has 30 more minutes today.") } }
        Row_ { text: "Limits"; last: !l.r.on; Toggle { on: l.r.on === true; onToggled: x => l.set("on", x) } }
        Row_ { visible: l.r.on; text: "Monday to Friday"; Picker { options: l.mins; value: l.r.day; onPicked: x => l.set("day", x) } } Row_ { visible: l.r.on; text: "Weekend"; Picker { options: l.mins; value: l.r.weekend; onPicked: x => l.set("weekend", x) } }
        Row_ { visible: l.r.on; text: "Only between"; last: true; Picker { width: 110; options: l.hours(0, 12); value: l.r.from; onPicked: x => l.set("from", x) } Txt { height: 30; text: "and" } Picker { width: 110; options: l.hours(13, 24); value: l.r.to; onPicked: x => l.set("to", x) } } }
    Row { visible: l.dirty || l.note !== ""; Layout.leftMargin: 4; spacing: 10; Btn { visible: l.dirty; primary: true; text: "Save"; onClicked: Sys.run(["pkexec", "/usr/libexec/nexos-helper", "limits", l.kid.user], c => { if (!c) l.dirty = false; l.note = c ? "That didn't work. An administrator's password is needed." : "Saved." }, JSON.stringify(l.r) + "\n") } Txt { height: 30; text: l.note; color: Theme.sub; font.pixelSize: 12 } }
}
