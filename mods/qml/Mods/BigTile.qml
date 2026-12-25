import QtQuick 2.14
import Qing.Controls 1.0

BigCard {
    id: tile
    property bool large: false   // the big block of "One big and two small"
    property bool compact: false // one of "Six tiles"

    Row {
        id: title
        visible: tile.large
        x: 36
        y: 20
        spacing: 16
        QText { id: titleName; font.pixelSize: 56; text: tile.reading.name }
        QText { anchors.baseline: titleName.baseline; font.pixelSize: 34; opacity: 0.6; text: tile.reading.unitString }
    }
    QText {
        visible: tile.large
        anchors.right: parent.right
        anchors.rightMargin: 36
        y: 24
        width: tile.width - title.width - 96
        horizontalAlignment: Text.AlignRight
        font.pixelSize: 50
        minimumPixelSize: 24
        fontSizeMode: Text.HorizontalFit
        color: tile.readable
        text: tile.gradeText
    }
    QText {
        visible: !tile.large
        x: 12
        y: tile.compact ? 8 : 12
        width: tile.width - 24
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: tile.compact ? 36 : 40
        minimumPixelSize: 24
        fontSizeMode: Text.HorizontalFit
        opacity: 0.8
        text: tile.reading.unitString ? tile.reading.name + ", " + tile.reading.unitString : tile.reading.name
    }
    QNumber {
        readonly property real room: tile.width - 24
        anchors.horizontalCenter: parent.horizontalCenter
        y: tile.large ? 60 : tile.compact ? 40 : 46
        font.pixelSize: tile.large ? 290 : tile.compact ? 132 : 164
        scale: implicitWidth > room ? room / implicitWidth : 1
        text: tile.number
    }
    Rectangle {
        x: tile.large ? 36 : 30
        y: tile.height - (tile.large ? 26 : tile.compact ? 18 : 22)
        width: tile.width - 2 * x
        height: tile.large ? 12 : 10
        radius: height / 2
        color: tile.grade
    }
}
