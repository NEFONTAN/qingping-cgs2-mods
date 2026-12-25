import QtQuick 2.14
import Qing.Controls 1.0

BigCard {
    id: row
    property bool showGrade: false

    Rectangle {
        x: 22
        width: 16
        radius: 8
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height - 56
        color: row.grade
    }
    Column {
        id: label
        x: 62
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        QText { font.pixelSize: 54; text: row.reading.name }
        QText { visible: text !== ""; font.pixelSize: 34; opacity: 0.6; text: row.reading.unitString }
        QText {
            visible: row.showGrade && text !== ""
            font.pixelSize: 30
            color: row.readable
            text: row.gradeText
        }
    }
    QNumber {
        readonly property real room: row.width - 34 - label.x - label.width - 20
        anchors.right: parent.right
        anchors.rightMargin: 34
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: 210
        transformOrigin: Item.Right
        scale: implicitWidth > room ? room / implicitWidth : 1
        text: row.number
    }
}
