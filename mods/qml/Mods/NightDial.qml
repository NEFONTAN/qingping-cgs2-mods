import QtQuick 2.0

Item {
    id: control
    property var now: new Date()
    readonly property real r: width / 2

    Canvas {
        anchors.fill: parent
        onPaint: {
            var c = getContext("2d")
            c.reset()
            var r = control.r
            function at(turn, length) {
                var a = turn * 2 * Math.PI - Math.PI / 2
                return [r + Math.cos(a) * length, r + Math.sin(a) * length]
            }
            c.lineCap = "round"
            for (var i = 0; i < 60; i++) {
                var from = at(i / 60, r - (i % 5 ? 14 : 24)), to = at(i / 60, r - 4)
                c.strokeStyle = i % 5 ? "#7a0d0d" : "#ff2020"
                c.lineWidth = i % 5 ? 3 : 6
                c.beginPath()
                c.moveTo(from[0], from[1])
                c.lineTo(to[0], to[1])
                c.stroke()
            }
            c.fillStyle = "#ff2020"
            c.textAlign = "center"
            c.textBaseline = "middle"
            c.font = "bold " + Math.round(r * 0.17) + "px 'DIN Condensed'"
            for (var n = 1; n <= 12; n++) {
                var p = at(n / 12, r * 0.73)
                c.fillText("" + n, p[0], p[1])
            }
        }
    }

    property int handStyle: 0
    property real handsOpacity: 1

    Item {
        anchors.fill: parent
        opacity: control.handsOpacity
        NightHand {
            style: control.handStyle
            reach: control.r * 0.5
            tail: control.r * 0.09
            wide: 24
            turn: (control.now.getHours() % 12 + control.now.getMinutes() / 60) / 12
        }
        NightHand {
            style: control.handStyle
            reach: control.r * 0.8
            tail: control.r * 0.11
            wide: 18
            turn: (control.now.getMinutes() + control.now.getSeconds() / 60) / 60
        }
        Rectangle {
            width: 2
            height: control.r * 1.08
            x: control.r - 1
            y: control.r * 0.12
            color: "#ff7a7a"
            antialiasing: true
            transform: Rotation {
                origin.x: 1
                origin.y: control.r * 0.88
                angle: control.now.getSeconds() * 6
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: 18
            height: 18
            radius: 9
            color: "black"
            border.color: "#ff2020"
            border.width: 4
        }
    }
}
