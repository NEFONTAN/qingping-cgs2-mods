import QtQuick 2.0
import Qing.Frames 1.0
import Qing.Controls 1.0
import Qing.Snow 1.0
import "qrc:/Modules/Screen"
import "common.js" as Common

QTimerSchedule {
    id: control
    title: qsTr("Night saver")
    switchText: qsTr("Turn on at night")
    timer: nightHours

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
    // only what can keep the clock out of sight now
    function warning() {
        var lines = []
        var off = datetimeManager.nightTimer
        if (off.enabled) {
            for (var m = 0; m < 1440; m++) {
                if (Common.inside(m, mods.nightFrom, mods.nightTo)
                        && Common.inside(m, off.startMinutes, off.endMinutes)) {
                    lines.push(qsTr("Screen off wins: from %1 to %2 the screen is dark (\"Off at night\").")
                               .arg(Common.clock(off.startMinutes)).arg(Common.clock(off.endMinutes)))
                    break
                }
            }
        }
        var charging = batteryManager.isCharging
        var minutes = minutesOf(charging ? screenManager.screenOffChargingInterval
                                         : screenManager.screenOffDischargeInterval)
        if (minutes)
            lines.push((charging ? qsTr("On power the screen goes dark %1 min after the last touch.")
                                 : qsTr("On battery the screen goes dark %1 min after the last touch.")).arg(minutes))
        return lines.join("\n")
    }

    QtObject {
        id: nightHours
        property bool ready: false
        property bool enabled: false
        property int startMinutes: 0
        property int endMinutes: 0
        property string startMinutesString: Common.clock(startMinutes)
        property string endMinutesString: Common.clock(endMinutes)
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

    footer: nightHours.enabled ? saverChoice : null

    Component {
        id: saverChoice
        Column {
            spacing: 20
            QOptionItem {
                name: qsTr("Show at night")
                childText: control.saverName(mods.nightSaver)
                onClicked: control.mainStackView.push(nightList)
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
    }

    // the standard page with all the savers, their settings and the preview, choosing for the night
    Component {
        id: nightList
        ScreenSaverPage {
            night: true
            title: qsTr("What to show at night")
            onExited: control.mainStackView.pop()
        }
    }
}
