import QtQuick 2.14

// Tells a swipe up or down on the main screens from the sideways one that changes them. The first pixels of
// a drag decide, once: mostly vertical, and the sideways pages are held still for this touch; else it is theirs.
Item {
    id: catcher
    property var view             // the sideways PathView inside
    property bool allowed: true
    default property alias content: area.data
    signal swiped()

    MouseArea {
        id: area
        anchors.fill: parent
        property bool done: false
        drag.target: catcher.allowed ? ghost : null
        drag.axis: Drag.YAxis
        drag.filterChildren: true
        drag.threshold: 30
        onPressed: {
            done = false
            ghost.y = 0
        }
        Item {
            id: ghost
            onYChanged: if (area.drag.active && !area.done && Math.abs(y) > 25) {
                area.done = true
                catcher.swiped()
            }
        }
    }
    // on top, taking nothing: it only looks which way the finger went
    Item {
        anchors.fill: parent
        PointHandler {
            enabled: catcher.allowed
            property bool decided: false
            property bool held: false // the pages are held still by us
            function free() {
                decided = false
                if (held) {
                    held = false
                    catcher.view.interactive = true
                }
                area.drag.target = Qt.binding(function () { return catcher.allowed ? ghost : null })
            }
            onActiveChanged: if (!active) free()
            onPointChanged: {
                if (decided || !active)
                    return
                var dx = point.position.x - point.pressPosition.x
                var dy = point.position.y - point.pressPosition.y
                if (Math.max(Math.abs(dx), Math.abs(dy)) < 6)
                    return
                decided = true
                if (Math.abs(dy) > Math.abs(dx)) {
                    held = true
                    catcher.view.interactive = false
                } else {
                    area.drag.target = null
                }
            }
        }
    }
}
