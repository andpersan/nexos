import QtQuick
import QtQuick.Controls.Basic
import Nexos.Native
import "../common"
// Texts and calls through your own phone and number
AppWindow {
    id: w; width: 940; height: 640; minimumWidth: 760; minimumHeight: 480; title: "Phone"
    property string tab: "messages"
    property string openId: ""; property var talk: ({ msgs: [] }); property bool composing: false; property string to: ""; property string dialing: ""; property var person: null; property string note: ""
    readonly property bool ready: phone.linked
    Phone { id: phone; on: Config.phone === true
        onEvent: e => { if (e.e === "thread" && e.id === w.openId) { const end = chat.atYEnd || !w.talk.msgs.length; w.talk = e; if (end) Qt.callLater(() => chat.positionViewAtEnd()); if (w.active) phone.seen(e.id) } else if (e.e === "note") { w.note = e.t; nt.restart() } } }
    Timer { id: nt; interval: 7000; onTriggered: w.note = "" }
    function show(id) { composing = false; openId = id; talk = { msgs: [] }; tab = "messages"; phone.open(id); Qt.callLater(() => msg.forceActiveFocus()) }
    function key(n) { const d = String(n).replace(/\D/g, ""); return d ? (d.length > 10 ? d.slice(-10) : d) : String(n).toLowerCase() }
    function write(n) { const id = "n" + key(n), t = phone.threads.find(x => x.id === id); if (t) show(id); else { tab = "messages"; openId = ""; composing = true; to = n; toField.text = nameOf(n) || n; Qt.callLater(() => msg.forceActiveFocus()) } }
    function nameOf(n) { const k = key(n); for (const c of phone.contacts) for (const x of c.nums) if (key(x.n) === k) return c.name; return "" }
    function pretty(n) { const d = String(n).replace(/\D/g, "").replace(/^1(?=\d{10}$)/, ""); return d.length === 10 ? "(" + d.slice(0, 3) + ") " + d.slice(3, 6) + "-" + d.slice(6) : n }
    function call(n) { if (!n) return; if (!phone.calls) { note = phone.state.here ? "Calling isn't set up. Look in Settings › Phone." : "Your phone isn't connected right now."; nt.restart(); return } phone.dial(n, nameOf(n)); if (phone.calls === "dial") { note = "The number is on your phone. Tap it there to call."; nt.restart() } }
    function sendIt() { const b = msg.text.trim(); if (!b) return; if (!phone.texts) { note = "Your phone isn't connected, so nothing was sent."; nt.restart(); return } let n = composing ? (to || toField.text) : talk.addr ? talk.addr[0] : ""; if (!n || (composing && !/\d{3}/.test(n))) { note = "Choose who it's for first."; nt.restart(); return } phone.send(composing ? { c: "text", n: n, b: b } : { c: "text", id: openId, n: n, b: b }); msg.text = ""; if (composing) { const id = "n" + key(n); composing = false; openId = id; talk = { msgs: [] }; Qt.callLater(() => phone.open(id)) } }
    function when(t) { const d = new Date(t), n = new Date(), days = Math.round((new Date(n.getFullYear(), n.getMonth(), n.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 864e5); return days === 0 ? Sys.fmt(d, Config.clock24 ? "HH:mm" : "h:mm AP") : days === 1 ? "Yesterday" : days < 7 ? Sys.fmt(d, "dddd") : Sys.fmt(d, "MMM d") }
    function go(a) { if (!a || a === "raise") return; const i = a.indexOf(":"), k = i < 0 ? a : a.slice(0, i), v = a.slice(i + 1); if (k === "thread") show(v); else if (k === "text") write(v); else if (k === "dial") { tab = "calls"; dialing = v } else if (["messages", "calls", "contacts"].indexOf(k) >= 0) tab = k; raise(); requestActivate() }
    Connections { target: Sys; function onMessage(t) { w.go(t) } }
    Component.onCompleted: go(Args[0])
    onActiveChanged: if (active && openId) phone.seen(openId)

    Rectangle { id: side; width: 190; height: parent.height; color: Theme.side; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Column { x: 10; y: 50; width: parent.width - 20; spacing: 2
            Repeater { model: [["messages", "Messages", "chat"], ["calls", "Calls", "call"], ["contacts", "Contacts", "user"]]
                Rectangle { id: ti; required property var modelData; readonly property bool on: w.tab === modelData[0]; width: parent.width; height: 36; radius: 8; color: on ? Theme.accent : tm.containsMouse ? Theme.hover : "transparent"
                    Sym { x: 10; anchors.verticalCenter: parent.verticalCenter; name: ti.modelData[2]; s: 18; color: ti.on ? "#FFFFFF" : Theme.accent } Txt { x: 38; height: parent.height; text: ti.modelData[1]; font.weight: Font.Medium; color: ti.on ? "#FFFFFF" : Theme.text }
                    Rectangle { visible: ti.modelData[0] === "messages" && phone.unread > 0; anchors.right: parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter; height: 18; width: Math.max(18, uc.implicitWidth + 10); radius: 9; color: ti.on ? "#40FFFFFF" : Theme.bad; Txt { id: uc; anchors.centerIn: parent; text: phone.unread; color: "#FFFFFF"; font.pixelSize: 11; font.weight: Font.Bold } }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: w.tab = ti.modelData[0] } } } }
        Rectangle { visible: w.ready; x: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; width: parent.width - 20; height: 50; radius: 10; color: pm.containsMouse ? Theme.hover : "transparent"
            Sym { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "phone"; s: 20; color: phone.state.here ? Theme.good : Theme.sub }
            Column { x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44; Txt { width: parent.width; text: phone.state.wifi && phone.state.wifi.name || phone.state.bt && phone.state.bt.name || "Your phone"; font.weight: Font.Medium } Txt { width: parent.width; color: Theme.sub; font.pixelSize: 11; text: phone.state.here ? "Connected" + (phone.state.battery >= 0 ? " · " + phone.state.battery + "%" : "") : "Not nearby" } }
            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: Sys.spawn(["nexos", "settings", "phone"]) } } }

    // ---- nothing linked yet
    Item { visible: !w.ready; x: side.width; width: parent.width - x; height: parent.height
        Column { anchors.centerIn: parent; width: Math.min(420, parent.width - 60); spacing: 14
            AppIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: "nexos-phone"; s: 96 }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Call and text from here"; font.pixelSize: 24; font.weight: Font.Bold }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.25; font.pixelSize: 14; color: Theme.sub; text: "Link your phone once, and calls and messages go through your own number. Your friends won't notice a difference." }
            Btn { anchors.horizontalCenter: parent.horizontalCenter; primary: true; implicitHeight: 36; text: "Link my phone"; icon: "phone"; onClicked: Sys.spawn(["nexos", "settings", "phone"]) } } }

    // ---- messages
    Item { visible: w.ready && w.tab === "messages"; x: side.width; width: parent.width - x; height: parent.height
        Rectangle { id: lst; width: 270; height: parent.height; color: Theme.bg; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }
            Field { id: find; x: 14; y: 14; width: parent.width - 66; icon: "search"; placeholderText: "Search" }
            Btn { x: parent.width - 44; y: 14; implicitWidth: 32; implicitHeight: 32; icon: "edit"; flat: true; onClicked: { w.openId = ""; w.composing = true; w.to = ""; toField.text = ""; toField.forceActiveFocus() } }
            ListView { id: tl; y: 58; width: parent.width - 1; height: parent.height - 58; clip: true; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
                model: { const q = find.text.trim().toLowerCase(); return phone.threads.filter(t => !q || (t.name + " " + t.text + " " + t.n).toLowerCase().indexOf(q) >= 0) }
                delegate: Rectangle { id: tr; required property var modelData; readonly property bool on: w.openId === modelData.id; width: ListView.view.width; height: 66; color: "transparent"
                    Rectangle { anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; radius: 10; color: tr.on ? Theme.accent : trm.containsMouse ? Theme.hover : "transparent" }
                    Rectangle { visible: tr.modelData.unread > 0 && !tr.on; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: Theme.accent }
                    Face { x: 25; anchors.verticalCenter: parent.verticalCenter; s: 40; who: /[a-z]/i.test(tr.modelData.name) ? tr.modelData.name : "" }
                    Txt { x: 75; y: 13; width: parent.width - 150; text: w.pretty(tr.modelData.name); font.weight: tr.modelData.unread ? Font.Bold : Font.DemiBold; color: tr.on ? "#FFFFFF" : Theme.text }
                    Txt { anchors.right: parent.right; anchors.rightMargin: 18; y: 14; text: w.when(tr.modelData.t); font.pixelSize: 11; color: tr.on ? "#D9FFFFFF" : Theme.sub }
                    Txt { x: 75; y: 33; width: parent.width - 95; text: (tr.modelData.me ? "You: " : "") + tr.modelData.text.replace(/\n/g, " "); font.pixelSize: 12; color: tr.on ? "#D9FFFFFF" : Theme.sub }
                    MouseArea { id: trm; anchors.fill: parent; hoverEnabled: true; onClicked: w.show(tr.modelData.id) } }
                Txt { visible: tl.count === 0; x: 24; y: 20; width: parent.width - 48; wrapMode: Text.WordWrap; maximumLineCount: 9; color: Theme.sub; lineHeight: 1.2; text: find.text ? "Nothing found." : phone.texts ? "Your conversations show up here. If they don't, allow messages for KDE Connect or Bluetooth on your phone. Settings › Phone shows how." : "Texting isn't set up yet. Look in Settings › Phone." } } }
        Item { x: lst.width; width: parent.width - x; height: parent.height
            Column { visible: !w.openId && !w.composing; anchors.centerIn: parent; spacing: 10; Sym { anchors.horizontalCenter: parent.horizontalCenter; name: "chat"; s: 54; color: Theme.a(Theme.sub, .5) } Txt { text: "Pick a conversation"; color: Theme.sub; font.pixelSize: 14 } }
            Item { id: head; visible: !!w.openId; width: parent.width; height: 58
                Face { x: 18; y: 11; s: 36; who: /[a-z]/i.test(w.talk.name || "") ? w.talk.name : "" }
                Txt { x: 64; y: 11; width: parent.width - 160; text: w.pretty(w.talk.name || ""); font.pixelSize: 15; font.weight: Font.DemiBold } Txt { x: 64; y: 31; width: parent.width - 160; color: Theme.sub; font.pixelSize: 11; text: w.talk.addr ? (w.talk.addr.length > 1 ? w.talk.addr.length + " people" : w.pretty(w.talk.addr[0])) : "" }
                Row { anchors.right: parent.right; anchors.rightMargin: 14 + w.endPad; y: 13; spacing: 4
                    Btn { visible: !!w.talk.addr && w.talk.addr.length === 1 && !w.nameOf(w.talk.addr[0]); flat: true; implicitWidth: 34; implicitHeight: 32; icon: "plus"; onClicked: { w.person = null; w.tab = "contacts"; newName.text = ""; newNum.text = w.talk.addr[0]; adder.visible = true; newName.forceActiveFocus() } }
                    Btn { visible: !!w.talk.addr && w.talk.addr.length === 1 && /\d{3}/.test(w.talk.addr[0]); flat: true; implicitWidth: 34; implicitHeight: 32; icon: "call"; onClicked: w.call(w.talk.addr[0]) } }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line } }
            Item { visible: w.composing; width: parent.width; height: 58; z: 5
                Txt { x: 18; height: 58; text: "To:"; color: Theme.sub }
                Field { id: toField; x: 48; y: 13; width: parent.width - 80 - w.endPad; placeholderText: "Name or number"; onTextEdited: w.to = ""; onAccepted: { if (sug.l.length) sug.take(sug.l[0]); else msg.forceActiveFocus() } }
                Rectangle { id: sug; readonly property var l: { const q = toField.text.trim().toLowerCase(); if (!w.composing || !q || w.to) return []; const r = []; for (const c of phone.contacts) if (c.name.toLowerCase().indexOf(q) >= 0 || c.nums.some(n => w.key(n.n).indexOf(q.replace(/\D/g, "") || "x") >= 0)) for (const n of c.nums) r.push({ name: c.name, n: n.n, l: n.l }); return r.slice(0, 6) }
                    function take(o) { w.to = o.n; toField.text = o.name; msg.forceActiveFocus() }
                    visible: l.length > 0; x: 48; y: 48; width: toField.width; height: l.length * 44 + 8; radius: 12; color: Theme.card; border.width: 1; border.color: Theme.dark ? "#33FFFFFF" : "#26000000"
                    Column { x: 4; y: 4; width: parent.width - 8; Repeater { model: sug.l; Rectangle { id: sg; required property var modelData; width: parent.width; height: 44; radius: 8; color: sgm.containsMouse ? Theme.hover : "transparent"; Face { x: 8; y: 7; s: 30; who: sg.modelData.name } Txt { x: 48; y: 5; text: sg.modelData.name; font.weight: Font.Medium } Txt { x: 48; y: 23; text: w.pretty(sg.modelData.n) + (sg.modelData.l ? " · " + sg.modelData.l : ""); font.pixelSize: 11; color: Theme.sub } MouseArea { id: sgm; anchors.fill: parent; hoverEnabled: true; onClicked: sug.take(sg.modelData) } } } } }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line } }
            ListView { id: chat; visible: !!w.openId; y: 58; width: parent.width; height: parent.height - 58 - foot.height; clip: true; model: w.talk.msgs; spacing: 3; topMargin: 14; bottomMargin: 8; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
                delegate: Item { id: mg; required property var modelData; required property int index; readonly property var prev: index > 0 ? w.talk.msgs[index - 1] : null; readonly property bool gap: !prev || modelData.t - prev.t > 3600000; width: ListView.view.width; height: bub.height + (gap ? 34 : 0) + (st.visible ? 16 : 0)
                    Txt { visible: mg.gap; y: 6; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: { const d = new Date(mg.modelData.t), s = w.when(mg.modelData.t), h = Sys.fmt(d, Config.clock24 ? "HH:mm" : "h:mm AP"); return s === h ? h : s + ", " + h } font.pixelSize: 11; color: Theme.sub }
                    Rectangle { id: bub; y: mg.gap ? 30 : 0; x: mg.modelData.me ? parent.width - width - 18 : 18; width: Math.min(tx.implicitWidth + 26, parent.width * .72); height: tx.height + 16; radius: 17; color: mg.modelData.me ? Theme.accent : (Theme.dark ? "#343845" : "#E6E9F0"); opacity: mg.modelData.s === "sending" ? .7 : 1
                        TextEdit { id: tx; x: 13; y: 8; width: Math.min(implicitWidth, mg.width * .72 - 26); text: Theme.emo(mg.modelData.b); textFormat: TextEdit.PlainText; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; font.family: Theme.font; font.pixelSize: 14; color: mg.modelData.me ? "#FFFFFF" : Theme.text; selectionColor: mg.modelData.me ? "#66FFFFFF" : Theme.accent } }
                    Txt { id: st; visible: !!mg.modelData.s && mg.modelData.s !== "sending"; anchors.right: parent.right; anchors.rightMargin: 22; anchors.bottom: parent.bottom; font.pixelSize: 11; color: Theme.bad; text: mg.modelData.s === "failed" ? "Not sent" : "Not confirmed by the phone" } } }
            Item { id: foot; visible: !!w.openId || w.composing; anchors.bottom: parent.bottom; width: parent.width; height: Math.min(140, msg.contentHeight + 20) + 24
                Rectangle { x: 16; y: 10; width: parent.width - 76; height: parent.height - 24; radius: 18; color: Theme.field; border.width: msg.activeFocus ? 2 : 1; border.color: msg.activeFocus ? Theme.accent : Theme.line; clip: true
                    Flickable { anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 12; contentHeight: msg.height; boundsBehavior: Flickable.StopAtBounds; contentY: Math.max(0, msg.height - height)
                        TextEdit { id: msg; width: parent.width; height: contentHeight + 20; topPadding: 9; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true; font.family: Theme.font; font.pixelSize: 14; color: Theme.text; selectionColor: Theme.accent
                            Keys.onPressed: e => { if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) { e.accepted = true; w.sendIt() } }
                            Txt { visible: !msg.text; y: 9; text: "Text message"; color: Theme.sub; font.pixelSize: 14 } } } }
                Rectangle { anchors.right: parent.right; anchors.rightMargin: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; width: 36; height: 36; radius: 18; color: msg.text.trim() ? Theme.accent : Theme.press; Sym { anchors.centerIn: parent; name: "send"; s: 18; color: msg.text.trim() ? "#FFFFFF" : Theme.sub } MouseArea { anchors.fill: parent; onClicked: w.sendIt() } } } } }

    // ---- calls
    Item { visible: w.ready && w.tab === "calls"; x: side.width; width: parent.width - x; height: parent.height
        ListView { id: rl; width: parent.width - 300; height: parent.height; topMargin: 50; clip: true; model: phone.recent; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle { id: rr; required property var modelData; width: ListView.view.width; height: 56; color: "transparent"; Rectangle { anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; radius: 10; color: rrm.containsMouse ? Theme.hover : "transparent" } MouseArea { id: rrm; anchors.fill: parent; hoverEnabled: true; onClicked: w.dialing = rr.modelData.n }
                Face { x: 22; anchors.verticalCenter: parent.verticalCenter; s: 36; who: rr.modelData.name || "" } Txt { x: 70; y: 10; width: parent.width - 190; text: rr.modelData.name || w.pretty(rr.modelData.n) || "Unknown"; font.weight: Font.DemiBold; color: rr.modelData.dir === "missed" ? Theme.bad : Theme.text }
                Txt { x: 70; y: 29; font.pixelSize: 12; color: Theme.sub; text: ({ missed: "Missed", in: "Incoming", out: "Outgoing" })[rr.modelData.dir] + (rr.modelData.len > 0 ? ", " + (rr.modelData.len >= 60 ? Math.round(rr.modelData.len / 60) + " min" : rr.modelData.len + " s") : "") }
                Txt { anchors.right: rb.left; anchors.rightMargin: 8; height: parent.height; text: w.when(rr.modelData.t); font.pixelSize: 11; color: Theme.sub }
                Btn { id: rb; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; implicitWidth: 34; implicitHeight: 32; flat: true; icon: "call"; onClicked: w.call(rr.modelData.n) } }
            Txt { visible: rl.count === 0; x: 26; y: 10; text: "No calls yet."; color: Theme.sub } }
        Rectangle { x: parent.width - 300; width: 300; height: parent.height; color: Theme.bg; Rectangle { width: 1; height: parent.height; color: Theme.line }
            Column { anchors.centerIn: parent; spacing: 14
                Column { width: 246; spacing: 1
                    TextInput { id: num; width: parent.width; height: 38; horizontalAlignment: TextInput.AlignHCenter; text: w.dialing; onTextEdited: w.dialing = text; font.family: Theme.font; font.pixelSize: text.length > 14 ? 18 : 25; font.weight: Font.Medium; color: Theme.text; maximumLength: 30; clip: true; validator: RegularExpressionValidator { regularExpression: /[0-9+*#() \-]*/ } onAccepted: w.call(text); Txt { visible: !num.text; anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: "Enter a number"; color: Theme.sub; font.pixelSize: 17 } }
                    Txt { width: parent.width; height: 16; horizontalAlignment: Text.AlignHCenter; color: Theme.sub; font.pixelSize: 12; text: w.dialing ? w.nameOf(w.dialing) : "" } }
                Grid { columns: 3; columnSpacing: 15; rowSpacing: 11
                    Repeater { model: [["1", ""], ["2", "ABC"], ["3", "DEF"], ["4", "GHI"], ["5", "JKL"], ["6", "MNO"], ["7", "PQRS"], ["8", "TUV"], ["9", "WXYZ"], ["*", ""], ["0", "+"], ["#", ""]]; Rectangle { id: kp; required property var modelData; width: 72; height: 56; radius: 16; color: kpm.pressed ? Theme.press : (Theme.dark ? "#2A2D36" : "#FFFFFF"); border.width: 1; border.color: Theme.line; Column { anchors.centerIn: parent; Txt { anchors.horizontalCenter: parent.horizontalCenter; text: kp.modelData[0]; font.pixelSize: 21; font.weight: Font.Medium } Txt { visible: !!kp.modelData[1]; anchors.horizontalCenter: parent.horizontalCenter; text: kp.modelData[1]; font.pixelSize: 9; color: Theme.sub } } MouseArea { id: kpm; anchors.fill: parent; onClicked: w.dialing += kp.modelData[0]; onPressAndHold: if (kp.modelData[0] === "0") w.dialing += "+" } } } }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 15; Item { width: 72; height: 56 }
                    Rectangle { width: 72; height: 56; radius: 28; color: cbm.pressed ? "#1D9458" : "#25B36B"; opacity: w.dialing ? 1 : .5; Sym { anchors.centerIn: parent; name: "call"; s: 25; color: "#FFFFFF" } MouseArea { id: cbm; anchors.fill: parent; onClicked: w.call(w.dialing) } }
                    Item { width: 72; height: 56; Sym { visible: w.dialing !== ""; anchors.centerIn: parent; name: "erase"; s: 24; color: Theme.sub } MouseArea { anchors.fill: parent; onClicked: w.dialing = w.dialing.slice(0, -1); onPressAndHold: w.dialing = "" } } }
                Txt { width: 246; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 3; font.pixelSize: 11; color: Theme.sub; text: phone.calls === "bt" ? "You'll talk through this computer." : phone.calls === "dial" ? "Your phone opens with the number. Tap it there to call." : "Your phone isn't connected right now." } } } }

    // ---- contacts
    Item { visible: w.ready && w.tab === "contacts"; x: side.width; width: parent.width - x; height: parent.height
        Rectangle { id: cl; width: 270; height: parent.height; color: Theme.bg; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }
            Field { id: cf; x: 14; y: 14; width: parent.width - 66; icon: "search"; placeholderText: "Search" } Btn { x: parent.width - 44; y: 14; implicitWidth: 32; implicitHeight: 32; icon: "plus"; flat: true; onClicked: { w.person = null; newName.text = ""; newNum.text = ""; adder.visible = true; newName.forceActiveFocus() } }
            ListView { id: cv; y: 58; width: parent.width - 1; height: parent.height - 58; clip: true; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {} model: { const q = cf.text.trim().toLowerCase(); return phone.contacts.filter(c => !q || c.name.toLowerCase().indexOf(q) >= 0) }
                delegate: Rectangle { id: cr; required property var modelData; readonly property bool on: !!w.person && w.person.name === modelData.name; width: ListView.view.width; height: 48; color: "transparent"; Rectangle { anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; radius: 10; color: cr.on ? Theme.accent : crm.containsMouse ? Theme.hover : "transparent" } Face { x: 18; anchors.verticalCenter: parent.verticalCenter; s: 32; who: cr.modelData.name } Txt { x: 62; height: parent.height; width: parent.width - 74; text: cr.modelData.name; font.weight: Font.Medium; color: cr.on ? "#FFFFFF" : Theme.text } MouseArea { id: crm; anchors.fill: parent; hoverEnabled: true; onClicked: { w.person = cr.modelData; adder.visible = false } } }
                Txt { visible: cv.count === 0; x: 24; y: 20; width: parent.width - 48; wrapMode: Text.WordWrap; maximumLineCount: 8; color: Theme.sub; lineHeight: 1.2; text: cf.text ? "Nobody found." : "Your phone's contacts show up here once it may share them. You can also add people yourself with +." } } }
        Item { x: cl.width; width: parent.width - x; height: parent.height
            Column { visible: !!w.person && !adder.visible; x: 40; y: 60; width: parent.width - 80; spacing: 18
                Face { anchors.horizontalCenter: parent.horizontalCenter; s: 96; who: w.person ? w.person.name : "" } Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: w.person ? w.person.name : ""; font.pixelSize: 24; font.weight: Font.Bold }
                Card { width: parent.width; Repeater { model: w.person ? w.person.nums : []; Row_ { id: nr; required property var modelData; required property int index; text: w.pretty(modelData.n); sub: modelData.l ? modelData.l[0].toUpperCase() + modelData.l.slice(1) : ""; last: index === w.person.nums.length - 1; Btn { icon: "chat"; text: "Text"; onClicked: w.write(nr.modelData.n) } Btn { icon: "call"; text: "Call"; primary: true; onClicked: w.call(nr.modelData.n) } } } }
                Btn { visible: !!w.person && w.person.own === true; anchors.horizontalCenter: parent.horizontalCenter; flat: true; icon: "trash"; text: "Remove contact"; onClicked: { phone.send({ c: "uncontact", name: w.person.name }); w.person = null } } }
            Column { id: adder; visible: false; x: 40; y: 60; width: Math.min(360, parent.width - 80); spacing: 12; Txt { text: "New contact"; font.pixelSize: 22; font.weight: Font.Bold } Field { id: newName; width: parent.width; placeholderText: "Name"; maximumLength: 60; onAccepted: newNum.forceActiveFocus() } Field { id: newNum; width: parent.width; placeholderText: "Phone number"; maximumLength: 30; onAccepted: adder.save() }
                function save() { const n = newName.text.trim(), p = newNum.text.trim(); if (!n || !/\d{3}/.test(p)) return; phone.send({ c: "contact", name: n, n: p }); w.person = { name: n, nums: [{ n: p, l: "" }], own: true }; adder.visible = false }
                Row { spacing: 8; Btn { primary: true; text: "Save"; onClicked: adder.save() } Btn { text: "Cancel"; onClicked: adder.visible = false } } Txt { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; color: Theme.sub; font.pixelSize: 12; text: "Kept on this computer only." } }
            Txt { visible: !w.person && !adder.visible; anchors.centerIn: parent; text: "Pick somebody"; color: Theme.sub; font.pixelSize: 14 } } }

    Rectangle { visible: w.note !== ""; z: 50; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 84; width: Math.min(nx.implicitWidth + 34, parent.width - 60); height: 38; radius: 19; color: Theme.dark ? "#F03A3F4D" : "#F0262B36"; Txt { id: nx; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 30); text: w.note; color: "#FFFFFF"; font.weight: Font.Medium } }
}
