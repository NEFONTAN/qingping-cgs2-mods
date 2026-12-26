import QtQuick 2.14

// The timer's sign: a ring open at the upper left, a tick at twelve and a needle, as on a phone.
Canvas {
    id: sign
    property color ink: "#FFFFFF"
    width: 66
    height: 66
    onInkChanged: requestPaint()
    onPaint: {
        var c = getContext("2d")
        c.reset()
        var mid = width / 2, r = mid / 1.085 * 0.98, deg = Math.PI / 180
        c.strokeStyle = c.fillStyle = ink
        c.lineWidth = r * 0.17
        c.lineCap = "round"
        c.beginPath()
        c.arc(mid, mid, r, -90 * deg, 222 * deg)
        c.stroke()
        c.beginPath()
        c.moveTo(mid, mid - r)
        c.lineTo(mid, mid - r * 0.52)
        c.stroke()
        // the needle: two circles and what joins them
        var bx = mid + r * 0.05, by = mid + r * 0.04, br = r * 0.19
        var tx = mid - r * 0.46, ty = mid - r * 0.46, tr = r * 0.055
        var a = Math.atan2(ty - by, tx - bx), off = Math.acos((br - tr) / Math.hypot(tx - bx, ty - by))
        c.beginPath()
        c.moveTo(bx + br * Math.cos(a + off), by + br * Math.sin(a + off))
        c.lineTo(tx + tr * Math.cos(a + off), ty + tr * Math.sin(a + off))
        c.lineTo(tx + tr * Math.cos(a - off), ty + tr * Math.sin(a - off))
        c.lineTo(bx + br * Math.cos(a - off), by + br * Math.sin(a - off))
        c.closePath()
        c.fill()
        c.beginPath()
        c.arc(bx, by, br, 0, 360 * deg)
        c.fill()
        c.beginPath()
        c.arc(tx, ty, tr, 0, 360 * deg)
        c.fill()
    }
}
