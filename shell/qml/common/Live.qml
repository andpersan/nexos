import QtQuick
import Nexos.Native
// Shows something that takes a while in the pill at the top:  Live { key: "backup"; on: working; icon: "backup"; title: "Backing up"; p: 0.4 }
QtObject {
    id: l
    property string key: "work"; property bool on: false; property string icon: "download"; property string img: ""; property string title: ""; property string sub: ""; property real p: -1; property string app: ""; property string tone: ""
    onOnChanged: later.running ? again = true : send(); onPChanged: if (on) later.running ? again = true : send(); onTitleChanged: if (on) later.running ? again = true : send()
    property bool again: false; property bool was: false
    readonly property Timer later: Timer { interval: 1000; onTriggered: if (l.again) { l.again = false; l.send() } } readonly property Timer alive: Timer { interval: 20000; repeat: true; running: l.on; onTriggered: l.send() }
    function send() { if (!on && !was) return; was = on; later.restart(); Sys.run(["nexos", "msg", "live\n" + key + (on ? "\n" + JSON.stringify(Object.assign({ icon: icon, img: img, title: title, sub: sub, app: app, keep: 60 }, p >= 0 ? { p: Math.round(p * 100) / 100 } : {}, tone ? { tone: tone } : {})) : "")]) }
    Component.onDestruction: if (on) Sys.spawn(["nexos", "msg", "live\n" + key])
}
