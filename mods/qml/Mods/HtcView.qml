import QtQuick 2.14
import Qing.Snow 1.0
import Qing.Controls 1.0

// A look of the second screen after the clock of the old HTC phones: flip cards, the weather now and five days
// ahead. It takes the whole screen under the top line, in place of the factory's date and clock.
Item {
    id: page
    width: 720
    height: 720

    readonly property var w: locationController.weatherData
    readonly property var region: Qt.locale(global.language === Global.LANG_RU ? "ru_RU" : "en_US")
    readonly property string sky: w.isValid ? String(w.skycon).toUpperCase() : ""
    readonly property string kind: kindOf(sky)
    readonly property bool night: /NIGHT/.test(sky)
    // the device's weather has no word for thunder that is known of: these are the two that could mean it
    readonly property bool storm: /THUNDER|STORM_RAIN/.test(sky)
    readonly property bool cold: w.isValid && Number(w.temperature) <= -2
    property var now: new Date()
    property var days: []

    function kindOf(text) {
        var s = String(text).toUpperCase()
        return /SNOW/.test(s) ? "snow" : /SLEET/.test(s) ? "sleet" : /RAIN|STORM|THUNDER/.test(s) ? "rain"
            : /FOG|HAZE|DUST|SAND/.test(s) ? "fog" : /PARTLY/.test(s) ? "partly" : /CLOUD/.test(s) ? "cloudy"
            : /WIND/.test(s) ? "wind" : /CLEAR/.test(s) ? "clear" : ""
    }
    function words(k) {
        return {clear: qsTr("Clear"), partly: qsTr("Partly cloudy"), cloudy: qsTr("Cloudy"), rain: qsTr("Rain"),
                snow: qsTr("Snow"), sleet: qsTr("Sleet"), fog: qsTr("Fog"), wind: qsTr("Windy"), "": ""}[k]
    }
    function degrees(value) {
        return value === undefined || value === "" || value === "--" ? "--" : value + "°"
    }
    function dayName(index) {
        if (index < 2)
            return index === 0 ? qsTr("Today") : qsTr("Tomorrow")
        var d = new Date(now.getTime())
        d.setDate(d.getDate() + index)
        var name = d.toLocaleDateString(region, "ddd")
        return name.charAt(0).toUpperCase() + name.slice(1)
    }
    function collect() {
        var list = locationController.weatherFDList, out = []
        for (var i = 0; i < list.length && out.length < 5; i++)
            out.push({sky: list[i].daySkycon, max: list[i].maximumTemperature, min: list[i].minimumTemperature})
        days = out
    }

    Component.onCompleted: {
        collect()
        locationController.getWeatherForecast()
    }
    onKindChanged: greet.restart()
    onStormChanged: greet.restart()
    onColdChanged: greet.restart()
    Connections {
        target: locationController
        onGetWeatherForecastFinished: page.collect()
    }
    Timer {
        // half an hour, or a minute while there is no forecast yet
        interval: page.days.length ? 30 * 60 * 1000 : 60 * 1000
        running: true
        repeat: true
        onTriggered: locationController.getWeatherForecast()
    }
    // the weather and the date move only while the look is really seen: its page in front, the screen lit, nothing
    // laid over it, and not as a card of the gallery
    property bool inFront: false
    readonly property bool active: inFront && visible && screenManager.isScreenOn
                                   && !(typeof swapHost !== "undefined" && swapHost.page && swapHost.page.carouselOpen)
    onActiveChanged: {
        if (active) {
            now = new Date()
            greet.restart()
        } else
            moment.stop()
    }
    Timer {
        interval: 500
        running: page.visible && screenManager.isScreenOn
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var centre = page.mapToItem(null, page.width / 2, page.height / 2)
            page.inFront = centre.x > 0 && centre.x < 720 && centre.y > 0 && centre.y < 720
        }
    }
    Timer { // the date and the names of the days change at midnight
        interval: 20 * 1000
        running: page.active
        repeat: true
        onTriggered: {
            var d = new Date()
            if (d.getDate() !== page.now.getDate())
                page.now = d
        }
    }
    // the weather shows itself when the look comes into sight and every half hour after: else it is still
    Timer { id: greet; interval: 700; onTriggered: if (page.active) moment.play() }
    Timer { interval: 30 * 60 * 1000; running: page.active; repeat: true; onTriggered: moment.play() }

    Rectangle { anchors.fill: parent; color: "black" }
    Item {
        anchors.fill: parent
        QMouseArea {
            onClick: openPage("qrc:/Forecast/Weather/WeatherPage.qml")
        }
    }

    Rectangle {
        x: 30; y: 150; width: 660; height: 312; radius: 30
        gradient: Gradient {
            GradientStop { position: 0; color: "#5b5f66" }
            GradientStop { position: 1; color: "#2c2f34" }
        }
    }
    Rectangle {
        x: 30; y: 482; width: 660; height: 214; radius: 30
        gradient: Gradient {
            GradientStop { position: 0; color: "#4a4e55" }
            GradientStop { position: 1; color: "#2c2f34" }
        }
    }

    // the weather plays between the panels and everything that is read: it does not cover a figure
    WeatherMoment { id: moment; kind: page.kind; storm: page.storm; cold: page.cold; glass: glass }

    readonly property int down: alarmManager.delayedAlarms.length ? 30 : 0
    FlipCard { x: 68; y: 76 + page.down; value: datetimeManager.datetimeData.hourString || "" }
    FlipCard { x: 372; y: 76 + page.down; value: datetimeManager.datetimeData.minuteString || "" }
    WeatherArt { x: 260; y: 256; width: 200; height: 166; kind: page.storm ? "storm" : page.kind; night: page.night }

    Column {
        x: 62; y: 358; spacing: 4
        Text {
            width: 230
            elide: Text.ElideRight
            text: locationController.cityName
            color: "white"; style: Text.Outline; styleColor: "#d0000000"
            font.pixelSize: 38
        }
        Text { text: page.storm ? qsTr("Thunderstorm") : /HAZE/.test(page.sky) ? qsTr("Haze") : /DUST|SAND/.test(page.sky) ? qsTr("Dust") : page.words(page.kind); color: "#e2e5ea"; font.pixelSize: 26; style: Text.Outline; styleColor: "#d0000000" }
    }
    Column {
        anchors.right: parent.right
        anchors.rightMargin: 62
        y: 330
        Text {
            anchors.right: parent.right
            text: {
                var line = page.now.toLocaleDateString(page.region, "ddd, d MMMM")
                return line.charAt(0).toUpperCase() + line.slice(1)
            }
            color: "white"; style: Text.Outline; styleColor: "#d0000000"
            font.pixelSize: 28
        }
        Row {
            anchors.right: parent.right
            spacing: 14
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { anchors.right: parent.right; text: qsTr("max %1").arg(page.degrees(page.w.maximumTemperature)); color: "#e6e7ea"; style: Text.Outline; styleColor: "#d0000000"; font.pixelSize: 22 }
                Text { anchors.right: parent.right; text: qsTr("min %1").arg(page.degrees(page.w.minimumTemperature)); color: "#d0d4da"; font.pixelSize: 22; style: Text.Outline; styleColor: "#d0000000" }
            }
            Text { text: page.w.isValid ? page.degrees(page.w.temperature) : "--"; color: "white"; style: Text.Outline; styleColor: "#d0000000"; font.pixelSize: 76 }
        }
    }

    Item {
        x: 30; y: 482; width: 660; height: 214
        Text {
            anchors.centerIn: parent
            visible: page.days.length === 0
            text: qsTr("No forecast yet")
            color: "#9da1a8"; style: Text.Outline; styleColor: "#d0000000"
            font.pixelSize: 28
        }
        Row {
            anchors.fill: parent
            anchors.margins: 6
            Repeater {
                model: page.days
                Item {
                    width: 648 / 5
                    height: parent.height
                    WeatherArt { anchors.horizontalCenter: parent.horizontalCenter; y: 12; width: 108; height: 92; kind: page.kindOf(modelData.sky) }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 118
                        spacing: 3
                        Text { id: high; text: page.degrees(modelData.max); color: "white"; style: Text.Outline; styleColor: "#d0000000"; font.pixelSize: 28 }
                        Text { anchors.baseline: high.baseline; text: "/" + page.degrees(modelData.min); color: "#8f949c"; style: Text.Outline; styleColor: "#d0000000"; font.pixelSize: 22 }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 162
                        text: page.dayName(index)
                        color: "#c9ccd2"; style: Text.Outline; styleColor: "#d0000000"
                        font.pixelSize: 24
                    }
                }
            }
        }
    }

    Text { // 12-hour clock: which half of the day, as the factory's screen says it
        x: 610
        y: 80 + page.down
        visible: !global.is24HModel
        text: datetimeManager.datetimeData.apString || ""
        color: "#55585e"
        font.pixelSize: 22
    }

    Item { id: glass; anchors.fill: parent } // the icicles, above everything
}
