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
    property int mainView: 0 // 0 factory, 1 large names, 2 three rows, 3 one large and two small, 4 six tiles, 5 station
    property int ownSaver: 0
    property bool nightEnabled: false
    property int nightFrom: 1380
    property int nightTo: 420
    property int nightSaver: 101 // a factory saver's number, or 100 + ownSaver
    property string dialPlaces: "date,temp,co2,humi,none,none,none,none"
    property int dialHands: 2
    property bool calendarOn: true // the month as a fourth main screen
    property bool calendarSaved: false // the saved number of the main screen was counted with the month in the list
    property int secondLower: 0 // 0 cards, 1 hourly, 2 daily, 3 rates, 4 daily as a table, 5 HTC Home
    property string secondCards: "aqi,uv" // factory pair; see SecondLower.qml for the names
    property bool pctInside: false
    property int pmMode: 0
    property int chargeMode: 0
    // New settings go at the end. At the first key missing from the file Qt writes every value it holds, so
    // anything declared below it and not read yet would be saved as its default.
    property string rowPlaces: "co2,temp,humi"
    property string topPlaces: "co2,temp,humi"
    property string sixPlaces: "co2,temp,humi,pm25,pm10,tvoc"
    property string largeSet: "" // "Large names": the chosen readings; empty is the factory seven
    property string largeMain: "co2" // which of them is the big one, once largeSet is chosen
    property bool swapOn: false      // change the first screen for another one and back
    property int swapTo: 0           // 0 the second screen, 1 the screen saver, 2 the night saver
    property int swapFirst: 60       // seconds
    property int swapSecond: 10
    property int swapPause: 60       // after a touch
    property bool marketOn: false
    property string marketCards: "usd,eur,cny" // the cards of "Rates and quotes" on the second screen
    property bool radioOn: false
    property int radioVolume: 40     // 0..100
    property string radioFavorites: "" // JSON [[name, stream], ...]; empty: the stations the radio comes with
    property string radioLast: ""      // JSON [name, stream] of the station on the screen
    property string timerEnd: ""       // when the running timer ends, ms; empty: none runs
    property int timerLeft: 0          // seconds left of a paused one
    property int timerTotal: 300
    property string timerSound: ""     // a ringtone's key; empty: the factory one
    property bool timerStopRadio: false
    property string timerRecent: ""    // seconds of the last three, "300,60"
    property bool clapOn: false        // two claps change the screen
    property int clapLevel: 1          // how sharp an ear: 0 low, 1 medium, 2 high
    property bool clapWake: false      // and light a dark screen
    property bool clapRadio: false     // three claps turn the radio on and off
    property bool clapNext: false      // two claps while it plays: the next station
    property bool carouselOn: true     // swipe up or down on a main screen: its other looks
    property string stationGraph: "co2"             // "Weather station": the reading of its graph
    property string stationBlock: "temp,humi,co2"   // and the one to four readings of its block, in order
    property bool liveSky: false                    // the second screen's background: the weather outside, moving
    property int forecastKind: 1                    // the forecast last chosen: 1 hours, 2 days, 4 table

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
