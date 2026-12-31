import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import "../common"
// Printers: the ones around you, their ink, and what's waiting to be printed
ColumnLayout { id: pp; spacing: 14
    property var all: null; property var info: ({}); property var jobs: []; property string open: ""; property string job: ""; property string note: ""; property bool typing: false
    function find() { if (looking) return; looking = true; Sys.run(["nexos-printers", "list"], (c, o) => { looking = false; try { all = JSON.parse(o) } catch (e) { all = all || [] } for (const p of all) look(p.name) }) }
    property bool looking: false; readonly property bool vm: Sys.read("/sys/class/dmi/id/product_name").indexOf("VirtualBox") >= 0
    function look(n) { Sys.run(["nexos-printers", "look", n], (c, o) => { try { const i = Object.assign({}, info); i[n] = JSON.parse(o); info = i } catch (e) {} }) }
    function queue() { Sys.run(["nexos-printers", "jobs"], (c, o) => { try { jobs = JSON.parse(o) } catch (e) {} }) }
    function admin(args, j, then) { job = j; note = ""; Sys.stream(["pkexec", "/usr/libexec/nexos-helper", "printer"].concat(args), t => { const l = t.trim().split("\n").pop(); if (l) pp.note = l }, c => { pp.job = ""; if (c === 126 || c === 127) pp.note = ""; else if (then) then(c); pp.find() }) }
    function add(x) { job = "test"; note = ""; Sys.run(["nexos-printers", "test", x], (c, o) => { job = ""; let r = {}; try { r = JSON.parse(o) } catch (e) {} if (!r.ok) { note = "No printer answered at that address."; return } admin(["add", r.name, r.uri], "add", c => { if (c === 0) { note = ""; typing = false } }) }) }
    Component.onCompleted: { find(); queue() }
    Timer { interval: 3000; repeat: true; running: pp.visible; onTriggered: pp.queue() } Timer { interval: 25000; repeat: true; running: pp.visible; onTriggered: pp.find() }
    Card {
        Row_ { visible: pp.all === null; last: true; text: "Looking for printers…"; Spinner { width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } }
        Row_ { visible: pp.all !== null && !pp.all.length; last: true; text: "No printer found"; sub: pp.vm ? "Turn it on. Then set Devices › Network › Network Settings › “Attached to” in VirtualBox to Bridged Adapter, so Nexos can see your home network. For a cable, tick the printer under Devices › USB." : "Turn it on and connect it to the same Wi-Fi as this computer, or plug it in. It shows up here by itself."; Btn { text: "Look again"; enabled: !pp.looking; onClicked: pp.find() } }
        Repeater { model: pp.all || []
            ColumnLayout { id: p; required property var modelData; required property int index; readonly property var i: pp.info[modelData.name] || null; readonly property bool on: pp.open === modelData.name; Layout.fillWidth: true; spacing: 0
                Item { Layout.fillWidth: true; Layout.preferredHeight: 62
                    AppIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; icon: "nexos-print"; width: 38; height: 38 }
                    Column { x: 64; width: parent.width - 64 - inks.width - 60; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                        Row { width: parent.width; spacing: 8; Txt { width: Math.min(implicitWidth, parent.width - (df.visible ? df.width + 8 : 0)); text: p.modelData.info; font.weight: Font.DemiBold } Rectangle { id: df; visible: p.modelData.default; width: dt.implicitWidth + 14; height: 17; radius: 8.5; color: Qt.alpha(Theme.accent, .16); Txt { id: dt; anchors.centerIn: parent; text: "Usual printer"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.accent } } }
                        Row { spacing: 6; width: parent.width; Rectangle { width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter; color: !p.i ? Theme.sub : p.i.trouble && !/low/.test(p.i.trouble) ? Theme.bad : p.i.trouble ? "#EF9A1D" : "#22B573" } Txt { width: parent.width - 14; color: Theme.sub; font.pixelSize: 12; text: (p.i ? p.i.state : "Asking it how it is…") + (p.modelData.place ? ", " + p.modelData.place : "") } } }
                    Row { id: inks; anchors.right: parent.right; anchors.rightMargin: 44; anchors.verticalCenter: parent.verticalCenter; spacing: 5; Repeater { model: p.i ? p.i.ink : []; Rectangle { required property var modelData; width: 9; height: 32; radius: 4.5; color: Theme.dark ? "#22FFFFFF" : "#14000000"; clip: true; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(9, parent.height * parent.modelData.level / 100); radius: 4.5; color: parent.modelData.color; border.width: Theme.dark ? 1 : 0; border.color: "#33FFFFFF" } } } }
                    Sym { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; name: "chevron-down"; s: 13; color: Theme.sub; rotation: p.on ? 180 : 0; Behavior on rotation { NumberAnimation { duration: Theme.t(160) } } }
                    MouseArea { anchors.fill: parent; onClicked: pp.open = p.on ? "" : p.modelData.name } }
                ColumnLayout { visible: p.on; Layout.fillWidth: true; Layout.leftMargin: 64; Layout.rightMargin: 16; Layout.bottomMargin: 14; spacing: 10
                    Flow { visible: !!p.i && p.i.ink.length > 0; Layout.fillWidth: true; spacing: 14; Repeater { model: p.i ? p.i.ink : []; Row { required property var modelData; spacing: 6; Rectangle { width: 10; height: 10; radius: 5; color: modelData.color; anchors.verticalCenter: parent.verticalCenter } Txt { text: modelData.name + " " + modelData.level + "%"; font.pixelSize: 12 } } } }
                    Txt { visible: p.modelData.model !== ""; text: p.modelData.model + (p.modelData.usb ? ", on a cable" : ", on the network"); color: Theme.sub; font.pixelSize: 12 }
                    Flow { Layout.fillWidth: true; spacing: 8
                        Btn { visible: !p.modelData.default; text: "Make it the usual one"; onClicked: Sys.run(["lpoptions", "-d", p.modelData.name], () => pp.find()) }
                        Btn { text: "Print a test page"; onClicked: Sys.run(["nexos-printers", "print", p.modelData.name, "/usr/share/nexos/test-page.pdf", JSON.stringify({ title: "Test page" })], () => pp.queue()) }
                        Btn { visible: !!p.i && p.i.paused; text: "Go on printing"; onClicked: pp.admin(["resume", p.modelData.name], "resume") }
                        Btn { visible: !!p.i && !!p.i.web; text: "Its own settings"; icon: "globe"; onClicked: Sys.spawn(["xdg-open", p.i.web]) }
                        Btn { visible: p.modelData.added; text: "Remove"; onClicked: pp.admin(["remove", p.modelData.name], "remove") } } }
                Rectangle { visible: p.index < pp.all.length - 1; Layout.fillWidth: true; Layout.leftMargin: 14; Layout.preferredHeight: 1; color: Theme.line } } } }
    Txt { visible: pp.jobs.length > 0; Layout.leftMargin: 4; Layout.bottomMargin: -8; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12; text: "Waiting to be printed" }
    Card { visible: pp.jobs.length > 0; Repeater { model: pp.jobs; Row_ { required property var modelData; required property int index; last: index === pp.jobs.length - 1; text: modelData.title || "Document"; sub: (modelData.trouble || modelData.state) + ", " + modelData.printer.replace(/_/g, " "); Btn { text: "Cancel"; onClicked: Sys.run(["cancel", String(modelData.id)], () => pp.queue()) } } } }
    Txt { Layout.leftMargin: 4; Layout.bottomMargin: -8; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12; text: "Is yours missing?" }
    Card {
        Row_ { text: "Add it by its address"; sub: pp.typing ? "" : "For printers in another part of the network"; Btn { visible: !pp.typing; text: "Type it…"; onClicked: { pp.typing = true; af.forceActiveFocus() } } Field { id: af; visible: pp.typing; implicitWidth: 170; placeholderText: "192.168.1.20"; onAccepted: ab.clicked() } Btn { id: ab; visible: pp.typing; primary: true; text: pp.job === "test" || pp.job === "add" ? "Adding…" : "Add"; enabled: !pp.job && af.text.trim() !== ""; onClicked: pp.add(af.text) } }
        Row_ { text: "It's an older one"; last: true; sub: "Printers from before about 2012 need a driver. Plug yours in and turn it on first."; Spinner { visible: pp.job === "old"; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } Btn { text: pp.job === "old" ? "Looking…" : "Find it"; enabled: !pp.job; onClicked: pp.admin(["old"], "old") } } }
    Txt { visible: pp.note !== ""; Layout.fillWidth: true; Layout.leftMargin: 4; text: pp.note; wrapMode: Text.WordWrap; elide: Text.ElideNone }
    Txt { Layout.fillWidth: true; Layout.leftMargin: 4; color: Theme.sub; font.pixelSize: 12; wrapMode: Text.WordWrap; elide: Text.ElideNone; text: "To print something, right-click it in Files and pick Print, or press Ctrl+P in an app." }
}
