import QtQuick 2.14

// The time as one more reading, with the fields the screens ask of a sensor. The program formats the
// time and the date as chosen in "Date and time".
QtObject {
    readonly property string name: qsTr("Clock")
    readonly property string valueString: datetimeManager.datetimeData.timeStringFormat1
    readonly property string unitString: global.is24HModel ? "" : datetimeManager.datetimeData.apString
    readonly property color evalutionColor: "#8a8a8a"
    readonly property string evalutionDescription: datetimeManager.datetimeData.dateStringFormat1
    readonly property string remainingTimeString: ""
    readonly property int state: 0
    readonly property int airType: 0
}
