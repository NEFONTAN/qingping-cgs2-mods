import QtQuick 2.0

Canvas {
    id: hand
    property int style: 0
    property real reach: 200
    property real tail: 30
    property real wide: 20
    property real turn: 0

    width: wide + 8
    height: reach + tail + 8
    x: parent.width / 2 - width / 2
    y: parent.height / 2 - reach - 4
    antialiasing: true
    smooth: true
    onStyleChanged: requestPaint()
    transform: Rotation {
        origin.x: hand.width / 2
        origin.y: hand.reach + 4
        angle: hand.turn * 360
    }

    onPaint: {
        var c = getContext("2d")
        c.reset()
        var m = width / 2, tip = 4, centre = reach + 4, end = centre + tail, red = "#ff2020"
        c.lineCap = "round"
        c.lineJoin = "round"
        c.strokeStyle = red
        c.fillStyle = red

        function line(from, to, thick) {
            c.lineWidth = thick
            c.beginPath()
            c.moveTo(m, from)
            c.lineTo(m, to)
            c.stroke()
        }
        function capsule(from, to, half) {
            c.beginPath()
            c.arc(m, from + half, half, Math.PI, 0, false)
            c.lineTo(m + half, to - half)
            c.arc(m, to - half, half, 0, Math.PI, false)
            c.closePath()
        }

        if (style === 0) {
            var waist = centre - reach * 0.1
            c.beginPath()
            c.moveTo(m, tip)
            c.lineTo(m - wide / 2, waist)
            c.lineTo(m, end)
            c.closePath()
            c.fill()
            c.fillStyle = "#a80f0f"
            c.beginPath()
            c.moveTo(m, tip)
            c.lineTo(m + wide / 2, waist)
            c.lineTo(m, end)
            c.closePath()
            c.fill()
        } else if (style === 1) {
            line(end - 4, tip + 4, Math.max(5, wide * 0.36))
        } else if (style === 2) {
            line(end - 3, centre - reach * 0.18, 4)
            c.lineWidth = 3.5
            capsule(tip, centre - reach * 0.18, wide / 2 - 2)
            c.stroke()
        } else {
            line(end - 3, centre - reach * 0.18, 5)
            capsule(tip, centre - reach * 0.14, wide * 0.42)
            c.fill()
        }
    }
}
