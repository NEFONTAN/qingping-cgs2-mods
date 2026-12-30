import QtQuick 2.0
import Qing.Frames 1.0
import Qing.Controls 1.0

// "Second screen": the gallery of what stands at its bottom, and the settings of each.
QPage {
    id: control

    property bool direct: false // opened from the carousel's "Set up": "back" leads to the main screen again

    function open(kind) {
        mainStackView.push(kind === 3 ? marketPage : kind === 0 ? cardsPage : forecastPage)
    }
    function back() {
        if (direct)
            exited()
        else
            mainStackView.pop(null)
    }
    Component.onCompleted: {
        var kind = setupRequest.kind
        if (kind < 0)
            return
        setupRequest.kind = -1
        title = qsTr("Second screen")
        direct = true
        open(kind)
    }

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        Carousel {
            embedded: true
            // not when only the settings of one look are wanted: known a moment later
            Component.onCompleted: Qt.callLater(function () { if (!control.direct) show("second") })
            onSetup: control.open(kind)
        }
    }

    Component {
        id: forecastPage
        QChildPage {
            title: qsTr("Forecast")
            onExited: control.back()
            Item { // the screen as it will be
                x: 195
                width: 330
                height: 330
                Item {
                    width: 720
                    height: 720
                    scale: 330 / 720
                    transformOrigin: Item.TopLeft
                    clip: true
                    Rectangle { anchors.fill: parent; color: "black" }
                    Snapshot {
                        stamp: mods.secondLower + "," + mods.liveSky
                        instant: true // a choice just made is on the picture at once
                        content: Component {
                            Loader {
                                width: 720
                                height: 720
                                source: "qrc:/Main/Views/Summary/SummaryView.qml"
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: "#5a5a5a"
                    border.width: 2
                    radius: 14
                }
                MouseArea { // a tap on the picture takes it as it is and goes back, as "back" does
                    anchors.fill: parent
                    onClicked: control.back()
                }
            }
            Column {
                x: 30
                y: 346
                width: 660
                spacing: 16
                Segmented {
                    width: parent.width
                    labels: [qsTr("By hours"), qsTr("By days"), qsTr("Table")]
                    values: [1, 2, 4]
                    value: mods.secondLower
                    onPicked: {
                        mods.forecastKind = choice
                        mods.secondLower = choice
                    }
                }
                QSwitchItem {
                    width: parent.width
                    text: qsTr("Live weather behind")
                    checked: mods.liveSky
                    onCheckedChanged: if (checked !== mods.liveSky) mods.liveSky = checked
                }
            }
        }
    }

    Component {
        id: cardsPage
        QChildPage {
            title: qsTr("On the cards")
            onExited: control.back()
            QFlickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: column.height + 20
                Column {
                    id: column
                    x: 30
                    width: 660
                    QSwitchItem {
                        width: parent.width
                        text: qsTr("Live weather behind")
                        checked: mods.liveSky
                        onCheckedChanged: if (checked !== mods.liveSky) mods.liveSky = checked
                    }
                    QNoticeItem {
                        width: parent.width
                        implicitHeight: 80
                        text: qsTr("Up to three under the weather, four to six instead of it")
                    }
                    QComboBox {
                        width: parent.width
                        height: 1100
                        onCountChanged: height = count * 100
                        Component.onCompleted: if (mods.marketOn) // rates can stand among the cards too
                                                   market.list.forEach(function (item) { model.append({"text": item[1], "value": item[0]}) })
                        isSwitchItem: true
                        multiSelect: true
                        minCount: 1
                        maxCount: 6
                        currentValue: mods.secondCards.split(",")
                        onCurrentValueChanged: if (currentValue && currentValue.join) mods.secondCards = currentValue.join(",")
                        model: ListModel {
                            ListElement {
                                text: qsTr("UV outdoors")
                                value: "uv"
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
                            ListElement {
                                text: "CO2"
                                value: "co2"
                            }
                            ListElement {
                                text: qsTr("Temperature at home")
                                value: "temp"
                            }
                            ListElement {
                                text: qsTr("Humidity at home")
                                value: "humi"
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
                        }
                    }
                }
            }
        }
    }

    Component {
        id: marketPage
        QChildPage {
            title: qsTr("Rates and quotes")
            onExited: control.back()
            QFlickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: rates.height + 20
                Column {
                    id: rates
                    x: 30
                    width: 660
                    QSwitchItem {
                        width: parent.width
                        text: qsTr("Live weather behind")
                        checked: mods.liveSky
                        onCheckedChanged: if (checked !== mods.liveSky) mods.liveSky = checked
                    }
                    QNoticeItem {
                        width: parent.width
                        implicitHeight: 80
                        text: mods.marketOn ? qsTr("Up to three under the weather, four to six instead of it")
                                            : qsTr("First switch on \"Rates and quotes\" in \"Privacy\"")
                    }
                    QComboBox {
                        width: parent.width
                        onCountChanged: height = count * 100
                        visible: mods.marketOn
                        isSwitchItem: true
                        multiSelect: true
                        minCount: 1
                        maxCount: 6
                        model: ListModel {
                            id: rows
                        }
                        Component.onCompleted: {
                            market.list.forEach(function (item) { rows.append({"text": item[1], "value": item[0]}) })
                            currentValue = mods.marketCards.split(",")
                        }
                        onCurrentValueChanged: if (currentValue && currentValue.join) mods.marketCards = currentValue.join(",")
                    }
                }
            }
        }
    }
}
