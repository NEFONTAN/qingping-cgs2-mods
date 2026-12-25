import QtQuick 2.0
import Qing.Controls 1.0

Rectangle {
    id: control
    property var labels: []
    property var values: []
    property int value: 0
    signal picked(int choice)

    width: 660
    height: 80
    radius: 24
    color: "#1AFFFFFF"

    Row {
        x: 8
        y: 8
        Repeater {
            model: control.labels.length
            delegate: Rectangle {
                width: (control.width - 16) / control.labels.length
                height: control.height - 16
                radius: 18
                color: control.values[index] === control.value ? "#00C853" : "transparent"
                QText {
                    anchors.centerIn: parent
                    width: parent.width - 20 // a long label gets smaller instead of touching the edges
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 20
                    font.pixelSize: 28
                    text: control.labels[index]
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: control.picked(control.values[index])
                }
            }
        }
    }
}
