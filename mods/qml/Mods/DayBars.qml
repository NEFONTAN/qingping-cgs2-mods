import QtQuick 2.14
import Qing.Controls 1.0

// The daily forecast as bars: each day's coldest to warmest within the whole stretch shown, today's with a dot where
// the temperature is now.
Item {
    id: view
    width: 660
    height: 340

    readonly property var w: locationController.weatherData
    property var days: []
    property real coldest: 0
    property real warmest: 1

    function collect() {
        var list = locationController.weatherFDList, out = [], low = 1000, high = -1000
        var now = new Date()
        for (var i = 0; i < list.length && out.length < 5; i++) {
            var min = Number(list[i].minimumTemperature), max = Number(list[i].maximumTemperature)
            if (isNaN(min) || isNaN(max))
                continue
            var p = list[i].dateString.split("/") // month/day
            var year = now.getFullYear() + (now.getMonth() === 11 && Number(p[0]) === 1 ? 1 : 0)
            var weekday = [qsTr("Sun"), qsTr("Mon"), qsTr("Tue"), qsTr("Wed"), qsTr("Thu"), qsTr("Fri"), qsTr("Sat")]
                          [new Date(year, p[0] - 1, p[1]).getDay()]
            out.push({"name": i === 0 ? qsTr("Today") : weekday || list[i].dateString,
                      "sky": list[i].daySkycon, "min": min, "max": max})
            low = Math.min(low, min)
            high = Math.max(high, max)
        }
        coldest = low
        warmest = Math.max(high, low + 1)
        days = out
    }
    // blue when it freezes, yellow and orange when it is warm
    function tint(t) {
        return t <= -10 ? "#2979FF" : t <= 0 ? "#40C4FF" : t <= 10 ? "#80D8FF" : t <= 18 ? "#69F0AE" : t <= 25 ? "#FFD600"
                                                                                                           : "#FF6D00"
    }
    function place(t) {
        return (Math.max(coldest, Math.min(warmest, t)) - coldest) / (warmest - coldest)
    }

    Component.onCompleted: collect()
    Connections {
        target: locationController
        onGetWeatherForecastFinished: view.collect()
    }

    Rectangle {
        anchors.fill: parent
        color: mods.liveSky ? "#47000000" : "#14FFFFFF"
        radius: 24
    }
    QText {
        anchors.centerIn: parent
        visible: view.days.length === 0
        opacity: 0.5
        text: qsTr("No forecast yet")
    }
    Column {
        y: 12
        Repeater {
            model: view.days
            Item {
                width: 660
                height: 63
                QText {
                    x: 24
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 28
                    text: modelData.name
                }
                Image {
                    x: 160
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 44
                    fillMode: Image.PreserveAspectFit
                    source: modelData.sky ? "qrc:/main/weather/" + modelData.sky.toLowerCase() + ".png" : ""
                }
                QNumber {
                    anchors.right: track.left
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 40
                    opacity: 0.55
                    text: modelData.min + "°"
                }
                Rectangle {
                    id: track
                    x: 300
                    anchors.verticalCenter: parent.verticalCenter
                    width: 260
                    height: 12
                    radius: 6
                    color: "#2A2A2A"
                    Rectangle {
                        x: view.place(modelData.min) * (track.width - 12)
                        width: (view.place(modelData.max) - view.place(modelData.min)) * (track.width - 12) + 12
                        height: 12
                        radius: 6
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: view.tint(modelData.min) }
                            GradientStop { position: 1; color: view.tint(modelData.max) }
                        }
                    }
                    Rectangle {
                        visible: index === 0 && view.w.isValid && !isNaN(Number(view.w.temperature))
                        x: view.place(Number(view.w.temperature)) * (track.width - 18)
                        y: -3
                        width: 18
                        height: 18
                        radius: 9
                        color: "white"
                        border.width: 3
                        border.color: "#141414"
                    }
                }
                QNumber {
                    x: 582
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 40
                    text: modelData.max + "°"
                }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: openPage("qrc:/Forecast/Weather/WeatherPage.qml")
    }
}
