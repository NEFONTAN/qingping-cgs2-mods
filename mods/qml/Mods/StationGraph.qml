import QtQuick 2.14
import QtQml.Models 2.14
import Qing.Controls 1.0
import Qing.Snow 1.0

// Twelve hours of one reading as columns of little lamps, from the program's own history.
Rectangle {
    id: graph
    width: 318
    height: 296
    radius: 28
    color: "#141414"

    property string reading: "co2"
    property string title: ""
    property string now: ""
    property color nowColor: "white"
    signal clicked()

    // oldest first; an hour with no record is null
    property var columns: []
    property string low: ""
    property string high: ""
    property bool waiting: false
    property int tries: 0

    readonly property var types: ({"co2": Global.AIR_CO2, "pm25": Global.AIR_PM25, "pm10": Global.AIR_PM10,
                                   "tvoc": Global.AIR_TVOC, "temp": Global.AIR_TEMP, "humi": Global.AIR_HUMI,
                                   "noise": Global.AIR_NOISE})

    // hidden under another page, the history is that page's to ask for: the program keeps one list for everybody
    function ask() {
        if (!lit)
            return
        waiting = true
        airdataController.getAirHistoryList(types[reading])
    }

    // the list comes newest first, one entry every so often: put each into its hour
    function take() {
        // the program fills its list without saying so: it has to be taken up anew to be seen
        rows.model = null
        rows.model = hourlyModel
        if (!rows.count && ++tries < 8) {
            readLater.restart() // the device says "done" before the list is there
            return
        }
        waiting = false
        var date = new Date()
        var minutes = date.getHours() * 60 + date.getMinutes()
        var hours = [], colors = [], last = 0, decimals = 0
        for (var h = 0; h < 12; h++)
            hours.push([])
        for (var i = 0; i < rows.count; i++) {
            var row = rows.objectAt(i)
            var time = /(\d{1,2}):(\d{2})\s*([AP]M)?/i.exec(row.time || row.stamp)
            var value = Number(row.value)
            if (!time)
                continue
            var hour = time[3] ? time[1] % 12 + (/P/i.test(time[3]) ? 12 : 0) : Number(time[1])
            var age = (minutes - hour * 60 - Number(time[2]) + 1440) % 1440
            if (age > 1380 && last === 0)
                age = 0 // written a moment after the minute we read
            if (age >= 720 || age < last - 60)
                break // older than twelve hours, or the day before at the same time
            last = age
            if (row.value === "" || isNaN(value) || value > 99998)
                continue
            var column = 11 - Math.floor(age / 60)
            if (hours[column].length === 0)
                colors[column] = row.tone
            hours[column].push(value)
            var dot = String(row.value).indexOf(".")
            if (dot >= 0)
                decimals = Math.max(decimals, String(row.value).length - dot - 1)
        }
        var means = hours.map(function (list) {
            return list.length ? list.reduce(function (a, b) { return a + b }, 0) / list.length : null
        })
        var known = means.filter(function (v) { return v !== null })
        var min = Math.min.apply(null, known), max = Math.max.apply(null, known)
        columns = means.map(function (v, index) {
            return v === null ? null : {"level": max > min ? 1 + Math.round((v - min) / (max - min) * 9) : 5,
                                        "color": colors[index]}
        })
        low = known.length ? min.toFixed(decimals) : ""
        high = known.length ? max.toFixed(decimals) : ""
    }

    Instantiator {
        id: rows
        model: null
        delegate: QtObject {
            property string value: model.modelValue
            property string tone: model.modelValueColor
            property string time: model.modelTime
            property string stamp: model.modelDatetime
        }
    }
    Connections {
        target: airdataController
        onGetHistoryFinished: {
            if (graph.waiting) {
                graph.tries = 0
                readLater.restart()
            }
        }
    }
    Timer {
        id: readLater
        interval: 600
        onTriggered: graph.take()
    }
    Timer {
        interval: 5 * 60 * 1000
        running: graph.lit
        repeat: true
        onTriggered: graph.ask()
    }
    // a moment after it appears, so that whatever opened it is drawn first
    Timer {
        id: soon
        interval: 300
        running: true
        onTriggered: graph.ask()
    }
    onReadingChanged: {
        columns = []
        low = high = ""
        soon.restart()
    }
    readonly property bool lit: visible && screenManager.isScreenOn
    onLitChanged: if (lit) soon.restart()

    QText {
        x: 22
        y: 14
        font.pixelSize: 24
        opacity: 0.6
        text: graph.title
    }
    QNumber {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 6
        font.pixelSize: 40
        color: graph.nowColor
        text: graph.now
    }
    Row {
        x: 22
        y: 60
        spacing: 6
        Repeater {
            model: 12
            Column {
                readonly property var hour: graph.columns[index] || null
                spacing: 4
                Repeater {
                    model: 10
                    Rectangle {
                        width: 17
                        height: 14
                        radius: 3
                        color: hour && 9 - index < hour.level ? hour.color : "#222222"
                    }
                }
            }
        }
    }
    QText {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 130
        visible: graph.low === ""
        font.pixelSize: 24
        opacity: 0.5
        text: qsTr("No history yet")
    }
    QText {
        x: 22
        y: 248
        visible: graph.low !== ""
        font.pixelSize: 20
        opacity: 0.45
        text: qsTr("min %1").arg(graph.low)
    }
    QText {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 248
        visible: graph.high !== ""
        font.pixelSize: 20
        opacity: 0.45
        text: qsTr("max %1").arg(graph.high)
    }
    MouseArea {
        anchors.fill: parent
        onClicked: graph.clicked()
    }
}
