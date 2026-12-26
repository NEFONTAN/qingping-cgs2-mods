import QtQuick 2.14
import QtQuick.Layouts 1.3
import Qing.Controls 1.0
import Qing.Styles 1.0

// The end of the timer, built like the alarm clock's window: it sounds until stopped, ten minutes at most.
Item {
    id: done
    property int alarmId: 0 // the over-limit window never covers an alarm; the property says this is one
    property var dismiss
    property bool resumeRadio: false // it played when the time ran out, and comes back after a button
    property bool covered: false     // an alarm clock rings over it: the sound and the window on top are the alarm's
    property bool late: false        // the ten minutes are over
    onCoveredChanged: if (!covered && late) giveUp()
    implicitWidth: 720
    implicitHeight: 720

    function close(again) {
        ringtoneManager.stopPlay()
        if (again)
            countdown.start(mods.timerTotal)
        if (resumeRadio)
            radio.playing = true
        dismiss && dismiss()
    }
    function giveUp() {
        resumeRadio = false // nobody is here: the radio stays off
        close(false)
    }
    Component.onCompleted: ringtoneManager.playAlarmRintone(mods.timerSound || ringtoneManager.defaultRingtoneKey, true)

    Rectangle {
        anchors.fill: parent
        color: Styles.windowBackgroundColor
    }
    ColumnLayout {
        spacing: 30
        anchors { fill: parent; topMargin: 72; bottomMargin: 60; leftMargin: 60; rightMargin: 60 }
        Item {
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.bottomMargin: 30
            Rectangle { anchors.fill: parent; color: "#1A1A1A"; radius: 40 }
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0
                CountdownSign { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 5 }
                QNumber { Layout.alignment: Qt.AlignHCenter; font.pixelSize: 198; Layout.topMargin: -10; text: "00:00" }
                QText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: -20
                    opacity: 0.5
                    text: qsTr("Timer for %1").arg(countdown.clockOf(mods.timerTotal))
                }
            }
        }
        QButton {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Repeat")
            backgroundColor: "#00C853"
            onClicked: done.close(true)
        }
        QButton {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Stop")
            backgroundColor: "#33ffffff"
            onPressed: done.close(false)
        }
    }
    Connections {
        target: global
        onButtonPressDown: if (!done.covered) done.close(false)
    }
    Timer {
        interval: 10 * 60 * 1000
        running: true
        onTriggered: {
            done.late = true
            if (!done.covered)
                done.giveUp()
        }
    }
}
