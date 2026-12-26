import QtQuick 2.14
import QtQuick.Controls 2.0
import Qing.Controls 1.0

// While the radio plays, a small black pill on top of the main screens with the station's name and dancing bars;
// a tap opens it into a little player, a tap beside it (or a while of nothing) folds it again.
Item {
    id: island
    anchors.fill: parent
    property bool open: false
    readonly property bool wanted: mods.radioOn && (radio.playing || open)
    visible: wanted

    // the bars are read only while somebody can see them
    Binding {
        target: radio
        property: "islandShown"
        value: island.wanted && stackView2.depth === 1
    }
    onOpenChanged: if (open) fold.restart()
    Timer {
        id: fold
        interval: 8000
        onTriggered: island.open = false
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: island.open ? 0.75 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 250
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: island.open
        onClicked: island.open = false
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: island.open || !countdown.active ? 0 : -36 // room for the timer's
        y: island.open ? 24 : 4
        width: island.open ? 680 : countdown.active ? 280 : 330
        height: island.open ? 476 : 66
        radius: island.open ? 56 : 33
        color: "#000000"
        border.color: "#44FFFFFF"
        border.width: 2
        clip: true
        Behavior on width {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutBack
                easing.overshoot: 0.8
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutBack
                easing.overshoot: 0.8
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: 320
            }
        }
        Behavior on radius {
            NumberAnimation {
                duration: 320
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (island.open)
                    fold.restart()
                island.open = true
            }
        }

        Item {
            anchors.fill: parent
            visible: !island.open
            QText {
                x: 28
                width: countdown.active ? 176 : 220
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                font.pixelSize: 24
                textFormat: Text.PlainText
                text: radio.name
            }
            RadioBars {
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                count: 5
                spacing: 5
            }
        }

        Item {
            anchors.fill: parent
            visible: island.open
            opacity: pill.width > 600 ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }
            QText {
                x: 40
                y: 36
                width: 600
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font.pixelSize: 44
                textFormat: Text.PlainText
                text: radio.name
            }
            QText {
                x: 40
                y: 98
                width: 600
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 26
                color: radio.sounding ? "#00C853" : "#808080"
                text: radio.stateText
            }
            MouseArea {
                x: 40
                y: 30
                width: 600
                height: 120
                onClicked: {
                    island.open = false
                    openPage("qrc:/Mods/RadioPage.qml")
                }
            }
            RadioBars {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 154
                count: 30
                barWidth: 13
                tall: 60
                spacing: 8
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 240
                spacing: 45
                MediaButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 90
                    icon: "prev"
                    onClicked: {
                        fold.restart()
                        radio.step(-1)
                    }
                }
                MediaButton {
                    size: 120
                    bright: true
                    icon: radio.playing ? "pause" : "play"
                    onClicked: {
                        fold.restart()
                        radio.toggle()
                    }
                }
                MediaButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 90
                    icon: "next"
                    onClicked: {
                        fold.restart()
                        radio.step(1)
                    }
                }
            }
            QText {
                x: 48
                y: 382
                height: 66
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: 26
                opacity: 0.5
                text: qsTr("Volume")
            }
            QSlider {
                x: 210
                y: 382
                width: 430
                height: 66
                from: 0
                to: 100
                stepSize: 5
                live: false
                value: mods.radioVolume
                onPressedChanged: {
                    if (pressed) {
                        fold.stop() // not under a finger
                    } else {
                        fold.restart()
                        mods.radioVolume = Math.round(value) // as the factory volume does
                    }
                }
            }
        }
    }
}
