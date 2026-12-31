import QtQuick
import QtQuick.Layouts
import "../common"
// How windows open and close, with a small moving picture of every effect
Scroll { id: mo; pad: 24
    property string what: "animClose"
    readonly property string cur: Config[what] || "pop"
    readonly property var list: [["pop", "Pop"], ["zoom", "Zoom"], ["fade", "Fade"], ["fire", what === "animClose" ? "Burn away" : "Sparks"], ["none", "None"], ["random", "Surprise me"],
        ["flames", "Flames"], ["incinerate", "Burning paper"], ["glass", "Broken glass"], ["portal", "Portal"], ["tv", "Old TV"], ["tv-glitch", "Broken TV"], ["glitch", "Glitch"], ["code", "Falling code"], ["melt", "Melt"], ["dust", "Dust"], ["claws", "Claws"], ["levelup", "Level up"], ["blastoff", "Blast off"], ["beam", "Beam"], ["hexagon", "Hexagons"], ["wisps", "Fireflies"], ["aura", "Aura"], ["colors", "Colors"], ["pixels", "Pixels"], ["wheel", "Wheel"]]
    component Head: Txt { Layout.leftMargin: 4; Layout.bottomMargin: -8; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12 }
    component Sw: Row_ { id: sw; property string key; Toggle { on: Config[sw.key] === true; onToggled: v => Config.set(sw.key, v) } }
    ColumnLayout { width: parent.width; spacing: 16
        RowLayout { Layout.fillWidth: true; spacing: 10
            Rectangle { Layout.preferredWidth: 306; height: 34; radius: 9; color: Theme.hover; Row { x: 3; y: 3; Repeater { model: [["animOpen", "Opening a window"], ["animClose", "Closing a window"]]; Rectangle { required property var modelData; width: 150; height: 28; radius: 7; color: mo.what === modelData[0] ? Theme.card : "transparent"; Txt { anchors.centerIn: parent; text: parent.modelData[1]; font.weight: mo.what === parent.modelData[0] ? Font.DemiBold : Font.Medium } MouseArea { anchors.fill: parent; onClicked: mo.what = parent.modelData[0] } } } } }
            Item { Layout.fillWidth: true } Btn { icon: "play"; text: "Try it"; onClicked: Sys.spawn(["nexos", "demo"]) } }
        Grid { id: g; Layout.fillWidth: true; columns: Math.max(3, Math.floor((width + 12) / 146)); spacing: 12; readonly property real cw: Math.floor((width - (columns - 1) * spacing) / columns)
            Repeater { model: mo.list
                Item { id: t; required property var modelData; readonly property bool on: mo.cur === modelData[0]; width: g.cw; height: Math.round(g.cw * .66) + 26
                    Rectangle { width: parent.width; height: parent.height - 26; radius: 12; color: "transparent"; border.width: t.on ? 3 : 1; border.color: t.on ? Theme.accent : Theme.line
                        Item { id: pic; anchors.fill: parent; anchors.margins: t.on ? 5 : 1; clip: true
                            readonly property int rest: ({ portal: 5, "tv-glitch": 8, glitch: 9, code: 6, dust: 6, hexagon: 7, melt: 3, levelup: 6, pixels: 6, wheel: 6, claws: 3, beam: 3, aura: 4, colors: 9, blastoff: 1, incinerate: 4, glass: 4, tv: 3, zoom: 4, fade: 5, fire: 6 })[t.modelData[0]] || 2; property int f: rest; readonly property bool rev: mo.what === "animOpen"
                            Image { visible: t.modelData[0] !== "random"; y: -pic.height * .04; height: pic.height * 1.08; width: height * 148 * 14 / 98; x: -Math.max(0, Math.min(13, pic.rev ? 13 - pic.f : pic.f)) * width / 14 - (width / 14 - pic.width) / 2; source: t.modelData[0] === "random" ? "" : "file:///usr/share/nexos/effects/previews/" + t.modelData[0] + ".jpg"; asynchronous: true; mipmap: true }
                            Rectangle { visible: t.modelData[0] === "random"; anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#7A5CF5" } GradientStop { position: 1; color: "#E44C8A" } } Sym { anchors.centerIn: parent; name: "shuffle"; s: 30; color: "#FFFFFF" } }
                            // it plays while the pointer is on it
                            Timer { interval: 75; repeat: true; running: tm.containsMouse && !Theme.still; onTriggered: pic.f = (pic.f + 1) % 20; onRunningChanged: if (!running) pic.f = pic.rev ? 13 - pic.rest : pic.rest } } }
                    onOnChanged: pic.f = pic.rev ? 13 - pic.rest : pic.rest; Connections { target: mo; function onWhatChanged() { pic.f = pic.rev ? 13 - pic.rest : pic.rest } }
                    Txt { width: parent.width; height: 24; anchors.bottom: parent.bottom; horizontalAlignment: Text.AlignHCenter; text: t.modelData[1]; font.weight: t.on ? Font.DemiBold : Font.Medium; color: t.on ? Theme.text : Theme.sub }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: Config.set(mo.what, t.modelData[0]) } Accessible.name: modelData[1] } } }
        Txt { Layout.fillWidth: true; Layout.leftMargin: 4; color: Theme.sub; font.pixelSize: 12; wrapMode: Text.WordWrap; elide: Text.ElideNone; text: "Point at one to see it move. From Flames on, they're from Burn My Windows by Simon Schneegans, Justin Garza and others." + (Config.lite ? " Without 3D graphics they can look choppy." : "") }
        Card { Row_ { text: "Minimizing"; Picker { options: [["genie", "Genie"], ["zoom", "Shrink"], ["none", "None"]]; value: Config.animMinimize; onPicked: v => Config.set("animMinimize", v) } }
            Row_ { text: "Speed"; sub: Config.animSpeed < .8 ? "Slow and showy" : Config.animSpeed > 1.3 ? "Quick" : "Normal"; Slide { width: 220; value: (Config.animSpeed - .4) / 1.8; onMoved: v => Config.set("animSpeed", Math.round((.4 + v * 1.8) * 20) / 20) } }
            Sw { text: "Wobbly windows"; sub: Config.lite ? "Needs 3D graphics, so it's off on this computer" : "Windows bend like jelly when you drag them"; key: "wobbly"; last: true } }
        Card { Sw { text: "Startup animation"; key: "startupAnimation" } Sw { text: "Startup sound"; key: "startupSound" } Row_ { text: "See it again"; last: true; Btn { text: "Play"; icon: "play"; onClicked: Sys.spawn(["nexos", "msg", "intro"]) } } }
        Card { Sw { text: "Reduce motion"; sub: "Turns almost every animation off"; key: "reduceMotion"; last: true } } }
}
