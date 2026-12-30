import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Controls 1.0
import Qing.Snow 1.0
import "qrc:/Main/Views/Summary"

Item {
    id: control
    anchors.fill: parent
    z: mods.liveSky && lower !== 5 ? -1 : 0 // the living sky lies behind the factory's date and clock

    property int lower: mods.secondLower
    readonly property bool forecast: lower === 1 || lower === 2
    // over the sky the boxes are dark, so that the figures stand out from it
    readonly property color box: mods.liveSky ? "#47000000" : "#1AFFFFFF"
    readonly property var cards: {
        if (lower === 3)
            return mods.marketOn && mods.marketCards ? mods.marketCards.split(",") : []
        if (lower !== 0)
            return []
        var list = mods.secondCards ? mods.secondCards.split(",") : []
        if (mods.secondCards === "aqi,uv" && locationController.weatherData.hasDriving)
            list.push("driving")
        return mods.marketOn ? list : list.filter(function (id) { return !market.has(id) })
    }
    readonly property bool noWeather: cards.length > 3     // then the cards take the weather's place
    property var columns: []
    readonly property var outdoor: outside.found
    Outdoor {
        id: outside
        running: control.cards.indexOf("ohumi") >= 0 || control.cards.indexOf("opm25") >= 0
    }

    function sensor(s, name) {
        var preparing = s.state === AirState.PreparingState
        return [name, preparing ? (s.remainingTimeString || "0") : s.valueString, s.evalutionColor]
    }

    function describe(id) {
        var w = locationController.weatherData
        var narrow = cards.length === 3 || cards.length > 4
        if (market.has(id)) {
            var q = market.quotes[id]
            return [market.name(id), q ? q[0] : "- -", !q || q[1] === 0 ? "#808080" : q[1] > 0 ? "#00e400" : "#ff4848"]
        }
        switch (id) {
        case "uv":
            return [narrow ? qsTr("UV") : qsTr("UV outdoors"), w.isValid ? w.uv : "- -", w.uvColor]
        case "aqi":
            return [narrow ? qsTr("AQI") : qsTr("AQI outdoors"), w.isValid ? w.aqi : "- -", w.aqiColor]
        case "ohumi":
            return [narrow ? qsTr("Humid. out") : qsTr("Humidity outdoors"),
                    outdoor.humidity !== undefined ? outdoor.humidity + "%" : "- -", "#808080"]
        case "opm25":
            return [narrow ? qsTr("PM2.5 out") : qsTr("PM2.5 outdoors"),
                    outdoor.pm25 !== undefined ? outdoor.pm25 : "- -", w.aqiColor]
        case "driving":
            return [qsTr("No-Driving"), w.noDriving === "None" ? qsTr("None") : w.noDriving, "green"]
        case "co2":
            return sensor(airdataController.airCO2, "CO2")
        case "temp":
            return sensor(airdataController.airTEMP, qsTr("Home %1").arg(airdataController.airTEMP.unitString))
        case "humi":
            return sensor(airdataController.airHUMI,
                          airdataController.airHUMI.name + " " + airdataController.airHUMI.unitString)
        case "pm25":
            return sensor(airdataController.airPM25, "PM2.5")
        case "pm10":
            return sensor(airdataController.airPM10, "PM10")
        case "tvoc":
            return sensor(airdataController.airTVOC, "eTVOC")
        case "noise":
            return sensor(airdataController.airNoise, airdataController.airNoise.name)
        }
        return [id, "- -", "green"]
    }

    function dayMonth(text) {
        var p = text.split("/")
        return p.length === 2 ? p[1] + "." + ("0" + p[0]).slice(-2) : text
    }

    function collect() {
        var out = []
        if (lower === 1) {
            var hours = locationController.weatherFHList
            var hour = new Date().getHours(), first = 0
            for (var k = 0; k < hours.length && k < 12; k++) {
                if (parseInt(hours[k].timeString, 10) === hour) {
                    first = k
                    break
                }
            }
            var step = hours.length - first >= 9 ? 2 : 1
            for (var i = first; i < hours.length && out.length < 5; i += step)
                out.push([i === first ? qsTr("Now") : hours[i].timeString, hours[i].skycon, hours[i].temperature, ""])
        } else if (lower === 2) {
            var days = locationController.weatherFDList
            for (var j = 0; j < days.length && out.length < 5; j++)
                out.push([j === 0 ? qsTr("Today") : dayMonth(days[j].dateString), days[j].daySkycon,
                          days[j].maximumTemperature, days[j].minimumTemperature])
        }
        columns = out
    }

    function fetch() {
        if (forecast || lower === 4)
            locationController.getWeatherForecast()
    }

    Component.onCompleted: {
        collect()
        fetch()
    }
    onLowerChanged: {
        collect()
        fetch()
    }

    Connections {
        target: locationController
        onGetWeatherForecastFinished: control.collect()
    }

    Timer {
        interval: 60 * 1000
        running: control.lower === 1
        repeat: true
        onTriggered: control.collect()
    }

    Timer {
        // half an hour, or a minute while there is no forecast yet
        interval: (control.lower === 4 ? locationController.weatherFDList : control.columns).length ? 30 * 60 * 1000 : 60 * 1000
        running: control.forecast || control.lower === 4
        repeat: true
        onTriggered: control.fetch()
    }

    Loader { // the sky outside, moving, under everything here
        active: mods.liveSky && control.lower !== 5
        source: "qrc:/Mods/LiveWeather.qml"
    }

    Loader { // "Daily table": the days have the whole lower half
        x: 30
        y: 350
        active: control.lower === 4
        source: "qrc:/Mods/DayBars.qml"
    }

    Item {
        x: 30
        y: control.forecast ? 350 : 360
        width: 660
        height: 150
        visible: !control.noWeather && control.lower !== 4 && control.lower !== 5

        QMouseArea {
            onClick: openPage("qrc:/Forecast/Weather/WeatherPage.qml")
        }
        Rectangle {
            anchors.fill: parent
            color: control.box
            radius: 20
        }
        RowLayout {
            anchors.fill: parent
            spacing: 30
            WeatherCard {
                Layout.preferredWidth: 200
                Layout.fillHeight: true
            }
            LocationCard {
                Layout.preferredWidth: 200
                Layout.fillHeight: true
            }
            TempertureCard {
                Layout.preferredWidth: 200
                Layout.fillHeight: true
            }
        }
    }

    QText {
        x: 30
        y: 600
        width: 660
        visible: control.lower === 3 && !mods.marketOn
        horizontalAlignment: Text.AlignHCenter
        opacity: 0.5
        text: qsTr("Rates and quotes are switched off in \"Privacy\"")
    }

    Repeater {
        model: control.cards.length
        delegate: Card {
            readonly property string sensorId: control.cards[index] || ""
            readonly property var shown: control.describe(sensorId)
            readonly property int inRow: control.noWeather ? (control.cards.length === 4 ? 2 : 3) : control.cards.length
            width: (660 - 30 * (inRow - 1)) / inRow
            height: 150
            x: 30 + (index % inRow) * (width + 30)
            y: control.noWeather ? 360 + Math.floor(index / inRow) * 180 : 540
            name: shown[0]
            text: shown[1]
            color: shown[2]
            // rates have no line: their figures are long, and the colour of the card says up or down already
            hideLevelLine: sensorId === "driving" || sensorId === "ohumi" || market.has(sensorId)
            itemHorizontalCenterOffset: hideLevelLine ? 0 : inRow === 3 ? 22 : 12
            clickable: sensorId === "aqi"
            onClicked: if (sensorId === "aqi") openPage("qrc:/Forecast/AQI/AQIPage.qml")
        }
    }

    Loader { // "HTC Home": the whole screen under the top line, over the factory's date and clock
        anchors.fill: parent
        z: 1
        active: control.lower === 5
        source: "qrc:/Mods/HtcView.qml"
    }

    Item {
        x: 30
        y: 520
        width: 660
        height: 170
        visible: control.forecast

        Rectangle {
            anchors.fill: parent
            color: control.box
            radius: 20
        }
        QMouseArea {
            onClick: openPage("qrc:/Forecast/Weather/WeatherPage.qml")
        }
        QText {
            anchors.centerIn: parent
            visible: control.columns.length === 0
            opacity: 0.5
            text: qsTr("No forecast yet")
        }
        Row {
            anchors.centerIn: parent
            Repeater {
                model: control.columns.length
                delegate: Column {
                    readonly property var day: control.columns[index] || ["", "", "", ""]
                    readonly property bool hasLow: day[3] !== ""
                    width: 128
                    spacing: hasLow ? 0 : 6
                    QText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: 26
                        opacity: 0.5
                        text: day[0]
                    }
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: hasLow ? 42 : 56
                        height: width
                        fillMode: Image.PreserveAspectFit
                        source: day[1] ? "qrc:/main/weather/" + day[1].toLowerCase() + ".png" : ""
                    }
                    QNumber {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: hasLow ? 40 : 52
                        text: day[2] + "°"
                    }
                    QNumber {
                        visible: hasLow
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: 30
                        opacity: 0.5
                        text: day[3] + "°"
                    }
                }
            }
        }
    }
}
