import QtQuick 2.0
import Qing.Frames 1.0
import Qing.Controls 1.0

QPage {
    id: control
    title: qsTr("Changing screens")
    // one way of changing at a time: by the clock or by two claps
    readonly property int by: mods.clapOn ? 2 : mods.swapOn ? 1 : 0
    readonly property var targets: [[0, qsTr("Second screen")], [1, qsTr("Standard saver")], [2, qsTr("Night saver")]]
    readonly property var times: [[5, qsTr("5 seconds")], [10, qsTr("10 seconds")], [15, qsTr("15 seconds")],
                                  [20, qsTr("20 seconds")], [25, qsTr("25 seconds")], [30, qsTr("30 seconds")],
                                  [45, qsTr("45 seconds")], [60, qsTr("1 minute")], [120, qsTr("2 minutes")],
                                  [300, qsTr("5 minutes")]]

    function label(options, value) {
        for (var i = 0; i < options.length; i++)
            if (options[i][0] === value)
                return options[i][1]
        return ""
    }
    function choose(title, key, options) {
        control.mainStackView.push(choice, {"title": title, "key": key, "options": options})
    }

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        Flickable {
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: column.height + 30
            Column {
                id: column
                x: 30
                width: 660
                spacing: 16
                Segmented {
                    width: parent.width
                    labels: [qsTr("Do not change"), qsTr("By time"), qsTr("By clap")]
                    values: [0, 1, 2]
                    value: control.by
                    onPicked: {
                        mods.swapOn = choice === 1
                        mods.clapOn = choice === 2
                    }
                }
                QOptionItem {
                    width: parent.width
                    visible: control.by > 0
                    name: qsTr("Change to")
                    childText: control.label(control.targets, mods.swapTo)
                    onClicked: control.choose(name, "swapTo", control.targets)
                }
                QOptionItem {
                    width: parent.width
                    visible: control.by === 1
                    name: qsTr("First screen time")
                    childText: control.label(control.times, mods.swapFirst)
                    onClicked: control.choose(name, "swapFirst", control.times)
                }
                QOptionItem {
                    width: parent.width
                    visible: control.by === 1
                    name: mods.swapTo === 0 ? qsTr("Second screen time") : qsTr("Screen saver time")
                    childText: control.label(control.times, mods.swapSecond)
                    onClicked: control.choose(name, "swapSecond", control.times)
                }
                QOptionItem {
                    width: parent.width
                    visible: control.by === 1
                    name: qsTr("Pause after a touch")
                    childText: control.label(control.times, mods.swapPause)
                    onClicked: control.choose(name, "swapPause", control.times)
                }
                QOptionItem {
                    width: parent.width
                    visible: control.by === 2
                    name: qsTr("Sensitivity and test")
                    childText: [qsTr("Low"), qsTr("Medium"), qsTr("High")][mods.clapLevel] || ""
                    onClicked: control.mainStackView.push(ear)
                }
                QSwitchItem {
                    width: parent.width
                    visible: control.by === 2
                    text: qsTr("Wake a dark screen")
                    checked: mods.clapWake
                    onCheckedChanged: if (checked !== mods.clapWake) mods.clapWake = checked
                }
                QText {
                    x: 10
                    width: 640
                    wrapMode: Text.WordWrap
                    font.pixelSize: 24
                    opacity: 0.5
                    text: qsTr("Only the main screen changes. Settings, alarms and the over-limit window are not interrupted")
                          + (control.by === 2 ? ".\n" + qsTr("Two claps change the screen. Sound is not recorded; claps are not heard while the radio or a ring plays.") : "")
                }
            }
        }
    }

    Component {
        id: ear
        ClapPage {
            onExited: control.mainStackView.pop()
        }
    }

    Component {
        id: choice
        QChildPage {
            id: page
            property string key
            property var options: []
            onExited: control.mainStackView.pop()
            // what "Change to" leads to: the second screen or the saver chosen for day or night
            function preview() {
                if (mods.swapTo === 0) {
                    control.mainStackView.push(secondPreview)
                    return
                }
                saverPreview.on = true
                saverPreview.night = mods.swapTo === 2
                screenManager.previewScreenSaver()
            }
            QButton {
                id: show
                visible: page.key === "swapTo"
                x: 30
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 24
                width: 660
                height: 80
                radius: 24
                text: qsTr("Preview")
                onClicked: page.preview()
            }
            QFlickable {
                anchors.fill: parent
                anchors.bottomMargin: show.visible ? 120 : 0
                clip: true
                contentWidth: width
                contentHeight: page.options.length * 100 + 10
                QComboBox {
                    x: 30
                    width: 660
                    height: page.options.length * 100
                    model: ListModel {
                        id: rows
                    }
                    currentValue: mods[page.key]
                    onCurrentValueChanged: {
                        if (currentValue === "" || currentValue === mods[page.key])
                            return
                        mods[page.key] = currentValue
                        if (page.key !== "swapTo") // that one stays open: what was chosen can be looked at
                            Qt.callLater(control.mainStackView.pop)
                    }
                    Component.onCompleted: {
                        for (var i = 0; i < page.options.length; i++)
                            rows.append({"text": page.options[i][1], "value": page.options[i][0]})
                        height = page.options.length * 100
                    }
                }
            }
        }
    }

    Component {
        id: secondPreview
        Item {
            Rectangle {
                anchors.fill: parent
                color: "black"
            }
            Loader {
                anchors.fill: parent
                source: "qrc:/Main/Views/Summary/SummaryView.qml"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: control.mainStackView.pop()
            }
        }
    }
}
