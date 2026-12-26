import QtQuick 2.14
import Qing.Frames 1.0
import Qing.Controls 1.0

// The settings of "Weather station": the reading of the graph, and the one to four readings of the block.
QChildPage {
    id: page
    title: qsTr("Weather station")
    signal chooseGraph()

    readonly property var readings: [["temp", qsTr("Temperature")], ["humi", qsTr("Humidity")], ["co2", "CO2"],
                                     ["pm25", "PM2.5"], ["pm10", "PM10"], ["tvoc", "eTVOC"], ["noise", qsTr("Noise")]]
    readonly property var chosen: mods.stationBlock.split(",")

    function name(id) {
        for (var i = 0; i < readings.length; i++)
            if (readings[i][0] === id)
                return readings[i][1]
        return ""
    }
    // a tap adds a reading at the end or takes it away; one always stays, four at the most
    function tap(id) {
        var list = chosen.slice(), at = list.indexOf(id)
        if (at >= 0) {
            if (list.length === 1)
                return
            list.splice(at, 1)
        } else if (list.length < 4)
            list.push(id)
        else
            return
        mods.stationBlock = list.join(",")
    }

    QOptionItem {
        x: 30
        width: 660
        name: qsTr("Graph for 12 hours")
        childText: page.name(mods.stationGraph)
        onClicked: page.chooseGraph()
    }
    QText {
        x: 60
        y: 108
        font.pixelSize: 24
        opacity: 0.55
        text: qsTr("On the right: one to four, in the order you tap")
    }
    Grid {
        x: 30
        y: 150
        columns: 2
        spacing: 14
        Repeater {
            model: page.readings
            Rectangle {
                readonly property int place: page.chosen.indexOf(modelData[0])
                width: 323
                height: 84
                radius: 24
                color: place >= 0 ? "#10301F" : "#1A1A1A"
                border.width: place >= 0 ? 2 : 0
                border.color: "#00C853"
                opacity: press.pressed ? 0.5 : place < 0 && page.chosen.length >= 4 ? 0.4 : 1
                QText {
                    x: 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData[1]
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 44
                    radius: 22
                    visible: parent.place >= 0
                    color: "#00C853"
                    QNumber {
                        anchors.centerIn: parent
                        font.pixelSize: 30
                        color: "black"
                        text: parent.parent.place + 1
                    }
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    onClicked: page.tap(modelData[0])
                }
            }
        }
    }
}
