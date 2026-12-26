import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Snow 1.0

// The first screen's "Weather station": outdoors and a big clock, the week, twelve hours of one reading and a block
// of one to four readings, laid out by their number.
Item {
    id: view
    width: 720
    height: 720
    signal tapped(int airType)

    readonly property var w: locationController.weatherData
    // Monday is 0; looked at again every time the clock on the screen changes
    readonly property int today: datetimeManager.datetimeData.timeStringFormat1 ? (new Date().getDay() + 6) % 7 : 0
    readonly property var ids: mods.stationBlock.split(",").slice(0, 4)

    function sensor(id) {
        switch (id) {
        case "temp": return airdataController.airTEMP
        case "humi": return airdataController.airHUMI
        case "pm25": return airdataController.airPM25
        case "pm10": return airdataController.airPM10
        case "tvoc": return airdataController.airTVOC
        case "noise": return airdataController.airNoise
        }
        return airdataController.airCO2
    }
    function value(id) {
        var s = sensor(id)
        var text = s.state === AirState.PreparingState ? (s.remainingTimeString || "0") : s.valueString
        return id === "temp" ? text + "°" : id === "humi" ? text + "%" : text
    }
    function tone(id) { // temperature and humidity are plain figures, the rest carry the grade's colour
        return id === "temp" || id === "humi" ? "white" : sensor(id).evalutionColor
    }
    function longName(id) {
        return {"temp": qsTr("home temperature"), "humi": qsTr("humidity"), "co2": "CO2, ppm", "pm25": qsTr("dust PM2.5"),
                "pm10": qsTr("dust PM10"), "tvoc": "eTVOC", "noise": qsTr("noise, dB")}[id]
    }
    function shortName(id) {
        return {"temp": qsTr("home"), "humi": qsTr("humidity"), "co2": "CO2", "pm25": "PM2.5", "pm10": "PM10",
                "tvoc": "eTVOC", "noise": qsTr("noise")}[id]
    }

    // weather outside
    Item {
        x: 30
        y: 76
        width: 250
        height: 236
        visible: view.w.isValid
        Image {
            x: 14
            y: 8
            width: 120
            height: 120
            fillMode: Image.PreserveAspectFit
            source: view.w.isValid ? "qrc:/screensaver/weather/" + view.w.skycon.toLowerCase() + ".png" : ""
        }
        QNumber {
            id: outside
            x: 26
            y: 122
            font.pixelSize: 68
            text: view.w.temperature + "°"
        }
        QText {
            x: outside.x + outside.width + 16
            y: 150
            font.pixelSize: 24
            opacity: 0.5
            text: qsTr("outside")
        }
        MouseArea {
            anchors.fill: parent
            onClicked: openPage("qrc:/Forecast/Weather/WeatherPage.qml")
        }
    }

    QNumber {
        anchors.right: parent.right
        anchors.rightMargin: 36
        y: 62
        font.pixelSize: 208
        text: datetimeManager.datetimeData.timeStringFormat1
    }
    QText {
        anchors.right: parent.right
        anchors.rightMargin: 40
        y: 270
        font.pixelSize: 28
        opacity: 0.6
        text: datetimeManager.datetimeData.dateStringFormat1
    }

    Row {
        x: 36
        y: 322
        spacing: 8
        Repeater {
            model: [qsTr("Mon"), qsTr("Tue"), qsTr("Wed"), qsTr("Thu"), qsTr("Fri"), qsTr("Sat"), qsTr("Sun")]
            Rectangle {
                width: 85.7
                height: 50
                radius: 25
                color: index === view.today ? "#00C853" : "#1A1A1A"
                QText {
                    anchors.centerIn: parent
                    font.pixelSize: 25
                    text: modelData
                    color: index === view.today ? "black" : index === 6 ? "#FF5252" : "#C0C0C0"
                }
            }
        }
    }

    StationGraph {
        x: 36
        y: 392
        reading: mods.stationGraph
        title: qsTr("%1, 12 hours").arg({"temp": qsTr("Temp."), "humi": qsTr("Humidity"), "noise": qsTr("Noise")}[reading]
                                        || view.shortName(reading))
        now: view.value(reading)
        nowColor: view.tone(reading)
        onClicked: view.tapped(view.sensor(reading).airType)
    }

    Item {
        id: block
        x: 370
        y: 392
        width: 314
        height: 296
        readonly property int count: view.ids.length

        Rectangle {
            anchors.fill: parent
            radius: 28
            color: "#141414"
            visible: block.count !== 4
        }

        // one reading takes the whole block
        Item {
            anchors.fill: parent
            visible: block.count === 1
            QNumber {
                x: 12
                y: 34
                width: 290
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                font.pixelSize: 168
                color: view.tone(view.ids[0])
                text: view.value(view.ids[0])
            }
            QText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 226
                font.pixelSize: 30
                opacity: 0.55
                text: view.longName(view.ids[0])
            }
            MouseArea {
                anchors.fill: parent
                onClicked: view.tapped(view.sensor(view.ids[0]).airType)
            }
        }

        // two: halves, one above the other
        Rectangle {
            x: 24
            y: 147
            width: 266
            height: 2
            color: "#2A2A2A"
            visible: block.count === 2
        }
        Repeater {
            model: block.count === 2 ? view.ids : []
            Item {
                y: index * 148
                width: 314
                height: 148
                QNumber {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 2
                    font.pixelSize: 96
                    color: view.tone(modelData)
                    text: view.value(modelData)
                }
                QText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 110
                    font.pixelSize: 23
                    opacity: 0.55
                    text: view.longName(modelData)
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: view.tapped(view.sensor(modelData).airType)
                }
            }
        }

        // three: the first big, two below
        Item {
            anchors.fill: parent
            visible: block.count === 3
            QNumber {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
                font.pixelSize: 118
                color: view.tone(view.ids[0])
                text: view.value(view.ids[0])
            }
            QText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 132
                font.pixelSize: 24
                opacity: 0.55
                text: view.longName(view.ids[0])
            }
            MouseArea {
                width: parent.width
                height: 176
                onClicked: view.tapped(view.sensor(view.ids[0]).airType)
            }
            Rectangle {
                x: 24
                y: 176
                width: 266
                height: 2
                color: "#2A2A2A"
            }
            Repeater {
                model: block.count === 3 ? view.ids.slice(1) : []
                Item {
                    x: index * 157
                    y: 190
                    width: 157
                    height: 106
                    QNumber {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: 62
                        color: view.tone(modelData)
                        text: view.value(modelData)
                    }
                    QText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 70
                        font.pixelSize: 22
                        opacity: 0.55
                        text: view.longName(modelData)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: view.tapped(view.sensor(modelData).airType)
                    }
                }
            }
        }

        // four: tiles
        Repeater {
            model: block.count === 4 ? view.ids : []
            Rectangle {
                x: (index % 2) * 162
                y: Math.floor(index / 2) * 153
                width: 152
                height: 143
                radius: 22
                color: "#141414"
                QNumber {
                    x: 6
                    y: 12
                    width: 140
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    font.pixelSize: 68
                    text: view.value(modelData)
                }
                QText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 92
                    font.pixelSize: 23
                    opacity: 0.55
                    text: view.shortName(modelData)
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 126
                    width: 56
                    height: 6
                    radius: 3
                    color: view.sensor(modelData).evalutionColor
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: view.tapped(view.sensor(modelData).airType)
                }
            }
        }
    }
}
