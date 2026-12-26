import QtQuick 2.14
import Qing.Frames 1.0
import Qing.Controls 1.0

// The gear of the radio's page: three claps turn it on and off, two choose the next station.
QChildPage {
    id: page
    title: qsTr("Radio settings")
    signal test() // "Sensitivity and test" was pressed

    Column {
        x: 30
        width: 660
        spacing: 16
        QSwitchItem {
            width: parent.width
            text: qsTr("On and off by three claps")
            checked: mods.clapRadio
            onCheckedChanged: if (checked !== mods.clapRadio) mods.clapRadio = checked
        }
        QSwitchItem {
            width: parent.width
            text: qsTr("Next station by two claps")
            checked: mods.clapNext
            onCheckedChanged: if (checked !== mods.clapNext) mods.clapNext = checked
        }
        QOptionItem {
            width: parent.width
            visible: mods.clapRadio || mods.clapNext
            name: qsTr("Sensitivity and test")
            childText: [qsTr("Low"), qsTr("Medium"), qsTr("High")][mods.clapLevel] || ""
            onClicked: page.test()
        }
        QText {
            x: 10
            width: 640
            wrapMode: Text.WordWrap
            font.pixelSize: 24
            opacity: 0.5
            text: qsTr("Three claps turn on the last station while the screen is lit, three more turn it off, also through the music. Two claps while it plays: the next of your favourites; the music itself may sound like two claps and change the station. In the quiet hours claps do not turn it on. Sound is not recorded.")
        }
    }
}
