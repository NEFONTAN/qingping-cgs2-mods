import QtQuick 2.0
import Qing.Frames 1.0
import Qing.Controls 1.0

QPage {
    id: control
    title: qsTr("Night clock: dial")

    function put(place, what) {
        var list = mods.dialPlaces.split(",")
        list[place] = what
        mods.dialPlaces = list.join(",")
    }
    function handsName(style) {
        return [qsTr("Dauphine"), qsTr("Thin"), qsTr("Skeleton"), qsTr("Capsules")][style]
    }

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        Item {
            anchors.fill: parent
            readonly property real shrink: 480 / 720

            Item {
                id: holder
                x: 120
                y: 8
                width: 480
                height: 480
                NightAnalog {
                    id: preview
                    scale: 480 / 720
                    transformOrigin: Item.TopLeft
                    editing: true
                }
            }
            Repeater {
                model: 8
                delegate: Item {
                    readonly property var place: preview.places[index]
                    readonly property bool filled: preview.chosen[index] !== "none"
                    width: place[2] * 480 / 720
                    height: width
                    x: holder.x + place[0] * 480 / 720 - width / 2
                    y: holder.y + place[1] * 480 / 720 - height / 2
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.color: parent.filled ? "white" : "#60ffffff"
                        border.width: 3
                    }
                    QText {
                        anchors.centerIn: parent
                        visible: !parent.filled
                        opacity: 0.6
                        font.pixelSize: 40
                        text: "+"
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: control.mainStackView.push(pickPage, {"place": index})
                    }
                    Rectangle {
                        visible: parent.filled
                        x: parent.width - 26
                        y: -8
                        width: 34
                        height: 34
                        radius: 17
                        color: "#333333"
                        border.color: "white"
                        border.width: 2
                        QText {
                            anchors.centerIn: parent
                            font.pixelSize: 24
                            text: "×"
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: control.put(index, "none")
                        }
                    }
                }
            }
            QOptionItem {
                x: 30
                y: 504
                name: qsTr("Hands")
                childText: control.handsName(mods.dialHands)
                onClicked: control.mainStackView.push(handsPage)
            }
        }
    }

    Component {
        id: pickPage
        QChildPage {
            property int place: 0
            title: qsTr("What to show")
            onExited: control.mainStackView.pop(null)
            QFlickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: readings.height + 30
                QComboBox {
                    id: readings
                    x: 30
                    width: 660
                    height: 1300
                    currentValue: mods.dialPlaces.split(",")[place]
                    onCurrentValueChanged: if (currentValue && currentValue !== mods.dialPlaces.split(",")[place])
                                               control.put(place, currentValue)
                    model: ListModel {
                        ListElement {
                            text: qsTr("Empty")
                            value: "none"
                        }
                        ListElement {
                            text: qsTr("Date")
                            value: "date"
                        }
                        ListElement {
                            text: qsTr("Temperature")
                            value: "temp"
                        }
                        ListElement {
                            text: qsTr("Humidity")
                            value: "humi"
                        }
                        ListElement {
                            text: "CO2"
                            value: "co2"
                        }
                        ListElement {
                            text: "PM2.5"
                            value: "pm25"
                        }
                        ListElement {
                            text: "PM10"
                            value: "pm10"
                        }
                        ListElement {
                            text: "eTVOC"
                            value: "tvoc"
                        }
                        ListElement {
                            text: qsTr("Noise")
                            value: "noise"
                        }
                        ListElement {
                            text: qsTr("Outdoor temperature")
                            value: "outtemp"
                        }
                        ListElement {
                            text: qsTr("AQI outdoors")
                            value: "aqi"
                        }
                        ListElement {
                            text: qsTr("Humidity outdoors")
                            value: "ohumi"
                        }
                        ListElement {
                            text: qsTr("PM2.5 outdoors")
                            value: "opm25"
                        }
                    }
                }
            }
        }
    }

    Component {
        id: handsPage
        QChildPage {
            title: qsTr("Hands")
            onExited: control.mainStackView.pop(null)
            QComboBox {
                x: 30
                width: 660
                height: 400
                currentValue: mods.dialHands
                onCurrentValueChanged: if (currentValue !== mods.dialHands) mods.dialHands = currentValue
                model: ListModel {
                    ListElement {
                        text: qsTr("Dauphine")
                        value: 0
                    }
                    ListElement {
                        text: qsTr("Thin")
                        value: 1
                    }
                    ListElement {
                        text: qsTr("Skeleton")
                        value: 2
                    }
                    ListElement {
                        text: qsTr("Capsules")
                        value: 3
                    }
                }
            }
        }
    }
}
