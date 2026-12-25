import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Frames 1.0
import "common.js" as Common

// "Quiet hours" as a row: on the volume page and on the over-limit page, one setting.
QOptionItem {
    name: qsTr("Quiet hours")
    childText: mods.quietEnabled ? Common.clock(mods.quietFrom) + "–" + Common.clock(mods.quietTo) : qsTr("Off")
}
