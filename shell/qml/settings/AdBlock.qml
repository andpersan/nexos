import QtQuick
import QtQuick.Layouts
import "../common"
// Blocks ad and tracking sites for the whole computer
ColumnLayout { id: ab; Layout.fillWidth: true; spacing: 10
    property var st: ({ on: false, kinds: ["ads"], allow: [], n: 0, at: 0 }); property string busy: ""; property string err: ""
    function look() { Sys.run(["/usr/libexec/nexos-adblock", "state"], (c, o) => { try { ab.st = JSON.parse(o) } catch (e) {} }) }
    function go(what, args) { busy = what; err = ""; Sys.run(["pkexec", "/usr/libexec/nexos-helper", "adblock"].concat(args), (c, o) => { ab.busy = ""; if (c) ab.err = c === 126 ? "" : c === 127 ? "Nexos couldn't ask for your password. Sign out and in again, then try once more." : o.trim().split("\n")[0] || "That didn't work."; ab.look() }) }
    function kinds(k, v) { const l = st.kinds.filter(x => x !== k && x !== "ads"); if (v) l.push(k); return l }
    readonly property var extra: [["adult", "Adult sites"], ["gambling", "Gambling"], ["social", "Social media"]]
    Component.onCompleted: look()
    Card {
        Row_ { icon: "shield"; tint: ab.st.on ? "#7A5CF5" : "#8A93A5"; text: "Block ads and trackers"; last: !ab.st.on; sub: ab.busy === "on" ? "Getting the lists…" : ab.st.on ? "In every app. " + Number(ab.st.n).toLocaleString(Qt.locale("en_US"), "f", 0) + " sites are blocked, and the list is renewed every week." : "In every app on this computer, also in Android apps"
            Spinner { visible: ab.busy !== ""; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } Toggle { on: ab.st.on; enabled: !ab.busy; onToggled: v => ab.go(v ? "on" : "off", v ? ["on"].concat(ab.st.kinds.filter(k => k !== "ads")) : ["off"]) } }
        Row_ { visible: ab.st.on; text: "Also block"; Repeater { model: ab.extra; Btn { required property var modelData; readonly property bool on: ab.st.kinds.indexOf(modelData[0]) >= 0; text: modelData[1]; primary: on; enabled: !ab.busy; onClicked: ab.go("on", ["on"].concat(ab.kinds(modelData[0], !on))) } } }
        Row_ { visible: ab.st.on; text: "Is a site broken?"; sub: "Type it here, and it works again"; Field { id: al; width: 210; placeholderText: "example.com"; enabled: !ab.busy; onAccepted: ok.clicked() } Btn { id: ok; text: "Allow"; enabled: al.text.indexOf(".") > 0 && !ab.busy; onClicked: { ab.go("allow", ["allow", al.text.trim()]); al.text = "" } } }
        Repeater { model: ab.st.on ? ab.st.allow : []; Row_ { required property string modelData; text: modelData; sub: "Always works"; Btn { flat: true; icon: "trash"; enabled: !ab.busy; onClicked: ab.go("allow", ["deny", modelData]) } } }
        Row_ { visible: ab.st.on; last: true; text: "Ads in videos and inside pages"; sub: "Those come from the site itself. In Firefox, uBlock Origin removes them, too"; Btn { text: "Get it"; onClicked: Sys.spawn(["xdg-open", "https://addons.mozilla.org/firefox/addon/ublock-origin/"]) } } }
    Txt { visible: ab.err !== ""; Layout.fillWidth: true; Layout.leftMargin: 4; text: ab.err; color: Theme.bad; wrapMode: Text.WordWrap; elide: Text.ElideNone }
}
