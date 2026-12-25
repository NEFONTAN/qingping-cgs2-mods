import QtQuick 2.14

// A round button of the radio with its drawing: "play", "pause", "prev", "next", "radio", "back", "list"
// or "volume".
Item {
    id: control
    property string icon: "play"
    property bool bright: false // a white button with a black drawing
    property int size: 110
    signal clicked()
    width: size
    height: size
    implicitWidth: size
    implicitHeight: size
    opacity: area.pressed ? 0.3 : 1.0

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: control.bright ? "#FFFFFF" : "#1AFFFFFF"
    }
    Canvas {
        id: art
        anchors.fill: parent
        onPaint: {
            var c = getContext("2d")
            c.reset()
            c.scale(width / 130, height / 130) // drawn as on a 130 px button
            c.fillStyle = c.strokeStyle = control.bright ? "#000000" : "#FFFFFF"
            function corners(points) {
                c.beginPath()
                c.moveTo(points[0], points[1])
                for (var i = 2; i < points.length; i += 2)
                    c.lineTo(points[i], points[i + 1])
                c.closePath()
                c.fill()
            }
            if (control.icon === "play") {
                corners([50, 38, 50, 92, 96, 65])
            } else if (control.icon === "pause") {
                c.fillRect(45, 40, 13, 50)
                c.fillRect(72, 40, 13, 50)
            } else if (control.icon === "next") {
                corners([42, 43, 42, 87, 75, 65])
                c.fillRect(78, 43, 9, 44)
            } else if (control.icon === "prev") {
                corners([88, 43, 88, 87, 55, 65])
                c.fillRect(43, 43, 9, 44)
            } else if (control.icon === "back") {
                c.lineWidth = 9
                c.beginPath()
                c.moveTo(75, 38)
                c.lineTo(50, 65)
                c.lineTo(75, 92)
                c.stroke()
            } else if (control.icon === "list") {
                for (var y = 45; y <= 85; y += 20) {
                    c.fillRect(38, y - 4, 9, 9)
                    c.fillRect(57, y - 4, 36, 9)
                }
            } else if (control.icon === "volume") {
                corners([34, 54, 50, 54, 68, 38, 68, 92, 50, 76, 34, 76])
                c.lineWidth = 6
                c.beginPath()
                c.arc(70, 65, 15, -0.9, 0.9)
                c.stroke()
                c.beginPath()
                c.arc(70, 65, 29, -0.9, 0.9)
                c.stroke()
            } else { // "radio": a dot with waves to both sides
                c.lineWidth = 6
                c.lineCap = "round"
                c.beginPath()
                c.arc(65, 65, 10, 0, 2 * Math.PI)
                c.fill()
                var radii = [23, 39]
                for (var w = 0; w < radii.length; w++) {
                    c.beginPath()
                    c.arc(65, 65, radii[w], -0.82, 0.82)
                    c.stroke()
                    c.beginPath()
                    c.arc(65, 65, radii[w], Math.PI - 0.82, Math.PI + 0.82)
                    c.stroke()
                }
            }
        }
    }
    onIconChanged: art.requestPaint()
    onBrightChanged: art.requestPaint()

    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: control.clicked()
    }
}
