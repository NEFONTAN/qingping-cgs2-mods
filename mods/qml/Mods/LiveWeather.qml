import QtQuick 2.14

// The sky as it is outside, moving: the second screen's background when "Live weather behind" is on. What moves
// are a few whole layers, so a frame costs next to nothing to work out.
Item {
    id: live
    width: 720
    height: 720

    readonly property var w: locationController.weatherData
    readonly property string sky: w.isValid ? String(w.skycon).toUpperCase() : ""
    readonly property string kind: /SNOW/.test(sky) ? "snow" : /SLEET/.test(sky) ? "sleet" : /RAIN|STORM/.test(sky) ? "rain"
        : /FOG|HAZE|DUST|SAND/.test(sky) ? "fog" : /PARTLY/.test(sky) ? "partly" : /CLOUD/.test(sky) ? "cloudy"
        : /WIND/.test(sky) ? "wind" : /CLEAR/.test(sky) ? "clear" : ""
    // the program says which for a clear or partly cloudy sky; for the rest, by the hour
    readonly property bool night: /NIGHT/.test(sky) || (!/DAY/.test(sky) && datetimeManager.datetimeData.timeStringFormat1
                                                        && (new Date().getHours() < 7 || new Date().getHours() >= 20))
    readonly property var colors: {
        switch (kind) {
        case "snow": return night ? ["#0B1530", "#243B62"] : ["#34496A", "#566E92"]
        case "sleet":
        case "rain": return night ? ["#10151B", "#2C3846"] : ["#2A3440", "#56697E"]
        case "fog": return night ? ["#1B1F24", "#414954"] : ["#3E4650", "#656E78"]
        case "cloudy":
        case "wind":
        case "partly": return night ? ["#0F1726", "#2F3E58"] : ["#23405F", "#41648A"]
        case "clear": return night ? ["#050A1E", "#1B2A55"] : ["#0E3A72", "#27639F"]
        }
        return ["#000000", "#101418"]
    }

    // on the screen and lit: a page beside the one shown, or a card behind the front one, stands still
    property bool shown: false
    readonly property bool moving: shown && visible && screenManager.isScreenOn && kind !== ""
                                   && !(typeof swapHost !== "undefined" && swapHost.page && swapHost.page.carouselOpen)
    property real tick: 0 // in twentieths of a second, however often it is drawn
    // drawn only as often as the movement needs: the processor's work goes with the number of frames
    readonly property int frame: kind === "rain" || kind === "sleet" ? 50 : kind === "snow" ? 66 : 100
    Timer {
        interval: 500
        running: live.visible && screenManager.isScreenOn
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var centre = live.mapToItem(null, live.width / 2, live.height / 2)
            live.shown = centre.x > 0 && centre.x < 720 && centre.y > 0 && centre.y < 720
        }
    }
    Timer {
        interval: live.frame
        running: live.moving
        repeat: true
        onTriggered: live.tick = (live.tick + live.frame / 50) % 72000
    }

    // a place for the n-th of many small things, the same every time
    function spread(n, a, b, size) {
        return (n * n * a + n * b) % size
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: live.colors[0] }
            GradientStop { position: 1; color: live.colors[1] }
        }
    }

    Item {
        anchors.fill: parent
        clip: true

        // stars, in three lots that twinkle in turn
        Repeater {
            model: live.night && (live.kind === "clear" || live.kind === "partly") ? 3 : 0
            Item {
                readonly property int lot: index
                opacity: 0.55 + 0.4 * Math.sin(live.tick / 14 + lot * 2.1)
                Repeater {
                    model: 18
                    Rectangle {
                        readonly property int n: index + parent.lot * 18 + 3
                        x: live.spread(n, 131, 67, 700) + 8
                        y: live.spread(n, 59, 173, 520) + 8
                        width: 3 + n % 3
                        height: width
                        radius: width / 2
                        color: "white"
                    }
                }
            }
        }

        // the sun, its rays turning
        Item {
            x: 658
            y: 156
            visible: !live.night && (live.kind === "clear" || live.kind === "partly")
            rotation: live.tick * 0.5
            Repeater {
                model: 12
                Rectangle {
                    x: -4
                    y: -58
                    width: 8
                    height: 20
                    radius: 4
                    color: "#FFD36A"
                    opacity: 0.7
                    transform: Rotation { origin.x: 4; origin.y: 58; angle: index * 30 }
                }
            }
            Rectangle {
                x: -29
                y: -29
                width: 58
                height: 58
                radius: 29
                color: "#FFC83D"
            }
        }

        // clouds drifting in two layers, each drawn three times side by side: the last cloud reaches past its own part
        Repeater {
            model: live.kind === "cloudy" || live.kind === "partly" || live.kind === "wind" ? 2 : 0
            Item {
                readonly property int row: index
                x: (live.tick * (live.kind === "wind" ? 4 : 1) * (index + 1)) % 720 - 720
                Repeater {
                    model: 9
                    Image {
                        readonly property int n: index % 3
                        source: "qrc:/screensaver/weather/cloudy.png"
                        sourceSize.width: 260
                        width: 190 + n * 45
                        height: width
                        fillMode: Image.PreserveAspectFit
                        opacity: 0.10 + 0.04 * parent.row
                        x: n * 250 + parent.row * 120 + (Math.floor(index / 3) - 1) * 720
                        y: 60 + n * 150 + parent.row * 190
                    }
                }
            }
        }

        // snow: three layers, the near flakes bigger and faster
        Repeater {
            model: live.kind === "snow" || live.kind === "sleet" ? 3 : 0
            Item {
                readonly property int row: index
                y: (live.tick * (2 + row)) % 720 - 720
                x: 9 * Math.sin(live.tick / 22 + row * 2)
                Repeater {
                    model: 36
                    Rectangle {
                        readonly property int n: index % 18 + parent.row * 18 + 1
                        x: live.spread(n, 131, 67, 700) + 8
                        y: live.spread(n, 59, 173, 720) + (index >= 18 ? 720 : 0)
                        width: 4 + parent.row * 3
                        height: width
                        radius: width / 2
                        color: "white"
                        opacity: 0.3 + parent.row * 0.2
                    }
                }
            }
        }

        // rain: two layers of short slanted strokes
        Repeater {
            model: live.kind === "rain" || live.kind === "sleet" ? 2 : 0
            Item {
                readonly property int row: index
                y: (live.tick * (24 + row * 10)) % 720 - 720
                Repeater {
                    model: 68
                    Rectangle {
                        readonly property int n: index % 34 + parent.row * 34 + 1
                        x: live.spread(n, 97, 131, 750)
                        y: live.spread(n, 41, 211, 720) + (index >= 34 ? 720 : 0)
                        width: 3
                        height: 24 + parent.row * 12
                        radius: 1.5
                        rotation: 12
                        color: "#BFD8FF"
                        opacity: 0.22 + parent.row * 0.16
                    }
                }
            }
        }

        // fog: soft bands moving to and fro
        Repeater {
            model: live.kind === "fog" ? 5 : 0
            Rectangle {
                x: -160 + 120 * Math.sin(live.tick / (60 + index * 14) + index * 1.7)
                y: 90 + index * 128
                width: 1040
                height: 90
                radius: 45
                opacity: 0.16 + 0.05 * (index % 3)
                gradient: Gradient { // thin at the ends, so that no edge is seen
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#00ffffff" }
                    GradientStop { position: 0.3 + 0.1 * (index % 3); color: "#ffffff" }
                    GradientStop { position: 1; color: "#00ffffff" }
                }
            }
        }
    }
}
