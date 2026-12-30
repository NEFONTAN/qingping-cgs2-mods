import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Frames 1.0
import Qing.Controls 1.0

QPage {
    id: control
    title: qsTr("Main screens")
    readonly property var lowerNames: [qsTr("Cards"), qsTr("Forecast"), qsTr("Forecast"), qsTr("Rates and quotes"),
                                       qsTr("Forecast"), qsTr("HTC Home forecast")]
    readonly property var viewNames: [qsTr("Default"), qsTr("Large names"), qsTr("Three big rows"),
                                      qsTr("One big and two small"), qsTr("Six tiles"),
                                      qsTr("Weather station")]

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
            QSwitchItem {
                Layout.fillWidth: true
                text: qsTr("Calendar screen")
                checked: mods.calendarOn
                onCheckedChanged: if (checked !== mods.calendarOn) mods.calendarOn = checked
            }
            QOptionItem {
                Layout.fillWidth: true
                name: qsTr("Changing screens")
                childText: mods.clapOn ? qsTr("By clap") : mods.swapOn ? qsTr("By time") : qsTr("Off")
                onClicked: control.mainStackView.push(swapPage)
            }
            QOptionItem {
                Layout.fillWidth: true
                name: qsTr("Swiping")
                childText: mods.carouselOn ? qsTr("On") : qsTr("Off")
                onClicked: control.mainStackView.push(swipePage)
            }
        }
    }

    Component {
        id: firstPage
        FirstScreenPage {
            title: qsTr("First screen")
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
        id: swipePage
        SwipePage {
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
