import QtQuick 2.14

// The kitchen timer. Its moment is kept in the settings, so a restart of the program does not lose it.
Item {
    id: countdown
    readonly property bool running: Number(mods.timerEnd) > 0
    readonly property bool active: running || mods.timerLeft > 0
    property int remaining: 0 // seconds
    signal finished()

    function clockOf(seconds) {
        var h = Math.floor(seconds / 3600), m = Math.floor(seconds / 60) % 60, s = seconds % 60
        var tail = (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
        return h > 0 ? h + ":" + tail : tail
    }
    function recents() {
        return mods.timerRecent ? mods.timerRecent.split(",").map(Number) : []
    }
    function start(seconds) {
        if (seconds <= 0)
            return
        mods.timerTotal = seconds
        mods.timerLeft = 0
        mods.timerEnd = String(Date.now() + seconds * 1000)
        var recent = recents().filter(function (one) { return one !== seconds })
        recent.unshift(seconds)
        mods.timerRecent = recent.slice(0, 3).join(",")
        look()
    }
    function pause() {
        mods.timerLeft = Math.max(1, Math.ceil((Number(mods.timerEnd) - Date.now()) / 1000))
        mods.timerEnd = ""
        look()
    }
    function resume() {
        mods.timerEnd = String(Date.now() + mods.timerLeft * 1000)
        mods.timerLeft = 0
        look()
    }
    function cancel() {
        mods.timerEnd = ""
        mods.timerLeft = 0
        look()
    }
    function look() {
        if (!running) {
            remaining = mods.timerLeft
            return
        }
        var rest = Number(mods.timerEnd) - Date.now()
        if (rest > 0) {
            remaining = Math.ceil(rest / 1000)
            return
        }
        remaining = 0
        mods.timerEnd = ""
        if (rest > -600000) // long past, the device was off: nothing rings
            finished()
    }
    Timer {
        interval: 200
        running: countdown.running
        repeat: true
        onTriggered: countdown.look()
    }
    Component.onCompleted: remaining = running ? Math.max(0, Math.ceil((Number(mods.timerEnd) - Date.now()) / 1000))
                                          : mods.timerLeft
}
