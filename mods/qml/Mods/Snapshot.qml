import QtQuick 2.14

// A screen shown as a picture of itself: put together, photographed once it has settled, then taken down. A picture
// does not move and costs nothing to drag about, and there is nothing in it to press by mistake.
Item {
    id: shot
    width: 720
    height: 720
    property Component content
    property Item source: null  // already on the screen looking like this: photographed, nothing is put together
    property Component over     // what that item does not include, laid over its picture
    property int side: 440      // the picture's size: as large as it is ever shown for long
    property bool wanted: true  // a card far from the front one waits
    property bool gently: false // put together in the background
    property var stamp          // another value: the picture is taken anew
    property bool instant: false // another value: the screen itself at once, not the old picture until the new one
    property bool taken: false
    property bool stale: false  // the picture stays up until its turn comes to be taken anew
    property bool live: false
    property real takenAt: 0

    function keep(result) {
        still.source = result.url // at once: the grab lives no longer than the call, the image keeps it
        taken = true
        stale = false
        takenAt = Date.now()
        live = false
    }
    function make() {
        if (!source || !source.grabToImage(function (result) { shot.keep(result) }, Qt.size(side, side)))
            live = true
    }
    // as soon as it may: a screen that has to be put together waits for its turn, one card at a time
    function renew() {
        if (source)
            make()
        else {
            stale = true
            if (wanted && visible && !live)
                make()
        }
    }
    Component.onCompleted: if (wanted || source) make()
    onWantedChanged: if (visible && wanted && (!taken || stale) && !live) make()
    onStampChanged: {
        if (live) {
            if (settle.running)
                settle.restart() // the one being put together has just changed
        } else if (taken) {
            if (instant)
                taken = false
            renew()
        }
    }
    onVisibleChanged: {
        if (!visible)
            live = false // nothing is left running behind a closed gallery
        else if (taken) {
            if (source || Date.now() - takenAt > 60 * 1000)
                renew()  // the screen as it is now; another one once its clock is behind
            else if (stale && wanted)
                make()
        } else if (wanted)
            make()
    }

    Item { // what is photographed: without the scale its owner gives the whole
        id: frame
        anchors.fill: parent
        Loader {
            anchors.fill: parent
            active: shot.live
            asynchronous: shot.gently
            sourceComponent: shot.content
            onLoaded: settle.restart()
        }
    }
    Rectangle { // a picture is clear where its screen is black: what is being put together must not show through
        anchors.fill: parent
        color: "black"
        visible: shot.taken
    }
    Image { // over the screen that is being put together for the next picture
        id: still
        anchors.fill: parent
        visible: shot.taken
    }
    Loader {
        active: shot.taken && shot.source !== null && !shot.live
        sourceComponent: shot.over
    }
    Timer {
        id: settle
        interval: 500 // the figures are in and the drawn parts are painted by then
        onTriggered: {
            if (!shot.live || !shot.visible)
                return
            var of = shot.stamp
            var done = function (result) {
                if (of === shot.stamp)
                    shot.keep(result)
                else
                    settle.restart() // another look was chosen while this one was being photographed
            }
            if (!frame.grabToImage(done, Qt.size(shot.side, shot.side)))
                restart() // not on the screen yet
        }
    }
}
