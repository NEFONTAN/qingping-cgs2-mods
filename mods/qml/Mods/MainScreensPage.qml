import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Frames 1.0
import Qing.Controls 1.0

QPage {
    id: control
    title: qsTr("Main screens")
    readonly property var lowerNames: [qsTr("Cards"), qsTr("Hourly forecast"), qsTr("Daily forecast"), qsTr("Rates and quotes")]
    readonly property var viewNames: [qsTr("Default"), qsTr("Large names"), qsTr("Three big rows"),
                                      qsTr("One big and two small"), qsTr("Six tiles")]

    initialItem: QChildPage {
        title: control.title
        onExited: control.exited()
        ColumnLayout {
            x: 30
            width: 660
            spacing: 20
            QOptionItem {
                Layout.fillWidth: true
                name: qsTr("First screen")
                childText: control.viewNames[mods.mainView] || ""
                onClicked: control.mainStackView.push(firstPage)
            }
            QOptionItem {
                Layout.fillWidth: true
                name: qsTr("Second screen")
                childText: control.lowerNames[mods.secondLower] || ""
                onClicked: control.mainStackView.push(secondPage)
            }
            QOptionItem {
                Layout.fillWidth: true
                name: qsTr("Changing screens")
                childText: mods.swapOn ? qsTr("On") : qsTr("Off")
                onClicked: control.mainStackView.push(swapPage)
            }
        }
    }

    Component {
        id: firstPage
        FirstScreenPage {
            title: qsTr("First screen")
            names: control.viewNames
            onExited: control.mainStackView.pop()
        }
    }

    Component {
        id: secondPage
        SecondScreenPage {
            title: qsTr("Second screen")
            onExited: control.mainStackView.pop()
        }
    }

    Component {
        id: swapPage
        SwapPage {
            onExited: control.mainStackView.pop()
        }
    }
}
