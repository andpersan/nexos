import QtQuick
import "../common"
AppWindow {
    id: w; compact: true; width: 264; height: 412; minimumWidth: width; maximumWidth: width; minimumHeight: height; maximumHeight: height; title: "Calculator"; back: Theme.dark ? "#1B1E26" : "#EDEFF4"
    property string ex: ""; property string cur: "0"; property bool fresh: true
    function show(n) { if (!isFinite(n)) return "Not a number"; const r = Number(n.toPrecision(12)); const s = String(r); return s.length > 13 ? r.toExponential(6) : s }
    function ev() { const e = (ex + cur).replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-"); if (!/^[\d.+\-*\/ e()]+$/.test(e)) return NaN; try { return Function("return (" + e + ")")() } catch (x) { return NaN } }
    function hit(k) {
        if (/^\d$/.test(k)) { cur = fresh || cur === "0" ? k : cur.length < 14 ? cur + k : cur; fresh = false }
        else if (k === ".") { if (fresh) { cur = "0."; fresh = false } else if (cur.indexOf(".") < 0) cur += "." }
        else if (k === "C") { cur = "0"; ex = ""; fresh = true } else if (k === "⌫") { cur = fresh || cur.length < 2 ? "0" : cur.slice(0, -1) }
        else if (k === "±") cur = cur === "0" ? "0" : cur[0] === "-" ? cur.slice(1) : "-" + cur
        else if (k === "%") { cur = show(parseFloat(cur) / 100); fresh = true }
        else if (k === "=") { if (!ex) return; cur = show(ev()); ex = ""; fresh = true }
        else { if (fresh && ex && !/[\d)]\s*$/.test(ex) && cur === last) ex = ex.replace(/[×÷+−] $/, k + " "); else { const v = ex ? show(ev()) : cur; ex = v + " " + k + " "; cur = v; last = v; fresh = true } }
    }
    property string last: ""
    Txt { anchors.right: parent.right; anchors.rightMargin: 18; y: 44; text: w.ex; color: Theme.sub; font.pixelSize: 15 }
    Txt { x: 18; width: parent.width - 36; horizontalAlignment: Text.AlignRight; y: 62; text: w.cur.replace(/^(-?\d+)/, m => Number(m).toLocaleString(Qt.locale(), "f", 0)); font.pixelSize: w.cur.length > 10 ? 28 : 42; font.weight: Font.Light; height: 52 }
    Grid { x: 12; y: 126; columns: 4; spacing: 8
        Repeater { model: ["C", "±", "%", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "0", ".", "⌫", "="]
            Rectangle { id: k; required property string modelData; readonly property bool op: "÷×−+=".indexOf(modelData) >= 0; readonly property bool dim: "C±%".indexOf(modelData) >= 0; width: 54; height: 48; radius: 14
                color: { const c = op ? Theme.accent : dim ? (Theme.dark ? "#3C4252" : "#D3D8E2") : (Theme.dark ? "#2B303C" : "#FFFFFF"); return km.pressed ? Qt.darker(c, 1.18) : c } scale: km.pressed ? .94 : 1; Behavior on scale { NumberAnimation { duration: 80 } }
                Txt { anchors.centerIn: parent; text: k.modelData; font.pixelSize: 20; font.weight: Font.Medium; color: k.op ? "#FFFFFF" : Theme.text } MouseArea { id: km; anchors.fill: parent; onClicked: w.hit(k.modelData) } } } }
    Item { focus: true; Keys.onPressed: e => { const m = { "*": "×", "/": "÷", "-": "−", "+": "+", "%": "%", ",": ".", ".": ".", "=": "=" }; if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) w.hit("="); else if (e.key === Qt.Key_Escape) w.hit("C"); else if (e.key === Qt.Key_Backspace) w.hit("⌫"); else if (/^\d$/.test(e.text)) w.hit(e.text); else if (m[e.text]) w.hit(m[e.text]) } }
}
