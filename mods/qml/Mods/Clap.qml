import QtQuick 2.14

// Two claps, and three. clap.sh listens on the device while asked in /tmp/qp_clap.ini and counts into /tmp/qp_clap how
// many times it heard two and how many times three; this reads the counts.
Item {
    id: clap
    property bool trying: false // the page where claps are tried is open
    // two mean the screen, and while the radio plays the station; three the radio itself, heard through it too
    readonly property bool two: !radio.playing && (screenManager.isScreenOn && trying || mods.clapOn && (screenManager.isScreenOn || mods.clapWake))
    readonly property bool next: mods.clapNext && mods.radioOn && radio.playing
    readonly property bool three: mods.clapRadio && mods.radioOn && (screenManager.isScreenOn || radio.playing)
    readonly property bool listening: two || three || next
    property var counts: null // at the last look; null before the first one
    signal heard()
    signal skip()
    signal thrice()

    function tell() {
        var request = new XMLHttpRequest()
        request.open("PUT", "file:///tmp/qp_clap.ini")
        request.send(listening ? "level=" + mods.clapLevel + "\n" + (three ? "three=1\n" : "") + (next ? "next=1\n" : "") : "")
    }
    function look() {
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE || !request.responseText)
                return
            var now = request.responseText.trim().split(" ").map(Number), was = clap.counts
            clap.counts = now
            if (!was || !clap.listening || ringtoneManager.isPlaying())
                return
            if (now[0] > was[0] && clap.two)
                clap.heard()
            if (now[0] > was[0] && clap.next)
                clap.skip()
            if (now[1] > was[1] && clap.three)
                clap.thrice()
        }
        request.open("GET", "file:///tmp/qp_clap")
        request.send()
    }
    function again() {
        counts = null
        Qt.callLater(tell) // once for changes that come together: two writings of a file may end in the wrong order
    }
    onListeningChanged: again()
    onThreeChanged: again()
    onNextChanged: again()
    Connections {
        target: mods
        onClapLevelChanged: clap.again()
    }
    Component.onCompleted: tell()
    Timer {
        interval: 200
        running: clap.listening
        repeat: true
        onTriggered: clap.look()
    }
}
