import QtQuick 2.14
import Qing.Controls 1.0

// While the timer runs, a small black pill on top of the main screens with what is left; beside the radio's pill
// it is a round one.
Item {
    id: island
    signal tapped()
    anchors.fill: parent
    visible: countdown.active
    readonly property bool beside: mods.radioOn && radio.playing

    Rectangle {
        x: island.beside ? 472 : (parent.width - width) / 2
        y: 4
        width: island.beside ? 66 : 230
        height: 66
        radius: 33
        color: "#000000"
        border.color: "#44FFFFFF"
        border.width: 2
        CountdownSign {
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            visible: !island.beside
            ink: countdown.running ? "#00C853" : "#FF9F0A"
        }
        QNumber {
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: island.beside ? 0 : 22
            font.pixelSize: island.beside ? (countdown.remaining >= 3600 ? 20 : 28) : 40
            color: countdown.running ? "#FFFFFF" : "#FF9F0A"
            text: countdown.clockOf(countdown.remaining)
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -10
            onClicked: island.tapped()
        }
    }
}
