import QtQuick
// A round picture with somebody's initials, always the same color for the same name
Rectangle {
    id: f; property string who; property int s: 40; property string look: ""; property string tone: ""
    width: s; height: s; radius: s / 2
    color: { if (tone) return tone; let h = 7; for (const c of who) h = (h * 31 + c.charCodeAt(0)) % 9973; return ["#4287F5", "#22AE86", "#8A68F2", "#EE6F5A", "#E8992F", "#EA5F98", "#2FA3C6"][h % 7] }
    readonly property string letters: who.replace(/[^A-Za-z\u00c0-\u024f ]/g, "").split(" ").filter(x => x).slice(0, 2).map(x => x[0].toUpperCase()).join("")
    Text { visible: f.look !== ""; anchors.centerIn: parent; text: Theme.emo(f.look); font.family: "Noto Color Emoji"; font.pixelSize: f.s * .56 }
    Txt { visible: f.letters !== "" && !f.look; anchors.centerIn: parent; text: f.letters; color: "#FFFFFF"; font.weight: Font.DemiBold; font.pixelSize: f.s * .38 }
    Sym { visible: f.letters === "" && !f.look; anchors.centerIn: parent; name: "user"; s: f.s * .5; color: "#FFFFFF" }
}
