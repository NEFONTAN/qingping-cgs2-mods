import QtQuick 2.0
import Qing.Controls 1.0
import Qing.Snow 1.0

Item {
    id: control
    property var now: new Date()
    readonly property var region: Qt.locale(global.language === Global.LANG_RU ? "ru_RU" : "en_US")
    readonly property int minute: now.getMinutes()
    readonly property real gas: Math.max(0, Math.min(1, (Number(airdataController.airCO2.valueString) - 400) / 1600)) || 0
    onMinuteChanged: ring.requestPaint()
    onGasChanged: ring.requestPaint()

    Rectangle {
        anchors.fill: parent
        color: "black"
    }
    Canvas {
        id: ring
        anchors.fill: parent
        onPaint: {
            var c = getContext("2d")
            c.reset()
            var cx = 360, cy = 360
            for (var i = 0; i < 120; i++) {
                var a = i / 120 * 2 * Math.PI - Math.PI / 2, big = i % 10 === 0
                c.strokeStyle = i <= control.minute * 2 ? "#ff2020" : "#3d0707"
                c.lineWidth = big ? 7 : 4
                c.beginPath()
                var from = big ? 292 : 308
                c.moveTo(cx + Math.cos(a) * from, cy + Math.sin(a) * from)
                c.lineTo(cx + Math.cos(a) * 340, cy + Math.sin(a) * 340)
                c.stroke()
            }
            c.lineCap = "round"
            c.lineWidth = 14
            c.strokeStyle = "#3d0707"
            c.beginPath()
            c.arc(cx, cy, 245, Math.PI * 0.25, Math.PI * 0.75, false)
            c.stroke()
            c.strokeStyle = "#ff2020"
            c.beginPath()
            c.arc(cx, cy, 245, Math.PI * (0.75 - 0.5 * control.gas), Math.PI * 0.75, false)
            c.stroke()
        }
    }
    Repeater {
        model: ["00", "15", "30", "45"]
        QText {
            x: 360 + [0, 268, 0, -268][index] - width / 2
            y: 360 + [-268, 0, 268, 0][index] - height / 2
            color: "#7a0d0d"
            font.pixelSize: 24
            text: modelData
        }
    }
    QText {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 185
        color: "#a81414"
        font.pixelSize: 30
        text: control.now.toLocaleDateString(control.region, "ddd d MMM").replace(/\./g, "").toUpperCase()
    }
    QNumber {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 225
        color: "#ff2020"
        font.pixelSize: 200
        text: datetimeManager.datetimeData.timeStringFormat1
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 445
        spacing: 60
        QNumber {
            color: "#ff2020"
            font.pixelSize: 56
            text: airdataController.airTEMP.valueString + "°"
        }
        QNumber {
            color: "#ff2020"
            font.pixelSize: 56
            text: airdataController.airHUMI.valueString + "%"
        }
    }
    QText {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 545
        color: "#a81414"
        font.pixelSize: 30
        text: "CO2 " + airdataController.airCO2.valueString
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: control.now = new Date()
    }
}
