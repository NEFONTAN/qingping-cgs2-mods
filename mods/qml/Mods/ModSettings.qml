import QtQuick 2.0
import Qt.labs.settings 1.0

Settings {
    fileName: "/data/etc/mods.ini"
    category: "mods"

    property int alarmSeconds: 10
    property bool quietEnabled: false
    property int quietFrom: 1380
    property int quietTo: 480
    property int minBrightness: 0
    property int mainView: 0 // 0 factory, 1 large names, 2 three rows, 3 one large and two small, 4 six tiles
    property int ownSaver: 0
    property bool nightEnabled: false
    property int nightFrom: 1380
    property int nightTo: 420
    property int nightSaver: 101 // a factory saver's number, or 100 + ownSaver
    property string dialPlaces: "date,temp,co2,humi,none,none,none,none"
    property int dialHands: 2
    property int secondLower: 0
    property string secondCards: "aqi,uv" // factory pair; see SecondLower.qml for the names
    property bool pctInside: false
    property int pmMode: 0
    property int chargeMode: 0
    // New settings go at the end. At the first key missing from the file Qt writes every value it holds, so
    // anything declared below it and not read yet would be saved as its default.
    property string rowPlaces: "co2,temp,humi"
    property string topPlaces: "co2,temp,humi"
    property string sixPlaces: "co2,temp,humi,pm25,pm10,tvoc"

    // the readings of a first screen with places (mainView 2, 3 or 4), place 1 first
    function places(kind) {
        return (kind === 4 ? sixPlaces : kind === 3 ? topPlaces : rowPlaces).split(",")
    }
    function setPlaces(kind, list) {
        if (kind === 4)
            sixPlaces = list.join(",")
        else if (kind === 3)
            topPlaces = list.join(",")
        else
            rowPlaces = list.join(",")
    }
}
