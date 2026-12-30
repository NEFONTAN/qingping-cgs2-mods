import QtQuick 2.14

// Icicles under the top edge, painted once.
Canvas {
    width: 720
    height: 34

    // the same crystals every time: a number from 0 to 1 for the n-th thing
    function any(n) {
        var v = Math.sin(n * 127.1 + 311.7) * 43758.5453
        return v - Math.floor(v)
    }
    onPaint: {
        var c = getContext("2d")
        c.reset()
        for (var i = 0; i < 26; i++) {
            var x = 8 + i * 28 + any(i) * 14, w = 7 + any(i + 40) * 8
            var h = 8 + Math.pow(any(i + 80), 3) * 24 // above the digits of the clock
            var ice = c.createLinearGradient(x - w, 0, x + w, 0)
            ice.addColorStop(0, "rgba(160,200,240,0.75)")
            ice.addColorStop(0.45, "rgba(255,255,255,0.95)")
            ice.addColorStop(1, "rgba(150,190,235,0.7)")
            c.fillStyle = ice
            c.beginPath()
            c.moveTo(x - w, -2)
            c.quadraticCurveTo(x - w * 0.3, h * 0.5, x, h)
            c.quadraticCurveTo(x + w * 0.3, h * 0.5, x + w, -2)
            c.closePath()
            c.fill()
        }
    }
}
