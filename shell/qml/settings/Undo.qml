import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import "../common"
// Copies of the system from before each update, and the way back to them
ColumnLayout { id: un; Layout.fillWidth: true; spacing: 10; visible: !Sys.live
    property bool busy: false; property var st: ({ no: "", copies: [] }); property string job: ""; property string err: ""; property var pick: null
    function look() { Sys.run(["/usr/libexec/nexos-undo", "list"], (c, o) => { try { un.st = JSON.parse(o) } catch (e) {} }) }
    function go(args, j) { job = j; err = ""; Sys.run(["pkexec", "/usr/libexec/nexos-helper"].concat(args), (c, o) => { un.job = ""; if (c) un.err = c === 126 ? "" : c === 127 ? "Nexos couldn't ask for your password. Sign out and in again, then try once more." : o.trim().split("\n").pop() || "That didn't work."; un.look() }) }
    function when(x) { return Sys.fmt(new Date(x.at * 1000), "MMMM d, " + (Config.clock24 ? "HH:mm" : "h:mm AP")) }
    function mb(n) { return n > 1e9 ? (n / 1e9).toFixed(1) + " GB" : Math.max(1, Math.round(n / 1e6)) + " MB" }
    Component.onCompleted: look(); onBusyChanged: if (!busy) look()
    Txt { Layout.leftMargin: 4; Layout.bottomMargin: -2; Layout.topMargin: 6; font.weight: Font.DemiBold; color: Theme.sub; font.pixelSize: 12; text: "Go back" }
    Card {
        Row_ { text: un.st.copies.length ? "Undo an update" : "No copies yet"; last: !un.st.copies.length; sub: un.st.no ? "Nexos can't keep copies here. " + un.st.no : "Before each update, Nexos keeps a copy of the system. The three newest stay."; Spinner { visible: un.job === "save"; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter } Btn { visible: !un.st.no; text: un.job === "save" ? "Saving…" : "Save now"; enabled: !un.job && !un.busy; onClicked: un.go(["undo-save"], "save") } }
        Repeater { model: un.st.copies; Row_ { id: r; required property var modelData; required property int index; last: index === un.st.copies.length - 1; text: modelData.why === "update" ? "Before the update on " + un.when(modelData) : modelData.why === "undone" ? "The newer system you went back from" : "Saved by you on " + un.when(modelData); sub: (modelData.version ? "Nexos " + modelData.version + ", " : "") + "uses " + un.mb(modelData.size)
            Btn { flat: true; icon: "trash"; enabled: !un.job && !un.busy; onClicked: un.go(["undo-drop", r.modelData.id], "drop") } Btn { text: r.modelData.why === "undone" ? "Go forward…" : "Go back…"; enabled: !un.job && !un.busy; onClicked: { un.pick = r.modelData; ask.open() } } } } }
    Txt { visible: un.err !== ""; Layout.fillWidth: true; Layout.leftMargin: 4; text: un.err; color: Theme.bad; wrapMode: Text.WordWrap; elide: Text.ElideNone }
    Txt { visible: !un.st.no && un.st.copies.length > 0; Layout.fillWidth: true; Layout.leftMargin: 4; color: Theme.sub; font.pixelSize: 12; wrapMode: Text.WordWrap; elide: Text.ElideNone; text: "If Nexos doesn't start after an update, pick “Go back” in the menu that shows when the computer starts." }
    Popup { id: ask; parent: Overlay.overlay; anchors.centerIn: parent; modal: true; width: 420; padding: 22; background: Rectangle { radius: 16; color: Theme.card; border.width: 1; border.color: Theme.line }
        contentItem: Column { spacing: 14; Txt { width: 376; text: un.pick ? "Go to the system of " + un.when(un.pick) + "?" : ""; font.pixelSize: 16; font.weight: Font.Bold; wrapMode: Text.WordWrap; maximumLineCount: 2 }
            Txt { width: 376; wrapMode: Text.WordWrap; elide: Text.ElideNone; lineHeight: 1.25; color: Theme.sub; text: "The computer restarts twice, which takes a minute or two. Your files, accounts and passwords stay as they are. Programs that were installed as packages since then are gone. If you change your mind, you can go forward again." }
            Row { spacing: 8; Btn { primary: true; text: "Restart and go back"; onClicked: { ask.close(); un.go(["undo", un.pick.id], "go") } } Btn { text: "Cancel"; onClicked: ask.close() } } } }
}
