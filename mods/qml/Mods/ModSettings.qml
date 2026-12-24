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
    property int mainView: 0
    property int ownSaver: 0
    property bool nightEnabled: false
    property int nightFrom: 1380
    property int nightTo: 420
    property int nightSaver: 101       // a factory saver's number, or 100 + ownSaver
    property string dialPlaces: "date,temp,co2,humi,none,none,none,none"
    property int dialHands: 2
    property int secondLower: 0
    property string secondCards: "aqi,uv" // factory pair; see SecondLower.qml for the names
    property bool pctInside: false
    property int pmMode: 0
    property int chargeMode: 0
}
