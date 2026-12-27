import QtQuick
import Nexos.Native
// Screen time: which app is in front, for how long. It stays on this computer, in ~/.local/share/nexos/usage.
QtObject {
    id: u
    required property var shell
    readonly property bool on: Config.usage !== false && !Sys.live
    readonly property string dir: Sys.home + "/.local/share/nexos/usage"
    property string day: ""; property var d: null; property real was: 0; property bool dirty: false
    function key(t) { return Qt.formatDate(t, "yyyy-MM-dd") }
    function begin(k) { save(); day = k; try { d = JSON.parse(Sys.read(dir + "/" + k + ".json")) } catch (e) { d = null } if (!d || !d.apps) d = { apps: {}, last: {}, names: {}, hours: Array(24).fill(0) } }
    function save() { if (dirty && d && day) Sys.write(dir + "/" + day + ".json", JSON.stringify(d)); dirty = false }
    readonly property Timer beat: Timer { interval: 10000; repeat: true; running: u.on; onTriggered: u.count() } onOnChanged: { if (!on) save(); was = 0 }
    function count() {
        const t = new Date(), n = t.getTime(), secs = was ? Math.min(20, (n - was) / 1000) : 0; was = n   // more than that means the computer slept
        if (key(t) !== day) begin(key(t)); if (!secs || shell.nesu.locked || shell.saving) return
        const w = shell.win; if (!w || !w.appId) return
        const id = Apps.idForWindow(w.appId) || w.appId; d.apps[id] = Math.round((d.apps[id] || 0) + secs); d.last[id] = Math.round(n / 1000); d.names[id] = Apps.get(id).name || w.title || w.appId; d.hours[t.getHours()] = Math.round(d.hours[t.getHours()] + secs); dirty = true
        if (++beats % 6 === 0) save() }
    property int beats: 0
    readonly property Timer old: Timer { interval: 60000; running: u.on; onTriggered: Sys.run(["find", u.dir, "-name", "*.json", "-mtime", "+400", "-delete"]) }
    Component.onDestruction: save()
}
