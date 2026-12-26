import QtQuick 2.14

// What "Large names" shows. Until a set is chosen it is the factory's: its seven sensors, its order and
// its memory of the big one. A chosen set lives in the add-on's settings, so the program never sees "clock".
QtObject {
    id: set
    readonly property var names: ({"co2": "airCO2", "temp": "airTEMP", "humi": "airHUMI", "pm25": "airPM25",
                                   "pm10": "airPM10", "tvoc": "airTVOC", "noise": "airNoise", "time": "airTIME"})
    property Clock clock: Clock {}
    property int look: mods.mainView // the look this screen shows: a carousel's card may show another

    // a function, not a property: the screen is filled again from the same signal that would update one
    function own() {
        return look === 1 && mods.largeSet !== ""
    }
    function reading(name) {
        if (name === "airTIME")
            return clock
        return airdataController[name || "airCO2"]
    }
    function chosen() {
        var list = mods.largeSet.split(",").map(function (id) { return names[id] })
        return list.filter(function (name) { return name !== undefined }).slice(0, 7)
    }
    function main() {
        if (!own())
            return global.currentSensorNameOfDataPage
        var list = chosen(), name = names[mods.largeMain]
        return list.indexOf(name) >= 0 ? name : list[0]
    }
    // the seven places of the factory screen, the big one first; "" is an empty place
    function places() {
        if (!own())
            return global.getDataPageSensors()
        var list = chosen(), at = list.indexOf(main())
        list = list.slice(at).concat(list.slice(0, at))
        while (list.length < 7)
            list.push("")
        return list
    }
    function picked(name) {
        if (!own()) {
            global.currentSensorNameOfDataPage = name
            return
        }
        for (var id in names)
            if (names[id] === name)
                mods.largeMain = id
    }
}
