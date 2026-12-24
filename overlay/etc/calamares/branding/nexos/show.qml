import QtQuick
import calamares.slideshow 1.0
Presentation {
    id: p
    Image { anchors.fill: p; z: -1; source: "wall.jpg"; fillMode: Image.PreserveAspectCrop }
    Timer { interval: 9000; running: true; repeat: true; onTriggered: p.goToNextSlide() }
    component Card: Slide { id: s; property string head; property string body
        Rectangle { anchors.centerIn: parent; width: 440; height: 210; radius: 22; color: "#EBFFFFFF"
            Image { source: "logo.png"; width: 60; height: 60; x: 190; y: 22; smooth: true; mipmap: true }
            Text { y: 94; width: 440; horizontalAlignment: Text.AlignHCenter; text: s.head; font.family: "Inter"; font.pixelSize: 21; font.weight: Font.Bold; color: "#1C2028" }
            Text { y: 128; x: 30; width: 380; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: s.body; font.family: "Inter"; font.pixelSize: 14; lineHeight: 1.25; color: "#5B6275" } } }
    Card { head: "Installing Nexos"; body: "This takes a few minutes. You can keep using the live desktop while you wait." }
    Card { head: "Search does it all"; body: "Press Super and Space to find apps and files, do sums or search the web." }
    Card { head: "Bring your Android apps"; body: "Open Settings, then Android Apps. After one download, they run in normal windows." }
    Card { head: "Thousands of apps"; body: "Steam, Discord, Minecraft and many more are in the Store." }
    function onActivate() {} function onLeave() {}
}
