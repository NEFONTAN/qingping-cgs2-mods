import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Frames 1.0

// Asked before a firmware update starts: the add-on works only on the firmware it was made for.
QChildPage {
    id: page
    signal updateAnyway()

    Item {
        anchors.fill: parent
        QText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16
            font.pixelSize: 44
            color: "#ffd600"
            text: qsTr("Add-ons are installed")
        }
        QText {
            x: 60
            y: 100
            width: 600
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 30
            lineHeight: 1.25
            text: qsTr("After the firmware update they will stop working.\n\nThey can be brought back once the new version is supported.")
        }
        QButton {
            x: 30
            y: 410
            width: 660
            height: 80
            radius: 24
            text: qsTr("Do not update")
            onClicked: page.exited()
        }
        QButton {
            x: 30
            y: 510
            width: 660
            height: 80
            radius: 24
            opacity: 0.55
            text: qsTr("Update anyway")
            onClicked: {
                // the charge limit goes first: the new firmware would have nobody to end its pause
                var request = new XMLHttpRequest()
                request.open("PUT", "file:///tmp/qp_battery.free")
                request.send("1\n")
                page.updateAnyway()
            }
        }
    }
}
