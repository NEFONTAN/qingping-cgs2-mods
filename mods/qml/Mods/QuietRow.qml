import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Frames 1.0
import "common.js" as Common

// "Quiet hours" as a row: on the volume page and on the over-limit page, one setting.
QOptionItem {
    // 0181 has a quiet period of its own: the row then shows that one, so there is one setting and not two
    readonly property bool factory: typeof overLimitManager !== "undefined" && overLimitManager.noSoundTimer !== undefined
    readonly property var period: factory ? overLimitManager.noSoundTimer : null
    name: qsTr("Quiet hours")
    childText: factory ? (period.enabled ? period.startMinutesString + "–" + period.endMinutesString : qsTr("Off"))
               : mods.quietEnabled ? Common.clock(mods.quietFrom) + "–" + Common.clock(mods.quietTo) : qsTr("Off")
}
