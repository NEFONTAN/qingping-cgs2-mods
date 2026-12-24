import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Frames 1.0
import Qing.Controls 1.0
import "qrc:/Modules/Screen"

QPage {
    id: control
    title: qsTr("Main screens")
    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 30
            anchors.rightMargin: 30
            spacing: 20
            QOptionItem {
                name: qsTr("First screen")
                childText: mods.mainView === 1 ? qsTr("Large names") : qsTr("Default")
                onClicked: control.mainStackView.push(firstPage)
            }
            QCategoryItem {
                text: qsTr("Second screen: at the bottom")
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
                }
                currentValue: mods.secondLower
                onCurrentValueChanged: if (currentValue !== mods.secondLower) mods.secondLower = currentValue
                onEdit: function (value) {
                    mods.secondLower = value
                    if (value === 0)
                        control.mainStackView.push(cardsPage)
                }
            }
            QButton {
                Layout.fillWidth: true
                Layout.preferredHeight: 80
                radius: 24
                text: qsTr("Preview")
                onClicked: control.mainStackView.push(previewPage)
            }
            QSpacer {}
        }
    }

    Component {
        id: firstPage
        QChildPage {
            title: qsTr("First screen")
            onExited: control.mainStackView.pop(null)
            QComboBox {
                x: 30
                width: 660
                height: 200
                model: ListModel {
                    ListElement {
                        text: qsTr("Default")
                        value: 0
                    }
                    ListElement {
                        text: qsTr("Large names")
                        value: 1
                    }
                }
                currentValue: mods.mainView
                onCurrentValueChanged: if (currentValue !== mods.mainView) mods.mainView = currentValue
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
