import QtQuick
Image {
    property string icon
    property int s: 48
    width: s; height: s; sourceSize: Qt.size(Math.max(64, s * 2), Math.max(64, s * 2)); smooth: true; mipmap: true; asynchronous: true; retainWhileLoading: true
    source: icon ? "image://icon/" + encodeURIComponent(icon) : ""
}
