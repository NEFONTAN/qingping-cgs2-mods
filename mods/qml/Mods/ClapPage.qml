import QtQuick 2.14
import Qing.Frames 1.0
import Qing.Controls 1.0

// How sharp an ear for claps, with a place to try it.
QChildPage {
    id: page
    title: qsTr("Sensitivity and test")
    property int times: 2 // claps that are tried here: two, three, 0 is either
    property int got: 0   // so many were heard
    readonly property bool deaf: times === 2 && radio.playing && !clap.next

    function heard(n) {
        if (times && times !== n)
            return
        got = n
        forget.restart()
    }
    Component.onCompleted: clap.trying = true
    Component.onDestruction: clap.trying = false

    Connections {
        target: clap
        onHeard: page.heard(2)
        onSkip: page.heard(2)
        onThrice: page.heard(3)
    }
    Timer {
        id: forget
        interval: 2500
        onTriggered: page.got = 0
    }

    QComboBox {
        x: 30
        width: 660
        height: 300
        model: ListModel {
            id: levels
        }
        currentValue: mods.clapLevel
        onCurrentValueChanged: if (currentValue !== "" && currentValue !== mods.clapLevel) mods.clapLevel = currentValue
        Component.onCompleted: {
            var names = [qsTr("Low (noisy room)"), qsTr("Medium"), qsTr("High (quiet claps)")]
            for (var i = 0; i < names.length; i++)
                levels.append({"text": names[i], "value": i})
            height = names.length * 100
        }
    }
    Rectangle {
        x: 30
        y: 320
        width: 660
        height: 240
        radius: 32
        color: page.got ? "#0A3D1E" : "#101010"
        border.width: 3
        border.color: page.got ? "#00C853" : "#333333"
        Column {
            anchors.centerIn: parent
            spacing: 12
            QText {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 44
                color: page.got ? "#00C853" : "white"
                text: page.got ? qsTr("Heard!") : page.deaf ? qsTr("The radio is playing")
                      : page.times === 3 ? qsTr("Clap three times") : page.times === 2 ? qsTr("Clap twice")
                      : qsTr("Clap 2 or 3 times")
            }
            QText {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 26
                opacity: 0.5
                text: page.got ? (page.got === 3 ? qsTr("three claps") : qsTr("two claps"))
                      : page.deaf ? qsTr("claps are not heard") : qsTr("listening…")
            }
        }
    }
}
