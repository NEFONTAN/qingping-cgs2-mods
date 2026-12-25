import QtQuick 2.14
import Qing.Snow 1.0
import "common.js" as Common

// What a big row and a big tile share: the background in the reading's grade colour, the number and the tap.
Rectangle {
    id: card
    property var reading
    readonly property color grade: reading.evalutionColor
    readonly property color readable: Common.readable(grade)
    readonly property string number: reading.state === AirState.PreparingState ? "--" : reading.valueString
    readonly property string gradeText: reading.evalutionDescription + reading.remainingTimeString
    signal clicked()
    radius: 28
    color: Qt.rgba(grade.r * 0.17, grade.g * 0.17, grade.b * 0.17, 1)

    MouseArea {
        anchors.fill: parent
        onClicked: card.clicked()
    }
}
