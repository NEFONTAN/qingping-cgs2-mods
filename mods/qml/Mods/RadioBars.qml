import QtQuick 2.14

// A row of bars that dance to the sound.
Row {
    id: bars
    property int count: 5
    property int barWidth: 6
    property int tall: 36
    Repeater {
        model: bars.count
        Item {
            width: bars.barWidth
            height: bars.tall
            Rectangle {
                width: parent.width
                height: bars.barWidth + (bars.tall - bars.barWidth) * radio.levels[(index * 5 + 1) % 12]
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: radio.colour
            }
        }
    }
}
