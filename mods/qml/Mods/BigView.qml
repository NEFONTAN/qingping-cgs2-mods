import QtQuick 2.14

// The first screen with large readings, below the header. kind is mods.mainView: 2 three rows,
// 3 one big block and two small ones, 4 six tiles.
Item {
    id: view
    width: 720
    height: 720
    property int kind: 2
    readonly property var places: mods.places(kind)
    // left, top, width and height of each place, place 1 first
    readonly property var rects: kind === 4 ? [[16, 78, 336, 200], [368, 78, 336, 200], [16, 291, 336, 200],
                                               [368, 291, 336, 200], [16, 504, 336, 200], [368, 504, 336, 200]]
                               : kind === 3 ? [[16, 78, 688, 376], [16, 468, 336, 236], [368, 468, 336, 236]]
                                            : [[16, 78, 688, 200], [16, 291, 688, 200], [16, 504, 688, 200]]
    signal tapped(int airType)

    Clock { id: clock }

    function sensor(id) {
        switch (id) {
        case "time": return clock
        case "temp": return airdataController.airTEMP
        case "humi": return airdataController.airHUMI
        case "pm25": return airdataController.airPM25
        case "pm10": return airdataController.airPM10
        case "tvoc": return airdataController.airTVOC
        case "noise": return airdataController.airNoise
        }
        return airdataController.airCO2
    }

    Repeater {
        model: view.kind === 2 ? view.rects : []
        BigRow {
            x: modelData[0]
            y: modelData[1]
            width: modelData[2]
            height: modelData[3]
            reading: view.sensor(view.places[index])
            showGrade: index === 0
            onClicked: view.tapped(reading.airType)
        }
    }
    Repeater {
        model: view.kind === 2 ? [] : view.rects
        BigTile {
            x: modelData[0]
            y: modelData[1]
            width: modelData[2]
            height: modelData[3]
            large: view.kind === 3 && index === 0
            compact: view.kind === 4
            reading: view.sensor(view.places[index])
            onClicked: view.tapped(reading.airType)
        }
    }
}
