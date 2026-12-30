import QtQuick 2.14

// The weather across the screen, as the HTC Home clock played it (times, counts and repeats after its open remake,
// github.com/mediaexplorer74/HTCHome; its pictures and sounds are not used): five clouds sail by; rain or snow come
// from two clouds for half a minute, with drops on the glass and one wiper there and back; two bolts strike three
// times each; in a frost the glass rimes over and icicles grow. A clear, foggy or windy sky moves nothing.
Item {
    id: moment
    property string kind: ""
    property bool storm: false
    property bool cold: false
    property Item glass // above the figures: the short icicles only
    property real sec: 0 // seconds since the start
    property real total: 0 // how long this weather lasts
    readonly property bool playing: sec < total
    readonly property bool wet: kind === "rain" || kind === "sleet"
    readonly property bool snowing: kind === "snow" || kind === "sleet"
    readonly property bool cloudy: kind === "cloudy" || kind === "partly"
    width: 720
    height: 720
    visible: playing
    opacity: Math.max(0, Math.min(1, (total - sec) / 0.5)) // the last half second fades: nothing is cut off mid-way

    function play() {
        if (!screenManager.isScreenOn)
            return
        var time = Math.max(cloudy ? 75 : 0, wet || snowing ? 34 : 0, storm ? 24 : 0, cold ? 18 : 0)
        stop() // the sky may have cleared: then nothing is left of the last one
        if (time === 0)
            return
        total = time
        began = Date.now()
        run.start()
    }
    function stop() {
        run.stop()
        total = 0
        sec = 0
    }
    // drawn only as often as the movement needs, as the living sky does: the processor's work goes with the frames
    property real began: 0
    Timer {
        id: run
        interval: moment.wet || moment.storm ? 50 : moment.cloudy ? 100 : 66 // the living sky's own rates: 20, 10, 15 a second
        repeat: true
        onTriggered: {
            moment.sec = (Date.now() - moment.began) / 1000
            if (moment.sec >= moment.total)
                moment.stop()
        }
    }

    // the same places every time: a number from 0 to 1 for the n-th thing
    function any(n) {
        var v = Math.sin(n * 127.1 + 311.7) * 43758.5453
        return v - Math.floor(v)
    }
    // 0 before "start", up over "rise" seconds, held, down over "fall" seconds from "end"
    function between(start, rise, end, fall) {
        return Math.max(0, Math.min(1, (sec - start) / rise, (end + fall - sec) / fall))
    }
    // frost: comes from the third second, leaves at the seventeenth
    Rectangle {
        y: 64 // under the top line, which stays clear
        width: 720
        height: 656
        color: "#cfe8ff"
        visible: moment.cold
        opacity: 0.1 * moment.between(3, 1.5, 17, 0.7)
    }
    Loader {
        y: 64
        active: moment.cold && moment.playing
        opacity: moment.between(3, 2, 17, 0.7)
        source: "Frost.qml"
    }

    // five clouds, each crossing five times at its own pace of 9 to 20 seconds
    Repeater {
        model: moment.cloudy && moment.playing ? 5 : 0
        WeatherArt {
            readonly property real period: 9 + moment.any(index + 5) * 11
            readonly property real along: (moment.sec % period) / period
            kind: "raincloud"
            width: 220 + moment.any(index + 1) * 140
            height: width * 0.85
            visible: moment.sec < Math.min(period * 5, moment.total)
            opacity: (0.4 + moment.any(index + 8) * 0.3) * Math.min(1, moment.sec % period / 0.3, (period - moment.sec % period) / 0.3)
            x: -width + along * (720 + width)
            y: 200 + moment.any(index + 11) * 170
        }
    }

    // two clouds drift inwards in three and a half seconds, stay, and leave at the thirtieth
    Repeater {
        model: (moment.wet || moment.snowing) && moment.playing ? 2 : 0
        WeatherArt {
            readonly property real inwards: Math.min(1, moment.sec / 3.5) - 0.5 * Math.max(0, Math.min(1, (moment.sec - 30) / 3.5))
            kind: "raincloud"
            width: index ? 420 : 390
            height: width * (index ? 0.68 : 0.76)
            opacity: 0.6 * moment.between(0, 0.3, 31, 0.5)
            x: index ? 400 - inwards * 100 : -90 + inwards * 100
            y: index ? 240 : 225
        }
    }

    // What falls, falls in three layers of ten, each moved as a whole: a frame then costs a few sums, not thirty times
    // as many. A layer is its ten things over one band's height, drawn twice, one above the other.
    Item { // thirty drops, from two and a half seconds on
        y: 290
        width: 720
        height: 430
        clip: true
        visible: moment.wet
        Repeater {
            model: moment.wet && moment.playing ? 3 : 0
            Item {
                id: sheet
                readonly property int lot: index
                readonly property real fallen: Math.max(0, moment.sec - 2.5 - lot * 0.3) * 430 / (0.9 + lot * 0.25)
                Repeater {
                    model: 2
                    Item {
                        y: sheet.fallen % 430 - (index ? 0 : 430)
                        visible: index === 0 || sheet.fallen >= 430
                        Repeater {
                            model: 10
                            Rectangle {
                                readonly property int n: index + sheet.lot * 10
                                opacity: 0.45
                                width: 3
                                height: 30 + moment.any(n + 4) * 22
                                radius: 1.5
                                x: 90 + moment.any(n + 6) * 540
                                y: moment.any(n + 2) * (430 - height)
                                gradient: Gradient {
                                    GradientStop { position: 0; color: "#00bfe0ff" }
                                    GradientStop { position: 1; color: "#e0d8efff" }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // four big drops on the glass, one after another, each sliding down twice
    Repeater {
        model: moment.wet && moment.playing ? 4 : 0
        Item {
            readonly property real begin: 1.2 + index + moment.any(index + 40) * 2
            readonly property real period: 6 + moment.any(index + 45) * 1.5
            readonly property real along: ((moment.sec - begin) % period) / period
            visible: moment.sec > begin && moment.sec < begin + 2 * period
            opacity: Math.min(1, along * period / 0.3)
            x: 90 + moment.any(index + 20) * 520
            y: 300 + moment.any(index + 33) * 80 + along * (200 + moment.any(index + 36) * 80)
            Rectangle {
                width: 30 + moment.any(index + 50) * 22
                height: width * 1.3
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: "#18ffffff" }
                    GradientStop { position: 0.75; color: "#70a8cdf0" }
                    GradientStop { position: 1; color: "#d0eaf6ff" }
                }
                Rectangle { x: parent.width * 0.24; y: parent.height * 0.62; width: parent.width * 0.2; height: width; radius: width / 2; color: "white" }
            }
        }
    }

    // the wiper: at the eighth second there and back, 0.8 s each way, and a wet smear after it
    Item {
        id: wiper
        readonly property real swung: Math.max(0, Math.min(1, 1 - Math.abs(moment.sec - 8.8) / 0.8))
        visible: moment.wet && moment.sec > 8 && moment.sec < 9.6
        x: 360
        y: 820
        rotation: -64 + 128 * swung
        Repeater {
            model: wiper.visible ? 5 : 0
            Rectangle {
                x: -5
                y: -756
                width: 6
                height: 676
                color: "white"
                opacity: 0.11 - index * 0.02
                transform: Rotation { origin.x: 3; origin.y: 756; angle: (moment.sec < 8.8 ? -3 : 3) * (index + 1) }
            }
        }
        Rectangle { x: -6; y: -756; width: 12; height: 676; radius: 6; color: "#f0101114" }
        Rectangle { x: -2; y: -756; width: 3; height: 676; color: "#a0ffffff" }
    }

    Item { // thirty snowflakes, from two and a half seconds on, 3.5 to 4.5 s from the clouds to the bottom
        y: 290
        width: 720
        height: 430
        clip: true
        visible: moment.snowing
        Repeater {
            model: moment.snowing && moment.playing ? 3 : 0
            Item {
                id: drift
                readonly property int lot: index
                readonly property real fallen: Math.max(0, moment.sec - 2.5 - lot * 0.4) * 430 / (3.5 + lot * 0.5)
                x: 24 * Math.sin(moment.sec * 1.8 + lot * 2.1)
                opacity: 0.6 - lot * 0.1 // pale: what is read stands above it
                Repeater {
                    model: 2
                    Item {
                        y: drift.fallen % 430 - (index ? 0 : 430)
                        visible: index === 0 || drift.fallen >= 430
                        Repeater {
                            model: 10
                            WeatherArt {
                                readonly property int n: index + drift.lot * 10
                                kind: "flake"
                                width: 12 + moment.any(n + 4) * 24
                                height: width
                                x: 40 + moment.any(n + 6) * 600
                                y: moment.any(n + 2) * (430 - height)
                            }
                        }
                    }
                }
            }
        }
    }

    // two bolts in two places, three strikes each; the screen lights up with every one
    readonly property real flashLeft: !storm ? 0 : Math.max(spark(4.2), spark(10.1), spark(15.6))
    readonly property real flashRight: !storm ? 0 : Math.max(spark(5.6), spark(12.7), spark(19.9))
    // the flicker of one strike: a step every 0.07 s
    function spark(at) {
        var steps = [0, 0.7, 0.5, 1, 0.7, 0.8, 0.7, 0.5, 0]
        var n = (sec - at) / 0.07
        if (n < 0 || n >= 8)
            return 0
        var i = Math.floor(n)
        return steps[i] + (steps[i + 1] - steps[i]) * (n - i)
    }
    Rectangle {
        y: 64
        width: 720
        height: 656
        color: "#dfe8ff"
        visible: opacity > 0
        opacity: moment.playing ? Math.max(moment.flashLeft, moment.flashRight) * 0.45 : 0
    }
    Repeater {
        model: moment.storm && moment.playing ? 2 : 0
        Canvas {
            x: index ? 400 : 60
            y: index ? 110 : 60
            width: 260
            height: 460
            opacity: index ? moment.flashRight : moment.flashLeft
            visible: opacity > 0
            onPaint: {
                var c = getContext("2d")
                c.reset()
                var lines = index ? [[[90, 0], [140, 110], [105, 135], [180, 260], [140, 275], [205, 430]], [[140, 110], [200, 180], [180, 215], [235, 290]]]
                                  : [[[190, 0], [130, 120], [170, 140], [90, 280], [135, 290], [50, 440]], [[130, 120], [70, 180], [88, 215], [25, 280]]]
                c.lineJoin = "round"
                c.lineCap = "round"
                var strokes = [[18, "rgba(150,180,255,0.35)"], [6, "#eef3ff"]]
                for (var s = 0; s < 2; s++) {
                    c.lineWidth = strokes[s][0]
                    c.strokeStyle = strokes[s][1]
                    for (var k = 0; k < lines.length; k++) {
                        c.beginPath()
                        c.moveTo(lines[k][0][0], lines[k][0][1])
                        for (var i = 1; i < lines[k].length; i++)
                            c.lineTo(lines[k][i][0], lines[k][i][1])
                        c.stroke()
                    }
                }
            }
        }
    }

    Loader { // icicles grow down from under the top line, from the second second to the fifth
        parent: moment.glass
        y: 64
        active: moment.cold && moment.playing
        opacity: moment.between(2, 0.2, 13, 0.5)
        source: "Icicles.qml"
        transform: Scale { yScale: Math.max(0.01, Math.min(1, (moment.sec - 2) / 2.7)) }
    }
}
