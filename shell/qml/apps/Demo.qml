import QtQuick
import "../common"
// A window that only opens and closes, to see the window effects
AppWindow { id: w; compact: true; width: 560; height: 380; minimumWidth: width; maximumWidth: width; minimumHeight: height; maximumHeight: height; title: "Hello"
    Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Vertical; GradientStop { position: 0; color: "#7A5CF5" } GradientStop { position: 1; color: "#2F9DF6" } } }
    Grid { x: 40; y: 70; columns: 3; spacing: 18; Repeater { model: ["#5AD1C8", "#FFB02E", "#FF8F78", "#38C98A", "#E44C8A", "#FFFFFF"]; Rectangle { required property string modelData; width: 148; height: 116; radius: 18; color: modelData } } }
    Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 336; text: "Hello, and goodbye!"; color: "#FFFFFF"; font.pixelSize: 16; font.weight: Font.DemiBold }
    Timer { running: true; interval: 1300 + 1500 / Math.max(.4, Config.animSpeed || 1); onTriggered: w.close() } }
