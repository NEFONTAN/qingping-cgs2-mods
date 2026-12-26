import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Frames 1.0
import "qrc:/Modules/Alarms"

// The timer in the manner of the alarm clock: hours and minutes, what happens at the end, quick choices and the
// recent ones; while it runs, what is left of it.
QPage {
    id: control
    title: qsTr("Timer")
    readonly property string sound: mods.timerSound || ringtoneManager.defaultRingtoneKey

    function two(n) {
        return (n < 10 ? "0" : "") + n
    }
    function lengthOf(seconds) {
        var h = Math.floor(seconds / 3600), m = Math.floor(seconds / 60) % 60
        return h > 0 ? qsTr("%1 h %2 min").arg(h).arg(m) : qsTr("%1 min").arg(m)
    }

    initialItem: QChildPage {
        title: control.title
        backType: countdown.active ? "back" : "close"
        onExited: control.exited()

        Flickable {
            anchors.fill: parent
            visible: !countdown.active
            contentHeight: column.height + 40
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: column
                width: parent.width
                spacing: 20
                Item {
                    width: parent.width
                    height: 300
                    QTime24Picker {
                        id: picker
                        x: 170
                        width: 380
                        height: 300
                        initHour: control.two(Math.floor(mods.timerTotal / 3600))
                        initMinute: control.two(Math.floor(mods.timerTotal / 60) % 60)
                    }
                    QText { x: 326; y: 136; font.pixelSize: 26; opacity: 0.6; text: qsTr("h") }
                    QText { x: 472; y: 136; font.pixelSize: 26; opacity: 0.6; text: qsTr("min") }
                }
                Item {
                    width: parent.width
                    height: 150
                    CircleButton {
                        x: 60
                        color: "#333333"
                        text: qsTr("Cancel")
                        onClicked: control.exited()
                    }
                    CircleButton {
                        x: 510
                        color: "#0A3D1E"
                        ink: "#00C853"
                        text: qsTr("Start")
                        onClicked: countdown.start(parseInt(picker.hour, 10) * 3600 + parseInt(picker.minute, 10) * 60)
                    }
                }
                QOptionItem {
                    x: 30
                    name: qsTr("When it ends")
                    childText: mods.timerStopRadio && mods.radioOn ? qsTr("Radio off")
                                                                  : ringtoneManager.getRingtoneName(control.sound)
                    onClicked: control.mainStackView.push(endPage)
                }
                QText { x: 40; font.pixelSize: 26; opacity: 0.5; text: qsTr("Quick start") }
                Row {
                    x: 30
                    spacing: 40
                    Repeater {
                        model: [1, 3, 5, 10]
                        Rectangle {
                            width: 135
                            height: 135
                            radius: 68
                            color: "#1A1A1A"
                            QNumber { anchors.horizontalCenter: parent.horizontalCenter; y: 16; font.pixelSize: 64; text: modelData }
                            QText { anchors.horizontalCenter: parent.horizontalCenter; y: 86; font.pixelSize: 24; color: "#00C853"; text: qsTr("min") }
                            MouseArea { anchors.fill: parent; onClicked: countdown.start(modelData * 60) }
                        }
                    }
                }
                QText { x: 40; font.pixelSize: 26; opacity: 0.5; text: qsTr("Recent"); visible: mods.timerRecent !== "" }
                Repeater {
                    model: mods.timerRecent ? mods.timerRecent.split(",") : []
                    Rectangle {
                        x: 30
                        width: 660
                        height: 120
                        radius: 24
                        color: "#1A1A1A"
                        QNumber { x: 30; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 72; text: countdown.clockOf(Number(modelData)) }
                        QText { x: 300; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 26; opacity: 0.5; text: control.lengthOf(Number(modelData)) }
                        CircleButton {
                            anchors.right: parent.right
                            anchors.rightMargin: 24
                            anchors.verticalCenter: parent.verticalCenter
                            width: 76
                            height: 76
                            radius: 38
                            color: "#0A3D1E"
                            ink: "#00C853"
                            text: "▶"
                            onClicked: countdown.start(Number(modelData))
                        }
                    }
                }
            }
        }

        Item {
            anchors.fill: parent
            visible: countdown.active
            Canvas {
                id: ring
                x: 150
                width: 420
                height: 420
                readonly property real part: mods.timerTotal > 0 ? countdown.remaining / mods.timerTotal : 0
                readonly property color tint: countdown.running ? "#00C853" : "#FF9F0A"
                onPartChanged: requestPaint()
                onTintChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d")
                    c.reset()
                    c.lineWidth = 16
                    c.strokeStyle = "#1A1A1A"
                    c.beginPath()
                    c.arc(210, 210, 196, 0, 2 * Math.PI)
                    c.stroke()
                    c.strokeStyle = tint
                    c.lineCap = "round"
                    c.beginPath()
                    c.arc(210, 210, 196, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * part)
                    c.stroke()
                }
            }
            QNumber {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 118
                font.pixelSize: countdown.remaining >= 3600 ? 116 : 150
                text: countdown.clockOf(countdown.remaining)
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 290
                spacing: 10
                Image { anchors.verticalCenter: parent.verticalCenter; visible: countdown.running; source: "qrc:/modules/alarm/icon_alarm_small.png" }
                QText {
                    opacity: 0.5
                    text: countdown.running ? Qt.formatTime(new Date(Number(mods.timerEnd)), "HH:mm") : qsTr("Paused")
                }
            }
            CircleButton {
                x: 60
                y: 420
                color: "#333333"
                text: qsTr("Cancel")
                onClicked: countdown.cancel()
            }
            CircleButton {
                x: 510
                y: 420
                color: countdown.running ? "#3D2A0A" : "#0A3D1E"
                ink: countdown.running ? "#FF9F0A" : "#00C853"
                text: countdown.running ? qsTr("Pause") : qsTr("Resume")
                onClicked: countdown.running ? countdown.pause() : countdown.resume()
            }
        }
    }

    Component {
        id: endPage
        QChildPage {
            title: qsTr("When it ends")
            onExited: control.mainStackView.pop()
            Column {
                x: 30
                width: 660
                spacing: 20
                QSwitchItem {
                    width: parent.width
                    visible: mods.radioOn
                    text: qsTr("Only switch the radio off")
                    checked: mods.timerStopRadio
                    onCheckedChanged: if (checked !== mods.timerStopRadio) mods.timerStopRadio = checked
                }
                QOptionItem {
                    name: qsTr("Ringtone")
                    childText: ringtoneManager.getRingtoneName(control.sound)
                    onClicked: control.mainStackView.push(soundPage, {selectedRingtoneKey: control.sound})
                }
            }
        }
    }
    Component {
        id: soundPage
        RingtoneSelector {
            onRingtoneChanged: mods.timerSound = ringtoneKey
            onExited: control.mainStackView.pop()
        }
    }
}
