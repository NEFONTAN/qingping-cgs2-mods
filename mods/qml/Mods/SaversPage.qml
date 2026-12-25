import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Frames 1.0
import Qing.Controls 1.0
import Qing.Snow 1.0
import "qrc:/Modules/Screen"
import "common.js" as Common

// "Screen saver": the standard one, which starts without touches, and the night one, which starts by the clock.
QPage {
    id: control
    title: qsTr("Screen saver")

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        ColumnLayout {
            x: 30
            width: 660
            spacing: 20
            QOptionItem {
                Layout.fillWidth: true
                name: qsTr("Standard saver")
                childText: screenManager.screenSaverInterval === Screen.NeverInterval
                           ? qsTr("Never") : qsTr("After %1 min").arg(screenManager.screenSaverInterval)
                onClicked: control.mainStackView.push(standardPage)
            }
            QOptionItem {
                Layout.fillWidth: true
                name: qsTr("Night saver")
                childText: mods.nightEnabled ? Common.clock(mods.nightFrom) + "–" + Common.clock(mods.nightTo)
                                             : qsTr("Off")
                onClicked: control.mainStackView.push(nightPage)
            }
        }
    }

    Component {
        id: standardPage
        ScreenSaverPage {
            title: qsTr("Standard saver")
            onExited: control.mainStackView.pop()
        }
    }

    Component {
        id: nightPage
        NightSaverPage {
            onExited: control.mainStackView.pop()
        }
    }
}
