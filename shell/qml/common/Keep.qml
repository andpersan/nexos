import QtQuick
import Nexos.Native
// A little file with data in it that several programs share. value follows the file, put() saves it.
WatchFile {
    id: k
    property var base: ({})
    property var value: base
    function read_() { if (!text) { value = base; return } try { value = JSON.parse(text) } catch (e) { console.warn("can't read", path) } }
    onChanged: read_()
    Component.onCompleted: read_()
    function put(v) { value = v; if (!write(JSON.stringify(v))) console.warn("can't save", path) }
}
