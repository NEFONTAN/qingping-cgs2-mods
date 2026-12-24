import QtQuick 2.0

Item {
    id: control
    property bool running: false
    property var found: ({})

    function read() {
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            var fresh = {}
            try {
                var note = JSON.parse(request.responseText)
                if (Date.now() / 1000 - note.time < 3 * 3600)
                    fresh = note
            } catch (error) {
            }
            control.found = fresh
        }
        request.open("GET", "file:///tmp/qp_outdoor.json")
        request.send()
    }

    Timer {
        interval: control.found.time ? 60 * 1000 : 5 * 1000
        running: control.running
        repeat: true
        triggeredOnStart: true
        onTriggered: control.read()
    }
}
