import QtQuick
import Nexos.Native
import "../common"
// Pictures and videos with the webcam, with effects
AppWindow {
    id: w; width: 860; height: 660; minimumWidth: 560; minimumHeight: 460; title: "Camera"; back: "#101218"
    readonly property string dir: Sys.home + "/Pictures/Camera"
    property string mode: "photo"; property int count: 0; property var shots: []; property string note: ""; property int since: 0
    readonly property var names: ({ none: "Normal", mono: "Black and white", sepia: "Old photo", cool: "Cool", vivid: "Vivid", comic: "Comic", heat: "Heat", dream: "Dream", fisheye: "Big nose", swirl: "Swirl", twins: "Twins", blocks: "Blocks" })
    function scan() { shots = Sys.files(dir, ["*.jpg", "*.mp4"]).slice().sort((a, b) => a.path < b.path ? 1 : -1).slice(0, 12) }
    function stamp() { return Sys.fmt(new Date(), "yyyy-MM-dd 'at' HH.mm.ss") }
    function say(t) { note = t; nt.restart() }
    Timer { id: nt; interval: 3500; onTriggered: w.note = "" }
    Component.onCompleted: { scan(); if (Args[0] === "video") mode = "video" }
    Connections { target: Sys; function onMessage(t) { if (t === "photo") w.shoot() } }
    property bool saving: false
    function shoot() { if (count) { tick.stop(); count = 0; return } if (cam.filming) { if (!saving) { saving = true; cam.endFilm() } return } if (!cam.live) return; cam.wall = false; if (Config.camTimer !== false && mode === "photo") { count = 3; Sys.sound("volume"); tick.start() } else now() }
    Timer { id: tick; interval: 1000; repeat: true; onTriggered: { if (--w.count <= 0) { stop(); w.now() } else Sys.sound("volume") } }
    function now() { if (mode === "video") { if (!cam.film(dir + "/Video " + stamp() + ".mp4", Config.camSound !== false)) say("That didn't work."); since = 0; return } flash.fire(); Sys.sound("screenshot"); if (cam.snap(dir + "/Photo " + stamp() + ".jpg")) scan(); else say("The picture couldn't be saved.") }
    Webcam { id: cam; x: 0; y: 0; width: parent.width; height: parent.height - 150; mirrored: Config.camMirror !== false; onFilmed: (p, ok) => { w.saving = false; if (ok) { w.scan(); w.say("Saved in Pictures › Camera") } else w.say("The video couldn't be saved.") }
        MouseArea { anchors.fill: parent; onPressed: if (!cam.wall) w.startSystemMove(); onClicked: e => { if (!cam.wall) return; const i = Math.floor(e.y / (height / 3)) * 4 + Math.floor(e.x / (width / 4)); cam.effect = cam.effects()[i]; cam.wall = false } }
        Repeater { model: cam.wall ? cam.effects() : []; Rectangle { required property string modelData; required property int index; x: index % 4 * cam.width / 4 + 8; y: (Math.floor(index / 4) + 1) * cam.height / 3 - 30; height: 22; width: et.implicitWidth + 16; radius: 11; color: cam.effect === modelData ? Theme.accent : "#99000000"; Txt { id: et; anchors.centerIn: parent; text: w.names[parent.modelData]; color: "#FFFFFF"; font.pixelSize: 11; font.weight: Font.DemiBold } } }
        Column { visible: !cam.live; anchors.centerIn: parent; spacing: 12; width: Math.min(430, parent.width - 60)
            Sym { anchors.horizontalCenter: parent.horizontalCenter; name: "camera"; s: 58; color: "#5B6478" } Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 19; font.weight: Font.Bold; color: "#FFFFFF"; text: !cam.devices.length ? "No camera found" : cam.error === "busy" ? "Another app is using the camera" : cam.error ? "The camera isn't answering" : "Starting the camera…" }
            Txt { visible: !cam.devices.length || !!cam.error; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 5; lineHeight: 1.25; color: "#9AA3B8"; text: cam.error === "busy" ? "Close that app, then try again." : cam.devices.length ? "Unplug it and plug it back in, then try again." : vm ? "In VirtualBox, open the Devices menu at the top, choose Webcams, and tick yours. Your computer may ask whether VirtualBox can use it." : "Plug one in and it shows up here."; readonly property bool vm: Sys.read("/sys/class/dmi/id/product_name").indexOf("VirtualBox") >= 0 }
            Btn { visible: !cam.devices.length || !!cam.error; anchors.horizontalCenter: parent.horizontalCenter; text: "Try again"; onClicked: { const d = cam.device; cam.device = ""; cam.refresh(); if (d) cam.device = d } } }
        Timer { interval: 2000; repeat: true; running: !cam.live && !cam.error; onTriggered: cam.refresh() }
        Txt { visible: w.count > 0; anchors.centerIn: parent; text: w.count; font.pixelSize: 190; font.weight: Font.Bold; color: "#E6FFFFFF"; style: Text.Outline; styleColor: "#30000000" }
        Rectangle { visible: cam.filming && !w.saving; anchors.horizontalCenter: parent.horizontalCenter; y: 14; width: rt.implicitWidth + 40; height: 28; radius: 14; color: "#CCEB4D4B"; Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 5; color: "#FFFFFF" } Txt { id: rt; x: 28; height: parent.height; text: Math.floor(w.since / 60) + ":" + ("0" + w.since % 60).slice(-2); color: "#FFFFFF"; font.weight: Font.DemiBold } Timer { interval: 1000; repeat: true; running: cam.filming; onTriggered: w.since++ } }
        Rectangle { id: flash; anchors.fill: parent; color: "#FFFFFF"; opacity: 0; function fire() { fa.restart() } NumberAnimation { id: fa; target: flash; property: "opacity"; from: .95; to: 0; duration: 420; easing.type: Easing.OutQuad } } }
    // ---- pictures taken
    ListView { id: strip; x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; width: parent.width - 24; height: 54; orientation: ListView.Horizontal; spacing: 6; clip: true; model: w.shots
        delegate: Item { id: s; required property var modelData; readonly property bool film: /mp4$/.test(modelData.path); width: 78; height: 54; Rectangle { visible: s.film; anchors.fill: parent; radius: 8; color: "#2A2F3D"; Sym { anchors.centerIn: parent; name: "play"; s: 20; color: "#FFFFFF" } } Pic { visible: !s.film; anchors.fill: parent; radius: 8; source: s.film ? "" : s.modelData.path } MouseArea { anchors.fill: parent; onClicked: Sys.spawn(["xdg-open", s.modelData.path]) } } }
    // ---- the controls
    Item { y: cam.height; width: parent.width; height: 88
        Row { x: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            component D: Rectangle { id: d; property string icon; property string label; property bool on: false; signal hit(); width: 38; height: 38; radius: 19; color: on ? Theme.accent : dm.containsMouse ? "#3A4152" : "#262B38"; Sym { visible: !!d.icon; anchors.centerIn: parent; name: d.icon; s: 19; color: "#FFFFFF" } Txt { visible: !!d.label; anchors.centerIn: parent; text: d.label; color: "#FFFFFF"; font.pixelSize: 12; font.weight: Font.Bold } MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: d.hit() } }
            Rectangle { width: 150; height: 38; radius: 19; color: "#262B38"; Row { x: 3; y: 3; Repeater { model: [["photo", "Photo"], ["video", "Video"]]; Rectangle { required property var modelData; width: 72; height: 32; radius: 16; color: w.mode === modelData[0] ? "#4A5266" : "transparent"; Txt { anchors.centerIn: parent; text: parent.modelData[1]; color: "#FFFFFF"; font.weight: Font.DemiBold; font.pixelSize: 12 } MouseArea { anchors.fill: parent; enabled: !cam.filming; onClicked: w.mode = parent.modelData[0] } } } } }
            D { visible: w.mode === "photo"; label: "3s"; on: Config.camTimer !== false; onHit: Config.set("camTimer", !on) } D { visible: w.mode === "video"; icon: on ? "mic" : "volume-mute"; on: Config.camSound !== false; onHit: Config.set("camSound", !on) } }
        Rectangle { anchors.centerIn: parent; width: 66; height: 66; radius: 33; color: "transparent"; border.width: 4; border.color: cam.live ? "#FFFFFF" : "#596074"; Rectangle { anchors.centerIn: parent; width: cam.filming && !w.saving ? 26 : 50; height: width; radius: cam.filming && !w.saving ? 7 : 25; opacity: w.saving ? .5 : 1; color: !cam.live ? "#596074" : w.mode === "video" ? "#EB4D4B" : "#FFFFFF"; Behavior on width { NumberAnimation { duration: 140 } } } MouseArea { anchors.fill: parent; onClicked: w.shoot() } }
        Row { anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 8; layoutDirection: Qt.RightToLeft
            D { icon: "mirror"; on: Config.camMirror !== false; onHit: Config.set("camMirror", !on) } D { icon: "sparkle"; on: cam.wall || cam.effect !== "none"; onHit: { if (cam.effect !== "none" && !cam.wall) cam.effect = "none"; else cam.wall = !cam.wall } }
            Picker { visible: cam.devices.length > 1; anchors.verticalCenter: parent.verticalCenter; width: 150; options: cam.devices.map(d => [d.path, d.name]); value: cam.device; onPicked: v => cam.device = v } } }
    Rectangle { visible: w.note !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: cam.height - 50; width: nx.implicitWidth + 34; height: 36; radius: 18; color: "#D9262B36"; Txt { id: nx; anchors.centerIn: parent; text: w.note; color: "#FFFFFF"; font.weight: Font.Medium } }
    Shortcut { sequences: ["Space", "Return"]; onActivated: w.shoot() }
}
