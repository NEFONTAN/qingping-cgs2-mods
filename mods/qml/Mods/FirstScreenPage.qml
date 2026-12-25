import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Frames 1.0
import Qing.Controls 1.0
import "qrc:/Modules/Screen"

// "First screen": the view, which readings go to its places, and a preview.
QPage {
    id: control
    property var names: [] // the views' names, in the order of mods.mainView
    readonly property var readings: [["time", qsTr("Clock")], ["co2", "CO2"], ["temp", qsTr("Temperature")], ["humi", qsTr("Humidity")],
                                     ["pm25", "PM2.5"], ["pm10", "PM10"], ["tvoc", "eTVOC"], ["noise", qsTr("Noise")]]

    // the readings "Large names" shows now: the chosen ones, or the factory seven in the factory's order
    function largeList() {
        if (mods.largeSet)
            return mods.largeSet.split(",")
        return global.getDataPageSensors().map(function (name) { return control.sensorIds[name] })
    }
    readonly property var sensorIds: ({"airCO2": "co2", "airTEMP": "temp", "airHUMI": "humi", "airPM25": "pm25",
                                       "airPM10": "pm10", "airTVOC": "tvoc", "airNoise": "noise"})

    // a reading already shown elsewhere changes places with the one it replaces
    function put(kind, place, id) {
        var list = mods.places(kind), other = list.indexOf(id)
        if (other >= 0)
            list[other] = list[place]
        list[place] = id
        mods.setPlaces(kind, list)
    }

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        ScreenSaverComboBox {
            x: 30
            width: 660
            anchors.top: parent.top
            anchors.bottom: show.top
            anchors.bottomMargin: 12
            clip: true
            plainValues: [0]
            model: ListModel {
                id: views
            }
            function fill() {
                for (var i = 0; i < control.names.length; i++)
                    views.append({"text": control.names[i], "value": i})
            }
            Component.onCompleted: fill()
            currentValue: mods.mainView
            onCurrentValueChanged: if (currentValue !== mods.mainView) mods.mainView = currentValue
            onEdit: function (value) {
                mods.mainView = value
                if (value === 1)
                    control.mainStackView.push(largePage)
                else if (value > 1) // the right edge of a row reports an edit even without the icon
                    control.mainStackView.push(placesPage, {"kind": value})
            }
        }
        QButton {
            id: show
            x: 30
            width: 660
            height: 80
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            radius: 24
            text: qsTr("Preview")
            onClicked: control.mainStackView.push(previewPage)
        }
    }

    Component {
        id: largePage
        QChildPage {
            title: control.names[1]
            onExited: control.mainStackView.pop()
            QFlickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: large.height + 20
                Column {
                    id: large
                    x: 30
                    width: 660
                    QNoticeItem {
                        width: parent.width
                        implicitHeight: 92
                        text: qsTr("Choose up to seven. Tap one on the screen itself to make it big")
                    }
                    QComboBox {
                        width: parent.width
                        height: 800
                        isSwitchItem: true
                        multiSelect: true
                        minCount: 1
                        maxCount: 7
                        currentValue: control.largeList()
                        onCurrentValueChanged: {
                            if (!currentValue || !currentValue.join
                                    || currentValue.join(",") === control.largeList().join(","))
                                return
                            if (!mods.largeSet) // the big one stays the one the factory screen has now
                                mods.largeMain = control.sensorIds[global.currentSensorNameOfDataPage] || "co2"
                            mods.largeSet = currentValue.join(",")
                        }
                        model: ListModel {
                            ListElement {
                                text: qsTr("Clock")
                                value: "time"
                            }
                            ListElement {
                                text: "CO2"
                                value: "co2"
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
                                text: qsTr("Noise")
                                value: "noise"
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
                        }
                    }
                }
            }
        }
    }

    Component {
        id: placesPage
        QChildPage {
            id: placesRoot
            property int kind: 2
            readonly property real shrink: 450 / 720
            title: control.names[kind]
            onExited: control.mainStackView.pop()
            Item {
                anchors.fill: parent
                Item {
                    x: 135
                    width: 450
                    height: 450
                    Item {
                        width: 720
                        height: 720
                        scale: placesRoot.shrink
                        transformOrigin: Item.TopLeft
                        BigView {
                            id: preview
                            kind: placesRoot.kind
                        }
                        Loader {
                            width: 720
                            height: 72
                            source: "qrc:/Main/Header/HeaderBar.qml"
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        border.color: "#4a4a4a"
                        border.width: 2
                        radius: 14
                    }
                }
                Repeater {
                    model: preview.rects
                    delegate: Item {
                        x: 135 + modelData[0] * placesRoot.shrink
                        y: modelData[1] * placesRoot.shrink
                        width: modelData[2] * placesRoot.shrink
                        height: modelData[3] * placesRoot.shrink
                        Rectangle {
                            x: placesRoot.kind === 4 ? -22 : -30
                            anchors.verticalCenter: parent.verticalCenter
                            width: 52
                            height: 52
                            radius: 26
                            color: "#3d8bff"
                            border.color: "white"
                            border.width: 3
                            QText { anchors.centerIn: parent; font.pixelSize: 30; text: index + 1 }
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.leftMargin: placesRoot.kind === 4 ? -8 : -30
                            onClicked: control.mainStackView.push(pickPage, {"kind": placesRoot.kind, "place": index})
                        }
                    }
                }
                QText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 462
                    font.pixelSize: 26
                    opacity: 0.5
                    text: qsTr("Tap a place to choose a reading")
                }
                QButton {
                    x: 30
                    y: 508
                    width: 660
                    height: 80
                    radius: 24
                    text: qsTr("Preview")
                    onClicked: control.mainStackView.push(previewPage)
                }
            }
        }
    }

    Component {
        id: pickPage
        QChildPage {
            id: pick
            property int kind: 2
            property int place: 0
            title: qsTr("What to show in place %1").arg(place + 1)
            onExited: control.mainStackView.pop()
            QFlickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: column.height + 20
                Column {
                    id: column
                    x: 30
                    spacing: 20
                    Repeater {
                        model: control.readings
                        Rectangle {
                            readonly property int shownAt: mods.places(pick.kind).indexOf(modelData[0])
                            width: 660
                            height: 80
                            radius: 24
                            color: "#1AFFFFFF"
                            opacity: press.pressed ? 0.5 : 1
                            QText { x: 30; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] }
                            QText {
                                visible: shownAt >= 0 && shownAt !== pick.place
                                anchors.right: parent.right
                                anchors.rightMargin: 30
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: 26
                                opacity: 0.5
                                text: qsTr("in place %1").arg(shownAt + 1)
                            }
                            Image {
                                visible: shownAt === pick.place
                                anchors.right: parent.right
                                anchors.rightMargin: 30
                                anchors.verticalCenter: parent.verticalCenter
                                source: "qrc:/common/checked.png"
                            }
                            MouseArea {
                                id: press
                                anchors.fill: parent
                                onClicked: {
                                    control.put(pick.kind, pick.place, modelData[0])
                                    control.mainStackView.pop()
                                }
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
                source: "qrc:/Main/Views/AirDatas/AirDatasView.qml"
            }
            Loader {
                width: 720
                height: 72
                source: "qrc:/Main/Header/HeaderBar.qml"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: control.mainStackView.pop()
            }
        }
    }
}
