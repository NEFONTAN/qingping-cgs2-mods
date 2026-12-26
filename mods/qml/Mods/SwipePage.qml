import QtQuick 2.14
import Qing.Frames 1.0
import Qing.Controls 1.0

// The swipe up and down on the main screens: on or off. It goes through every look of the screen it starts on.
QPage {
    id: control
    title: qsTr("Swiping")

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        Column {
            x: 30
            width: 660
            spacing: 14
            QSwitchItem {
                width: parent.width
                text: qsTr("Swipe up and down")
                checked: mods.carouselOn
                onCheckedChanged: if (checked !== mods.carouselOn) mods.carouselOn = checked
            }
            QText {
                x: 10
                width: parent.width - 20
                wrapMode: Text.WordWrap
                font.pixelSize: 24
                opacity: 0.5
                text: qsTr("On a main screen, swipe up or down to see all its looks and pick one")
            }
        }
    }
}
