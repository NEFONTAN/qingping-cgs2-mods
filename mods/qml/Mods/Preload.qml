import QtQuick 2.14

// A page opened for the first time is put together from its text, and that is most of the time its opening takes. The
// pages used most are put together beforehand: one after another, in the background, once the device has come up.
Item {
    id: preload
    readonly property var pages: [
        "qrc:/Main/Views/Setting/SettingPage.qml", "qrc:/Modules/Screen/ScreenPage.qml", "qrc:/Mods/Station.qml",
        "qrc:/ScreenSaver/FlipClock/FlipClockWithReadingsPage.qml", "qrc:/ScreenSaver/FlipClock/FlipClockPage.qml",
        "qrc:/ScreenSaver/AnalogClock/AnalogClockCustomPage.qml", "qrc:/Mods/NightDash.qml", "qrc:/Mods/NightAnalog.qml",
        "qrc:/Mods/RadioPage.qml", "qrc:/Mods/CountdownPage.qml", "qrc:/Modules/Alarms/AlarmsPage.qml",
        "qrc:/Modules/Battery/BatteryPage.qml", "qrc:/Main/Views/Setting/VolumeAdjustPage.qml",
        "qrc:/Main/Views/Setting/LightAdjustPage.qml", "qrc:/History/CO2/CO2HistoryPage.qml",
        "qrc:/Forecast/Weather/WeatherPage.qml", "qrc:/Forecast/AQI/AQIPage.qml"]
    property var kept: [] // as long as a page's plan is kept, so are its parts
    property int at: 0

    function next() {
        if (at >= pages.length)
            return
        var plan = Qt.createComponent(pages[at], Component.Asynchronous, preload)
        at++
        kept.push(plan)
        if (plan.status !== Component.Loading)
            pause.restart()
        else
            plan.statusChanged.connect(function () { pause.restart() })
    }
    Timer {
        id: pause
        interval: 400
        onTriggered: preload.next()
    }
    Timer {
        interval: 40000 // the start itself is busy enough
        running: true
        onTriggered: preload.next()
    }
}
