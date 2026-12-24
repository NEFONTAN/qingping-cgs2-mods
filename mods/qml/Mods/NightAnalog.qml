import QtQuick 2.0
import Qing.Controls 1.0
import Qing.Snow 1.0

Item {
    id: control
    width: 720
    height: 720
    property var now: new Date()
    property bool editing: false
    readonly property var region: Qt.locale(global.language === Global.LANG_RU ? "ru_RU" : "en_US")
    readonly property var places: [[360, 225, 128], [225, 360, 128], [495, 360, 128], [360, 495, 128],
                                   [64, 64, 112], [656, 64, 112], [64, 656, 112], [656, 656, 112]]
    readonly property var chosen: mods.dialPlaces.split(",")

    Outdoor {
        id: outside
        running: control.chosen.indexOf("ohumi") >= 0 || control.chosen.indexOf("opm25") >= 0
    }

    function sensor(s, label) {
        return [s.state === AirState.PreparingState ? (s.remainingTimeString || "0") : s.valueString, label]
    }
    function read(id) {
        var w = locationController.weatherData, o = outside.found
        switch (id) {
        case "date":
            return [String(now.getDate()), now.toLocaleDateString(region, "ddd").replace(/\./g, "")]
        case "temp":
            return sensor(airdataController.airTEMP, airdataController.airTEMP.unitString)
        case "humi":
            return sensor(airdataController.airHUMI, airdataController.airHUMI.unitString)
        case "co2":
            return sensor(airdataController.airCO2, "CO2")
        case "pm25":
            return sensor(airdataController.airPM25, "PM2.5")
        case "pm10":
            return sensor(airdataController.airPM10, "PM10")
        case "tvoc":
            return sensor(airdataController.airTVOC, "eTVOC")
        case "noise":
            return sensor(airdataController.airNOISE, "dB")
        case "outtemp":
            return [w.isValid ? w.temperature + "°" : "- -", qsTr("outside")]
        case "aqi":
            return [w.isValid ? String(w.aqi) : "- -", "AQI"]
        case "ohumi":
            return [o.humidity !== undefined ? o.humidity + "%" : "- -", qsTr("outside")]
        case "opm25":
            return [o.pm25 !== undefined ? String(o.pm25) : "- -", qsTr("PM2.5 out")]
        }
        return null
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
    }
    Repeater {
        model: 8
        delegate: Rectangle {
            readonly property var place: control.places[index]
            readonly property var shown: control.read(control.chosen[index])
            visible: shown !== null
            width: place[2]
            height: place[2]
            x: place[0] - width / 2
            y: place[1] - height / 2
            radius: width / 2
            color: "transparent"
            border.color: "#4a0808"
            border.width: 4
            Column {
                anchors.centerIn: parent
                spacing: -6
                QNumber {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "#ff2020"
                    font.pixelSize: place[2] > 120 ? 48 : 42
                    text: shown ? shown[0] : ""
                }
                QText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "#a81414"
                    font.pixelSize: 22
                    text: shown ? shown[1] : ""
                }
            }
        }
    }
    NightDial {
        x: 20
        y: 20
        width: 680
        height: 680
        now: control.now
        handStyle: mods.dialHands
        handsOpacity: control.editing ? 0.3 : 1
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: control.now = new Date()
    }
}
