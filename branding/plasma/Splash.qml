import QtQuick 2.15
Rectangle {
    color: "#0b1220"
    Image {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) * 0.35
        height: width
        source: "file:///usr/share/zork/branding/logo.png"
        fillMode: Image.PreserveAspectFit
    }
}
