import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Frames 1.0
import Qing.Controls 1.0
import "qrc:/Modules/Screen"

// "Second screen": what is at the bottom of it, the cards, and a preview.
QPage {
    id: control

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 30
            anchors.rightMargin: 30
            anchors.bottomMargin: 16
            spacing: 12
            QCategoryItem {
                text: qsTr("At the bottom")
            }
            ScreenSaverComboBox {
                Layout.fillWidth: true
                Layout.fillHeight: true
                plainValues: [1, 2]
                model: ListModel {
                    ListElement {
                        text: qsTr("Cards")
                        value: 0
                    }
                    ListElement {
                        text: qsTr("Hourly forecast")
                        value: 1
                    }
                    ListElement {
                        text: qsTr("Daily forecast")
                        value: 2
                    }
                    ListElement {
                        text: qsTr("Rates and quotes")
                        value: 3
                    }
                }
                currentValue: mods.secondLower
                onCurrentValueChanged: if (currentValue !== mods.secondLower) mods.secondLower = currentValue
                onEdit: function (value) {
                    mods.secondLower = value
                    if (value === 0)
                        control.mainStackView.push(cardsPage)
                    else if (value === 3)
                        control.mainStackView.push(marketPage)
                }
            }
            QButton {
                Layout.fillWidth: true
                Layout.preferredHeight: 80
                radius: 24
                text: qsTr("Preview")
                onClicked: control.mainStackView.push(previewPage)
            }
        }
    }

    Component {
        id: cardsPage
        QChildPage {
            title: qsTr("On the cards")
            onExited: control.mainStackView.pop(null)
            QFlickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: column.height + 20
                Column {
                    id: column
                    x: 30
                    width: 660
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
            onExited: control.mainStackView.pop(null)
            QFlickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: rates.height + 20
                Column {
                    id: rates
                    x: 30
                    width: 660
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

    Component {
        id: previewPage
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
