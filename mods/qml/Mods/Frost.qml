import QtQuick 2.14

// Frost creeping in from the corners. Painted once, then only faded in and out.
Canvas {
    width: 720
    height: 656

    // the same crystals every time: a number from 0 to 1 for the n-th thing
    function any(n) {
        var v = Math.sin(n * 127.1 + 311.7) * 43758.5453
        return v - Math.floor(v)
    }
    function fern(c, x, y, angle, length, depth, seed) {
        var ex = x + Math.cos(angle) * length, ey = y + Math.sin(angle) * length
        c.lineWidth = depth * 0.8
        c.beginPath(); c.moveTo(x, y); c.lineTo(ex, ey); c.stroke()
        if (depth < 2)
            return
        for (var i = 1; i < 4; i++) {
            var bx = x + (ex - x) * i / 4, by = y + (ey - y) * i / 4
            fern(c, bx, by, angle - 0.85, length * 0.34 * (1 - i / 7), depth - 1, seed + i)
            fern(c, bx, by, angle + 0.85, length * 0.34 * (1 - i / 7), depth - 1, seed + i + 7)
        }
    }
    onPaint: {
        var c = getContext("2d")
        c.reset()
        c.lineCap = "round"
        var corners = [[0, 0, 0.785], [720, 0, 2.356], [0, height, -0.785], [720, height, -2.356]]
        for (var k = 0; k < 4; k++) {
            c.globalAlpha = k < 2 ? 1 : 0.45 // the forecast stands in the lower corners
            var p = corners[k]
            var g = c.createRadialGradient(p[0], p[1], 0, p[0], p[1], 250)
            g.addColorStop(0, "rgba(225,242,255,0.75)")
            g.addColorStop(0.55, "rgba(200,230,255,0.28)")
            g.addColorStop(1, "rgba(200,230,255,0)")
            c.fillStyle = g
            c.beginPath(); c.arc(p[0], p[1], 250, 0, 2 * Math.PI); c.fill()
            c.strokeStyle = "rgba(240,250,255,0.75)"
            for (var r = 0; r < 5; r++)
                fern(c, p[0], p[1], p[2] + (r - 2) * 0.36, 90 + any(k * 9 + r) * 90, 3, k + r)
        }
    }
}
