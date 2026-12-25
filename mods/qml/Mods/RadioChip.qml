import QtQuick 2.14
import Qing.Controls 1.0

// A pill to tap: white when it is the chosen one.
Rectangle {
    id: chip
    property alias text: label.text
    property bool chosen: false
    signal clicked()
    width: 212
    height: 72
    radius: height / 2
    color: chosen ? "white" : press.pressed ? "#2C2C2E" : "#1C1C1E"
    QText {
        id: label
        anchors.centerIn: parent
        color: chip.chosen ? "black" : "white"
        font.pixelSize: chip.width < 200 ? 26 : 30
    }
    MouseArea {
        id: press
        anchors.fill: parent
        onClicked: chip.clicked()
    }
}
