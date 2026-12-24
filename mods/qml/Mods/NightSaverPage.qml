import QtQuick 2.0
import Qing.Frames 1.0
import Qing.Controls 1.0
import Qing.Snow 1.0

QTimerSchedule {
    id: control
    title: qsTr("Night saver")
    switchText: qsTr("Another saver by the clock")
    timer: nightHours

    function clock(minutes) {
        var h = Math.floor(minutes / 60), m = minutes % 60
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m
    }
    function inside(minute, from, to) {
        return from < to ? minute >= from && minute < to : from > to && (minute >= from || minute < to)
    }
    function saverName(value) {
        switch (value) {
        case 101: return qsTr("Night clock: dashboard")
        case 102: return qsTr("Night clock: dial")
        case Screen.FlipClockSaver: return qsTr("Flip clock")
        case Screen.FlipClockWithReadingsSaver: return qsTr("Flip clock with readings")
        }
        return qsTr("Analog clock")
    }
    function minutesOf(interval) {
        switch (interval) {
        case Screen.FiveMinutesInterval: return 5
        case Screen.FifteenMinutesInterval: return 15
        case Screen.ThirtyMinutesInterval: return 30
        }
        return 0
    }
    function warning() {
        var lines = []
        if (screenManager.screenSaverInterval === Screen.NeverInterval)
            lines.push(qsTr("Start: \"Never\" - no saver will start."))
        var off = datetimeManager.nightTimer
        if (off.enabled) {
            for (var m = 0; m < 1440; m++) {
                if (inside(m, mods.nightFrom, mods.nightTo) && inside(m, off.startMinutes, off.endMinutes)) {
                    lines.push(qsTr("Screen off wins: from %1 to %2 the screen is dark (\"Off at night\").")
                               .arg(clock(off.startMinutes)).arg(clock(off.endMinutes)))
                    break
                }
            }
        }
        var mains = minutesOf(screenManager.screenOffChargingInterval)
        if (mains)
            lines.push(qsTr("On power the screen goes dark %1 min after the last touch.").arg(mains))
        var battery = minutesOf(screenManager.screenOffDischargeInterval)
        if (battery)
            lines.push(qsTr("On battery the screen goes dark %1 min after the last touch.").arg(battery))
        return lines.join("\n")
    }

    QtObject {
        id: nightHours
        property bool ready: false
        property bool enabled: false
        property int startMinutes: 0
        property int endMinutes: 0
        property string startMinutesString: control.clock(startMinutes)
        property string endMinutesString: control.clock(endMinutes)
        Component.onCompleted: {
            enabled = mods.nightEnabled
            startMinutes = mods.nightFrom
            endMinutes = mods.nightTo
            ready = true
        }
        onEnabledChanged: if (ready) mods.nightEnabled = enabled
        onStartMinutesChanged: if (ready) mods.nightFrom = startMinutes
        onEndMinutesChanged: if (ready) mods.nightTo = endMinutes
    }

    footer: Column {
        spacing: 20
        QOptionItem {
            name: qsTr("Saver")
            childText: control.saverName(mods.nightSaver)
            onClicked: control.mainStackView.push(saverPage)
        }
        Rectangle {
            readonly property string text: control.warning()
            visible: text !== ""
            width: 660
            height: hint.height + 40
            radius: 24
            color: "#332b00"
            QText {
                id: hint
                x: 30
                y: 20
                width: 600
                wrapMode: Text.WordWrap
                font.pixelSize: 26
                color: "#ffd600"
                text: parent.text
            }
        }
    }

    Component {
        id: saverPage
        QChildPage {
            title: qsTr("Night saver")
            onExited: control.mainStackView.pop()
            QComboBox {
                x: 30
                width: 660
                height: 500
                model: ListModel {
                    id: savers
                }
                currentValue: mods.nightSaver
                onCurrentValueChanged: if (savers.count && currentValue !== mods.nightSaver) mods.nightSaver = currentValue
                Component.onCompleted: {
                    var values = [101, 102, Screen.AnalogClockCustomSaver, Screen.FlipClockWithReadingsSaver,
                                  Screen.FlipClockSaver]
                    for (var i = 0; i < values.length; i++)
                        savers.append({"text": control.saverName(values[i]), "value": values[i]})
                    height = 500
                }
            }
        }
    }
}
