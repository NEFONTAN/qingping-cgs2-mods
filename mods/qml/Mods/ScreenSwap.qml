import QtQuick 2.14
import "common.js" as Common

// Shows another screen by the clock: at night turns the night saver on by itself, and by day, if asked,
// changes the first screen for the second one (or the screen saver) and back. A touch puts both off; alarms
// and the over-limit window are never covered. Two claps change it too.
Item {
    id: swap
    // by the clock only when the claps are not the way chosen
    readonly property bool byTime: mods.swapOn && !mods.clapOn
    property var outer     // the stack alarms and windows open on
    property var inner     // the stack the screen saver opens on
    property var saver     // the screen saver component
    property var page      // the main page
    property int shown: 0  // seconds the current screen has been on
    property int pause: 0  // seconds left after the last touch before screens change again
    property int idle: 0   // seconds without a touch, counted at night
    property int nightWait: 60
    property string opened: "" // why the saver is up because of us: "night", "swap", "clap", or "" when not ours
    anchors.fill: parent
    z: 100

    function isNight() {
        var d = new Date()
        return mods.nightEnabled && Common.inside(d.getHours() * 60 + d.getMinutes(), mods.nightFrom, mods.nightTo)
    }
    // "first", "second" (the other screen of the pair) or "" when nothing is to be changed
    function place() {
        if (outer.depth !== 1 || (page && page.carouselOpen))
            return ""
        if (opened === "swap")
            return "second"
        if (inner.depth !== 1 || !page)
            return ""
        var name = page.shownPage()
        if (name === "airDatasView")
            return "first"
        return name === "summaryView" && mods.swapTo === 0 ? "second" : ""
    }
    function openSaver(why) {
        inner.push(saver)
        opened = why
    }
    function hideSaver() {
        if (opened !== "" && inner.depth > 1)
            inner.pop()
        opened = ""
    }
    function tick() {
        if (opened !== "" && inner.depth === 1)
            opened = "" // closed by the program
        var night = isNight()
        if (!screenManager.isScreenOn || (opened === "night" && !night)) {
            hideSaver()
            shown = 0
            idle = 0
            return
        }
        if (night) {
            idle += timer.interval / 1000
            shown = 0
            if (opened === "swap")
                opened = "night"
            else if (opened === "" && idle >= nightWait && outer.depth === 1 && inner.depth === 1)
                openSaver("night")
            return
        }
        idle = 0
        if (!swap.byTime) {
            if (opened !== "clap")
                hideSaver()
            shown = 0
            return
        }
        if (pause > 0) {
            pause--
            shown = 0
            return
        }
        var where = place()
        shown = where === "" ? 0 : shown + 1
        if (where === "first" && shown >= mods.swapFirst) {
            shown = 0
            if (mods.swapTo > 0) {
                saverPreview.night = mods.swapTo === 2 // the night picture by day too
                openSaver("swap")
            } else
                page.showPage("summaryView")
        } else if (where === "second" && shown >= mods.swapSecond) {
            shown = 0
            if (opened === "swap")
                hideSaver()
            else
                page.showPage("airDatasView")
        }
    }

    // Two claps: a saver that is up goes away; else the other screen of the pair. A dark screen is only lit.
    function clapped() {
        if (!screenManager.isScreenOn) {
            if (mods.clapWake)
                screenManager.requestScreenOn()
            return
        }
        if (outer.depth !== 1 || (page && page.carouselOpen))
            return
        if (inner.depth > 1) {
            if (opened !== "")
                hideSaver()
            else if (screenManager.closeScreenSaver) // the program's own saver: the way it closes it itself
                screenManager.closeScreenSaver()
            else
                inner.pop()
        } else {
            var name = page ? page.shownPage() : ""
            if (name === "airDatasView" && mods.swapTo > 0) {
                saverPreview.night = mods.swapTo === 2
                openSaver("clap")
            } else if (name === "airDatasView")
                page.showPage("summaryView")
            else if (name === "summaryView")
                page.showPage("airDatasView")
            else
                return
        }
        idle = 0 // as after a touch
    }

    // The program asked for its saver while ours was up (it asks once): the saver on screen is its own now,
    // so the morning or the swap does not close it.
    Connections {
        target: screenManager
        onOpenScreenSaver: { // written the old way: the device's Qt 5.14 does not know the new one
            if (swap.opened === "")
                return
            swap.opened = ""
            saverPreview.night = false
        }
    }
    // Nothing to do with both off. Changing screens counts seconds; the night alone is looked at every ten.
    Timer {
        id: timer
        interval: swap.byTime ? 1000 : 10000
        running: swap.byTime || mods.nightEnabled
        repeat: true
        onTriggered: swap.tick()
        onRunningChanged: if (!running) swap.hideSaver()
    }
    MouseArea {
        anchors.fill: parent
        visible: swap.byTime || mods.nightEnabled || mods.clapOn
        onPressed: {
            swap.pause = mods.swapPause
            swap.shown = 0
            swap.idle = 0
            var ours = swap.opened !== "" && swap.inner.depth > 1
            swap.hideSaver()
            // the touch that only closes the saver goes no further; under an alarm window it is the window's
            if (!ours || swap.outer.depth !== 1)
                mouse.accepted = false
        }
    }
}
