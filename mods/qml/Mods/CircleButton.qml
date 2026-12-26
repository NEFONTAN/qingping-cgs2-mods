import QtQuick 2.14
import Qing.Controls 1.0

// The big round buttons of the timer, as on a phone.
Rectangle {
    id: button
    property alias text: label.text
    property alias ink: label.color
    signal clicked()
    width: 150
    height: 150
    radius: 75
    opacity: area.pressed ? 0.5 : 1.0
    QText {
        id: label
        anchors.centerIn: parent
    }
    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: button.clicked()
    }
}
