import QtQuick 2.14
import Qing.Snow 1.0

// The fourth main screen: a month. Arrows go through the months, a tap on its name or leaving the screen comes back
// to this one. Weekends and the holidays that keep their date every year are red, days gone by are dim.
Item {
    id: page
    readonly property var region: Qt.locale(global.language === Global.LANG_RU ? "ru_RU" : "en_US")
    property var now: new Date()
    property int away: 0 // months from this one
    readonly property var shown: new Date(now.getFullYear(), now.getMonth() + away, 1)
    readonly property int month: shown.getMonth()
    readonly property int first: (shown.getDay() + 6) % 7 // the week starts on Monday
    readonly property int days: new Date(shown.getFullYear(), month + 1, 0).getDate()
    // day.month; moved days off are decided anew every year and are not shown
    readonly property var holidays: global.language === Global.LANG_RU
        ? ["1.1", "2.1", "3.1", "4.1", "5.1", "6.1", "7.1", "8.1", "23.2", "8.3", "1.5", "9.5", "12.6", "4.11"] : []

    // the program calls this on every page after a flick; a slow swipe says nothing, so the page looks for itself
    function restore() {
        away = 0
    }
    onVisibleChanged: if (!visible) away = 0
    Timer {
        interval: 500
        running: page.away !== 0
        repeat: true
        onTriggered: {
            var centre = page.mapToItem(null, page.width / 2, page.height / 2)
            if (centre.x < 0 || centre.x > 720)
                page.away = 0
        }
    }
    function capital(text) {
        return text.charAt(0).toUpperCase() + text.slice(1)
    }

    Timer { // midnight, or the time arriving from the network
        interval: 20 * 1000
        running: true
        repeat: true
        onTriggered: {
            var d = new Date()
            if (d.toDateString() !== page.now.toDateString()) // the clock may jump a month, not only a day
                page.now = d
        }
    }

    Rectangle { anchors.fill: parent; color: "black" }

    Repeater {
        model: 2
        Rectangle {
            x: index ? 614 : 30
            y: 88
            width: 76
            height: 76
            radius: 38
            color: "#1A1A1A"
            opacity: arrow.pressed ? 0.5 : 1
            Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -3; text: index ? "\u203a" : "\u2039"; color: "white"; font.pixelSize: 56 }
            MouseArea {
                id: arrow
                anchors.fill: parent
                anchors.margins: -12
                onClicked: page.away += index ? 1 : -1
            }
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 106
        text: page.capital(page.region.standaloneMonthName(page.month)) + " " + page.shown.getFullYear()
        color: "white"
        font.pixelSize: 36
        font.bold: true
        MouseArea {
            anchors.fill: parent
            anchors.margins: -16
            onClicked: page.away = 0
        }
    }

    Repeater {
        model: 7
        Text {
            x: 30 + index * 660 / 7
            y: 194
            width: 660 / 7
            horizontalAlignment: Text.AlignHCenter
            text: page.capital(page.region.standaloneDayName((index + 1) % 7, Locale.ShortFormat))
            font.pixelSize: 26
            color: index > 4 ? "#ff5a5a" : "#8a8a8a"
        }
    }

    Repeater {
        model: page.days
        Item {
            readonly property int day: index + 1
            readonly property int cell: page.first + index
            readonly property bool today: page.away === 0 && day === page.now.getDate()
            readonly property bool off: cell % 7 > 4 || page.holidays.indexOf(day + "." + (page.month + 1)) >= 0
            readonly property bool gone: page.away < 0 || (page.away === 0 && day < page.now.getDate())
            x: 30 + (cell % 7) * 660 / 7
            y: 238 + Math.floor(cell / 7) * 76
            width: 660 / 7
            height: 76
            Rectangle { anchors.centerIn: parent; width: 66; height: 66; radius: 33; color: "#00C853"; visible: parent.today }
            Text {
                anchors.centerIn: parent
                text: parent.day
                font.pixelSize: 36
                color: parent.today ? "black" : parent.off ? "#ff5a5a" : "white"
                opacity: parent.gone ? 0.4 : 1
            }
        }
    }
}
