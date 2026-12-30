import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Snow 1.0
import "qrc:/Main/Views/AirDatas"
import "qrc:/Main/Views/Summary"

// The gallery of looks as live cards: a main screen's, or the screen savers. Over a main screen it opens with a swipe up
// or down and goes away if left alone; in the settings it is the page where the look is chosen. A tap on a card takes
// the look, the button under it opens its settings; the look in use has a green frame.
Item {
    id: car
    anchors.fill: parent
    visible: opened
    property bool opened: false
    property string screen: "first"
    property var looks: [] // the numbers of the looks offered, in their order
    property real pos: 0   // which of them is in front; between two while the finger is on them
    readonly property int front: Math.max(0, Math.min(looks.length - 1, Math.round(pos)))
    readonly property int kind: looks.length ? looks[front] : 0
    property real grown: 1 // the opening: 0 the whole screen, 1 a card
    property bool embedded: false // a page of the settings: it stays, and the pick stays on it
    property Item behind: null    // the main screen under the gallery: the picture of the look in use
    property int turn: 0          // how many of the other cards may be put together by now: one at a time
    // what the looks are drawn from: a change here, and their pictures are taken anew
    readonly property string signature: [mods.largeMain, mods.largeSet, mods.topPlaces, mods.rowPlaces, mods.sixPlaces,
        mods.stationGraph, mods.stationBlock, mods.pctInside, mods.liveSky, mods.secondCards, mods.marketCards,
        mods.marketOn, mods.dialPlaces, mods.dialHands].join()
    Timer { // not while the finger or the slide moves the cards
        interval: 450
        repeat: true
        running: car.opened && car.turn < 2 && !finger.pressed && !slide.running
        onTriggered: car.turn++
    }
    property real full: embedded ? 380 : 440            // the card
    readonly property real cardTop: embedded ? 0 : 80
    property real buttonY: embedded ? 446 : 592
    readonly property real size: 720 - (720 - full) * grown
    // the look in use
    readonly property int now: screen === "first" ? mods.mainView : screen === "second" ? mods.secondLower
        : screen === "night" ? mods.nightSaver : mods.ownSaver ? 100 + mods.ownSaver : screenManager.screenSaver
    readonly property bool main: screen === "first" || screen === "second" // else the savers, of the day or the night
    function title(kind) {
        if (screen === "first")
            return [qsTr("Default"), qsTr("Large names"), qsTr("Three big rows"), qsTr("One big and two small"),
                    qsTr("Six tiles"), qsTr("Weather station")][kind]
        if (screen === "second")
            return [qsTr("Cards"), qsTr("Forecast"), qsTr("Forecast"), qsTr("Rates and quotes"), qsTr("Forecast"),
                    qsTr("HTC Home forecast")][kind]
        switch (kind) {
        case 101: return qsTr("Night clock: dashboard")
        case 102: return qsTr("Night clock: dial")
        case Screen.FlipClockSaver: return qsTr("Flip clock")
        case Screen.FlipClockWithReadingsSaver: return qsTr("Flip clock with readings")
        }
        return qsTr("Analog clock")
    }
    function saverFile(kind) {
        switch (kind) {
        case 101: return "qrc:/Mods/NightDash.qml"
        case 102: return "qrc:/Mods/NightAnalog.qml"
        case Screen.FlipClockSaver: return "qrc:/ScreenSaver/FlipClock/FlipClockPage.qml"
        case Screen.FlipClockWithReadingsSaver: return "qrc:/ScreenSaver/FlipClock/FlipClockWithReadingsPage.qml"
        }
        return "qrc:/ScreenSaver/AnalogClock/AnalogClockCustomPage.qml"
    }
    signal setup(string screen, int kind)

    // the second screen has one "Forecast": hours, days or the table, as last chosen
    function offered(which) {
        if (which === "first")
            return [0, 1, 2, 3, 4, 5]
        if (which !== "second")
            return [Screen.AnalogClockCustomSaver, Screen.FlipClockWithReadingsSaver, Screen.FlipClockSaver, 101, 102]
        var lower = mods.secondLower
        if (lower === 1 || lower === 2 || lower === 4)
            mods.forecastKind = lower
        return mods.marketOn || lower === 3 ? [0, mods.forecastKind, 3, 5] : [0, mods.forecastKind, 5]
    }
    function show(which) {
        var list = offered(which)
        // the cards of the last time stay, with their pictures; another screen or another set of looks: new ones
        var fresh = screen !== which || looks.join() !== list.join()
        if (fresh)
            looks = []
        screen = which
        turn = 0
        pos = Math.max(0, list.indexOf(now)) // before the cards are made: they ask which one is in front
        if (fresh)
            looks = list
        market.preview = which === "second" // the rates of a card not chosen yet are asked for too
        opened = true
        if (embedded)
            return
        opening.restart()
        idle.restart()
    }
    function close() {
        opened = false
        market.preview = false
    }
    function take() {
        if (screen === "first") {
            mods.mainView = kind
        } else if (screen === "second") {
            mods.secondLower = kind
        } else if (screen === "night") {
            mods.nightSaver = kind
        } else if (kind > 100) {
            mods.ownSaver = kind - 100
        } else {
            mods.ownSaver = 0
            screenManager.screenSaver = kind
        }
        if (!embedded)
            close()
    }
    Component.onDestruction: if (screen === "second") market.preview = false
    // the forecast's way changed in its settings: its card is that way now
    onNowChanged: if (embedded && opened && screen === "second" && looks.indexOf(now) < 0) show(screen)
    function go(to) {
        slide.to = Math.max(0, Math.min(looks.length - 1, to))
        slide.restart()
    }
    // how far a card stands from the front one, d places away
    function offset(d) {
        return d < 0 ? d * (full + (embedded ? 20 : 18)) : d * (full + (embedded ? buttonY - full + 94 : 167))
    }

    NumberAnimation {
        id: opening
        target: car
        property: "grown"
        from: 0
        to: 1
        duration: 220
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: slide
        target: car
        property: "pos"
        duration: 220
        easing.type: Easing.OutCubic
    }
    Timer {
        id: idle
        interval: 10000
        running: false
        onTriggered: car.close()
    }

    Component {
        id: headerLine
        Loader {
            width: 720
            height: 72
            source: "qrc:/Main/Header/HeaderBar.qml"
            onLoaded: item.timeVisible = car.screen === "first" // as on the screen itself
        }
    }
    Rectangle {
        anchors.fill: parent
        color: "black"
    }
    Repeater {
        model: car.looks
        delegate: Item {
            id: card
            readonly property int look: modelData
            x: (720 - car.size) / 2
            y: car.cardTop * car.grown + car.offset(index - car.pos)
            width: car.size
            height: car.size
            visible: Math.abs(index - car.pos) < 1.5
            // the cards are pictures of the screens: nothing in them moves or weighs on the swipe
            Snapshot {
                scale: car.size / 720
                transformOrigin: Item.TopLeft
                clip: true
                // the one in front; then the next, then the one before. Once made, a card stays for the next time
                readonly property int away: index - Math.round(car.pos)
                wanted: away === 0 || (Math.abs(away) === 1 && car.turn > (away > 0 ? 0 : 1) && !finger.pressed && !slide.running)
                gently: away !== 0
                source: car.behind && card.look === car.now ? car.behind : null
                over: car.main ? headerLine : null
                side: car.full
                stamp: car.signature
                content: Component {
                    Item {
                        width: 720
                        height: 720
                        Loader {
                            sourceComponent: car.screen === "first" ? firstLook : car.screen === "second" ? secondLook : saverLook
                        }
                        Loader {
                            sourceComponent: car.main ? headerLine : null // a saver has no header
                        }
                    }
                }
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: card.look === car.now ? "#00C853" : "#5a5a5a"
                border.width: card.look === car.now ? 5 : 2
                radius: 22
                opacity: car.grown
            }
            Component {
                id: firstLook
                AirDatasView {
                    look: card.look
                }
            }
            Component {
                id: secondLook
                SummaryView {
                    width: 720
                    height: 720
                    lowerKind: card.look
                }
            }
            Component {
                id: saverLook
                Loader {
                    width: 720
                    height: 720
                    source: car.saverFile(card.look)
                }
            }
        }
    }

    // over the cards: their own buttons are not to be pressed
    MouseArea {
        id: finger
        anchors.fill: parent
        // the press came down on "Set up": a tap there opens the settings, a swipe from there scrolls like any other
        property bool onButton: false
        property real from: 0
        property real posFrom: 0
        property real last: 0
        property real speed: 0
        property bool moved: false
        onPressed: {
            slide.stop()
            idle.stop()
            from = last = mouse.y
            posFrom = car.pos
            speed = 0
            moved = false
            onButton = button.visible && mouse.x >= button.x && mouse.x <= button.x + button.width
                       && mouse.y >= button.y && mouse.y <= button.y + button.height
        }
        onPositionChanged: {
            speed = mouse.y - last
            last = mouse.y
            if (Math.abs(mouse.y - from) > 12)
                moved = true
            if (moved)
                car.pos = Math.max(-0.2, Math.min(car.looks.length - 0.8, posFrom - (mouse.y - from) / 480))
        }
        onReleased: {
            if (!car.embedded)
                idle.restart()
            if (moved) {
                var to = Math.round(car.pos)
                if (Math.abs(speed) > 6) // a flick goes on to the next one
                    to = speed < 0 ? Math.floor(car.pos) + 1 : Math.ceil(car.pos) - 1
                car.go(to)
            } else if (onButton) {
                var screen = car.screen, kind = car.kind
                car.take()
                car.setup(screen, kind)
            } else if (mouse.y >= car.cardTop && mouse.y <= car.cardTop + car.full
                       && Math.abs(mouse.x - 360) <= car.full / 2) {
                car.take()
            } else if (mouse.y < car.cardTop && car.front > 0) {
                car.go(car.front - 1)
            } else if (mouse.y > car.buttonY + 88 && car.front < car.looks.length - 1) {
                car.go(car.front + 1)
            } else if (!car.embedded) {
                car.close()
            }
        }
    }

    QText {
        anchors.horizontalCenter: parent.horizontalCenter
        y: car.buttonY - 56
        opacity: car.grown
        font.pixelSize: 32
        font.weight: Font.Medium
        text: (car.kind === car.now ? "\u2713  " : "") + (car.looks.length ? car.title(car.kind) : "")
    }
    Rectangle {
        id: button
        anchors.horizontalCenter: parent.horizontalCenter
        y: car.buttonY
        width: 320
        height: 76
        radius: 38
        color: "#2A2A2A"
        opacity: finger.pressed && finger.onButton && !finger.moved ? 0.5 : car.grown
        // the factory's own look of the first screen, the night dashboard and "HTC Home" have nothing to set
        visible: car.screen === "first" ? car.kind > 0 : car.kind !== 101 && !(car.screen === "second" && car.kind === 5)
        QText {
            anchors.centerIn: parent
            text: qsTr("Set up")
        }
    }
    Column {
        x: 660
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: car.cardTop + car.full / 2
        spacing: 18
        opacity: car.grown
        Repeater {
            model: car.looks.length
            Rectangle {
                width: 12
                height: 12
                radius: 6
                color: index === car.front ? "white" : "#505050"
            }
        }
    }
}
