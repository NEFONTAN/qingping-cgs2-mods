import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Frames 1.0
import "common.js" as Common

// The quiet hours themselves, on the device's own schedule screen.
QTimerSchedule {
    title: qsTr("Quiet hours")
    timer: QtObject {
        id: quiet
        property bool ready: false
        property bool enabled: false
        property int startMinutes: 0
        property int endMinutes: 0
        property string startMinutesString: Common.clock(startMinutes)
        property string endMinutesString: Common.clock(endMinutes)
        Component.onCompleted: {
            enabled = mods.quietEnabled
            startMinutes = mods.quietFrom
            endMinutes = mods.quietTo
            ready = true
        }
        onEnabledChanged: if (ready) mods.quietEnabled = enabled
        onStartMinutesChanged: if (ready) mods.quietFrom = startMinutes
        onEndMinutesChanged: if (ready) mods.quietTo = endMinutes
    }
}
