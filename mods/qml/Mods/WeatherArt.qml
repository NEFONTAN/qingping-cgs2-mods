import QtQuick 2.14

// The add-on's own weather pictures, with volume. Painted once for a kind and a size: showing them costs nothing.
Canvas {
    id: art
    property string kind: "" // clear, partly, cloudy, rain, storm, snow, sleet, fog, wind; raincloud and flake alone
    property bool night: false
    onKindChanged: requestPaint()
    onNightChanged: requestPaint()

    function sun(c, x, y, r) {
        var glow = c.createRadialGradient(x, y, r * 0.8, x, y, r * 1.75)
        glow.addColorStop(0, "rgba(255,200,60,0.55)")
        glow.addColorStop(1, "rgba(255,200,60,0)")
        c.fillStyle = glow
        c.beginPath(); c.arc(x, y, r * 1.75, 0, 2 * Math.PI); c.fill()
        c.strokeStyle = "#ffc21f"; c.lineWidth = r * 0.17; c.lineCap = "round"
        for (var i = 0; i < 10; i++) {
            var a = i * Math.PI / 5
            c.beginPath()
            c.moveTo(x + Math.cos(a) * r * 1.2, y + Math.sin(a) * r * 1.2)
            c.lineTo(x + Math.cos(a) * r * 1.5, y + Math.sin(a) * r * 1.5)
            c.stroke()
        }
        var g = c.createRadialGradient(x - r * 0.35, y - r * 0.35, r * 0.1, x, y, r)
        g.addColorStop(0, "#fffbd0")
        g.addColorStop(0.55, "#ffd83a")
        g.addColorStop(1, "#f59d00")
        c.fillStyle = g
        c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fill()
    }
    function moon(c, x, y, r) {
        var g = c.createLinearGradient(x - r, y - r, x + r, y + r)
        g.addColorStop(0, "#ffffff")
        g.addColorStop(1, "#aebbd6")
        c.fillStyle = g
        c.beginPath()
        c.arc(x, y, r, 0.33 * Math.PI, 1.67 * Math.PI, false)
        c.bezierCurveTo(x - r * 0.35, y - r * 0.45, x - r * 0.35, y + r * 0.45, x + r * 0.51, y + r * 0.86)
        c.fill()
    }
    // a cloud 150 wide around (x, y), of one outline with soft lights on its humps
    function cloud(c, x, y, s, top, bottom) {
        function outline(dy) {
            c.beginPath()
            c.moveTo(x - 50 * s, y + (34 + dy) * s)
            c.bezierCurveTo(x - 86 * s, y + (34 + dy) * s, x - 86 * s, y + (-16 + dy) * s, x - 48 * s, y + (-14 + dy) * s)
            c.bezierCurveTo(x - 48 * s, y + (-52 + dy) * s, x + 8 * s, y + (-66 + dy) * s, x + 24 * s, y + (-30 + dy) * s)
            c.bezierCurveTo(x + 50 * s, y + (-46 + dy) * s, x + 76 * s, y + (-22 + dy) * s, x + 62 * s, y + (-4 + dy) * s)
            c.bezierCurveTo(x + 86 * s, y + (2 + dy) * s, x + 82 * s, y + (34 + dy) * s, x + 52 * s, y + (34 + dy) * s)
            c.closePath()
        }
        c.fillStyle = "rgba(0,0,0,0.28)"; outline(6); c.fill()
        var g = c.createLinearGradient(x, y - 50 * s, x, y + 36 * s)
        g.addColorStop(0, top)
        g.addColorStop(1, bottom)
        c.fillStyle = g; outline(0); c.fill()
        c.save(); outline(0); c.clip()
        var lights = [[-12, -30, 34], [40, -20, 26], [-52, 2, 24]]
        for (var i = 0; i < 3; i++) {
            var l = lights[i], lx = x + l[0] * s, ly = y + l[1] * s, lr = l[2] * s
            var h = c.createRadialGradient(lx, ly, 0, lx, ly, lr)
            h.addColorStop(0, "rgba(255,255,255,0.85)")
            h.addColorStop(1, "rgba(255,255,255,0)")
            c.fillStyle = h
            c.beginPath(); c.arc(lx, ly, lr, 0, 2 * Math.PI); c.fill()
        }
        c.restore()
    }
    function drop(c, x, y, r) {
        var g = c.createLinearGradient(x, y - r * 2, x, y + r)
        g.addColorStop(0, "#d8efff")
        g.addColorStop(1, "#2f8fe8")
        c.fillStyle = g
        c.beginPath()
        c.moveTo(x, y - r * 2.2)
        c.bezierCurveTo(x + r * 0.4, y - r, x + r, y - r * 0.6, x + r, y)
        c.arc(x, y, r, 0, Math.PI, false)
        c.bezierCurveTo(x - r, y - r * 0.6, x - r * 0.4, y - r, x, y - r * 2.2)
        c.fill()
    }
    function flake(c, x, y, r) {
        c.strokeStyle = "#e6f4ff"; c.lineWidth = Math.max(1.5, r * 0.28); c.lineCap = "round"
        for (var i = 0; i < 3; i++) {
            var a = i * Math.PI / 3 + Math.PI / 6
            c.beginPath()
            c.moveTo(x - Math.cos(a) * r, y - Math.sin(a) * r)
            c.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r)
            c.stroke()
        }
    }
    onPaint: {
        var c = getContext("2d")
        c.reset()
        if (kind === "")
            return
        var k = Math.min(width / 200, height / 170)
        c.translate((width - 200 * k) / 2, (height - 170 * k) / 2)
        c.scale(k, k)
        if (kind === "clear") {
            if (night)
                moon(c, 100, 85, 56)
            else
                sun(c, 100, 85, 46)
            return
        }
        if (kind === "raincloud") { // one big one, for the sky that moves
            cloud(c, 100, 92, 1.18, "#e3e8ef", "#75859a")
            return
        }
        if (kind === "flake") {
            flake(c, 100, 85, 80)
            return
        }
        if (kind === "partly") {
            if (night)
                moon(c, 68, 56, 36)
            else
                sun(c, 68, 58, 32)
            cloud(c, 112, 104, 0.95, "#ffffff", "#bcc7d6")
            return
        }
        var wet = kind === "rain" || kind === "snow" || kind === "sleet" || kind === "storm"
        var y = wet ? 66 : 90
        if (kind === "cloudy")
            cloud(c, 130, 62, 0.62, "#d5dbe4", "#8f9bac")
        cloud(c, 96, y, 1.05, wet ? "#eef2f7" : "#ffffff", wet ? "#8796aa" : "#bcc7d6")
        if (kind === "rain")
            [[56, 134], [96, 146], [136, 134]].forEach(function (p) { drop(c, p[0], p[1], 9) })
        if (kind === "storm") {
            drop(c, 54, 134, 9); drop(c, 146, 134, 9)
            var zap = c.createLinearGradient(100, 96, 100, 168)
            zap.addColorStop(0, "#fff3a0")
            zap.addColorStop(1, "#ffae00")
            c.fillStyle = zap
            c.beginPath()
            c.moveTo(102, 98); c.lineTo(78, 138); c.lineTo(96, 138); c.lineTo(84, 170); c.lineTo(124, 122)
            c.lineTo(104, 122); c.lineTo(120, 98)
            c.closePath()
            c.fill()
        }
        if (kind === "snow")
            [[56, 130], [98, 148], [140, 130]].forEach(function (p) { flake(c, p[0], p[1], 14) })
        if (kind === "sleet") {
            drop(c, 62, 138, 9); flake(c, 102, 140, 14); drop(c, 140, 138, 9)
        }
        if (kind === "fog" || kind === "wind") {
            c.strokeStyle = "#cfd8e3"; c.lineWidth = 8; c.lineCap = "round"
            for (var i = 0; i < 2; i++) {
                c.beginPath()
                c.moveTo(44 + i * 14, 136 + i * 18)
                c.lineTo(150 + i * 14, 136 + i * 18)
                c.stroke()
            }
        }
    }
}
