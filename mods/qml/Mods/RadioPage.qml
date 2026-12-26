import QtQuick 2.14
import QtQuick.Controls 2.0
import Qing.Controls 1.0
import Qing.Frames 1.0

// The radio: the station's name in a circle, dots around it lighting outwards with the sound. A swipe
// changes the station.
QPage {
    id: control
    title: qsTr("Radio")
    initialItem: Item {
        id: player
        property bool loud: false // the volume slider is out
        Component.onCompleted: radio.pageShown = true
        Component.onDestruction: radio.pageShown = false

        Rectangle {
            anchors.fill: parent
            opacity: 0.35
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: radio.colours[1]
                }
                GradientStop {
                    position: 0.75
                    color: "black"
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            property real from
            onPressed: from = mouse.x
            onReleased: if (Math.abs(mouse.x - from) > 120) radio.step(mouse.x < from ? 1 : -1)
        }

        Item { // the dots, mirrored left and right: the louder a band, the farther its spoke is lit
            x: 360
            y: 300
            Repeater {
                model: 32
                Item {
                    id: spoke
                    readonly property real level: radio.levels[(index < 16 ? index : 31 - index) % 12]
                    rotation: index * 11.25
                    Repeater {
                        model: 4
                        Rectangle {
                            x: -width / 2
                            y: -(158 + 24 * index) - height / 2
                            width: 14 - 1.5 * index
                            height: width
                            radius: width / 2
                            color: radio.colour
                            opacity: spoke.level > 0.2 + 0.2 * index ? 1 - 0.15 * index : 0.12
                        }
                    }
                }
            }
        }
        Rectangle {
            x: 360 - width / 2
            y: 300 - height / 2
            width: 270
            height: width
            radius: width / 2
            scale: 1 + 0.025 * (radio.levels[0] + radio.levels[1] + radio.levels[2]) // the low notes beat
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: radio.colours[0]
                }
                GradientStop {
                    position: 1
                    color: radio.colours[1]
                }
            }
            QText {
                anchors.centerIn: parent
                width: 248
                height: 180
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                fontSizeMode: Text.Fit
                minimumPixelSize: 20
                font.pixelSize: 56
                font.bold: true
                textFormat: Text.PlainText // the name may come from the catalogue
                text: radio.name
            }
        }

        QText {
            y: 546
            width: parent.width
            visible: !player.loud && !radio.sounding
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 24
            opacity: 0.6
            text: radio.stateText
        }
        Rectangle { // above the buttons while the volume is being set
            x: 30
            y: 505
            width: 660
            height: 84
            radius: 24
            color: "#1C1C1E"
            visible: player.loud
            QText {
                x: 30
                anchors.verticalCenter: parent.verticalCenter
                opacity: 0.5
                text: qsTr("Volume")
            }
            QSlider {
                x: 230
                width: 405
                height: parent.height
                from: 0
                to: 100
                stepSize: 5
                live: false
                value: mods.radioVolume
                onPressedChanged: {
                    fold.restart()
                    if (!pressed)
                        mods.radioVolume = Math.round(value) // as the factory volume does
                }
            }
        }
        Timer {
            id: fold
            interval: 4000
            onTriggered: player.loud = false
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 594
            spacing: 34
            MediaButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 80
                icon: "volume"
                onClicked: {
                    player.loud = !player.loud
                    fold.restart()
                }
            }
            MediaButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 90
                icon: "prev"
                onClicked: radio.step(-1)
            }
            MediaButton {
                size: 112
                bright: true
                icon: radio.playing ? "pause" : "play"
                onClicked: radio.toggle()
            }
            MediaButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 90
                icon: "next"
                onClicked: radio.step(1)
            }
            MediaButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 80
                icon: "list"
                onClicked: control.mainStackView.push(stationsPage)
            }
        }
        MediaButton {
            x: 24
            y: 24
            size: 68
            icon: "back"
            onClicked: control.exited()
        }
        MediaButton {
            x: 720 - 24 - width
            y: 24
            size: 68
            icon: "gear"
            onClicked: control.mainStackView.push(settingsPage)
        }
    }

    Component {
        id: settingsPage
        RadioSettingsPage {
            onExited: control.mainStackView.pop()
            onTest: control.mainStackView.push(ear)
        }
    }
    Component {
        id: ear
        ClapPage {
            times: mods.clapRadio && mods.clapNext ? 0 : mods.clapRadio ? 3 : 2
            onExited: control.mainStackView.pop()
        }
    }

    Component {
        id: filterPage
        QChildPage {
            title: qsTr("Filter")
            onExited: control.mainStackView.pop()
            Column {
                x: 30
                spacing: 12
                QText {
                    font.pixelSize: 25
                    opacity: 0.5
                    text: qsTr("Genre")
                }
                Row { // not genres: everything, or the stations of the weather's town
                    spacing: 12
                    Repeater {
                        model: [["", qsTr("All")], ["local", qsTr("Local")]]
                        RadioChip {
                            width: 324
                            text: modelData[1]
                            chosen: radio.genre === modelData[0]
                            onClicked: radio.choose(modelData[0], radio.order)
                        }
                    }
                }
                Grid {
                    columns: 4
                    spacing: 12
                    Repeater {
                        model: radio.genres.length
                        RadioChip {
                            width: 156
                            text: radio.genres[index][1]
                            chosen: radio.genre === radio.genres[index][0]
                            onClicked: radio.choose(radio.genres[index][0], radio.order)
                        }
                    }
                }
                QText {
                    font.pixelSize: 25
                    opacity: 0.5
                    text: qsTr("First")
                }
                Row {
                    spacing: 12
                    Repeater {
                        model: radio.orders.length
                        RadioChip {
                            text: radio.orders[index][1]
                            chosen: radio.order === radio.orders[index][0]
                            onClicked: radio.choose(radio.genre, radio.orders[index][0])
                        }
                    }
                }
                Item {
                    width: 1
                    height: 8
                }
                Rectangle {
                    width: 660
                    height: 80
                    radius: 40
                    color: "#00C853"
                    opacity: show.pressed ? 0.6 : 1
                    QText {
                        anchors.centerIn: parent
                        text: radio.catalogueState !== "ready" || radio.sorting ? qsTr("Show")
                              : qsTr("Show: %1").arg(radio.found.length)
                    }
                    MouseArea {
                        id: show
                        anchors.fill: parent
                        onClicked: control.mainStackView.pop()
                    }
                }
            }
        }
    }

    Component {
        id: stationsPage
        QChildPage {
            id: stations
            property bool all: false
            title: qsTr("Stations")
            onExited: control.mainStackView.pop()
            Component.onCompleted: radio.fill()

            Row {
                id: tabs
                x: 30
                y: 4
                spacing: 12
                Repeater {
                    model: [qsTr("Favourites"), qsTr("All stations")]
                    RadioChip {
                        width: 324
                        height: 64
                        text: modelData
                        chosen: (index === 1) === stations.all
                        onClicked: stations.all = index === 1
                    }
                }
            }
            Rectangle { // what the catalogue shows, a tap changes it
                id: filter
                x: 30
                anchors.top: tabs.bottom
                anchors.topMargin: 12
                visible: stations.all
                width: 660
                height: stations.all ? 64 : 0
                radius: 32
                color: touch.pressed ? "#1C1C1E" : "transparent"
                border.width: 2
                border.color: "#3A3A3C"
                QText {
                    x: 28
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 27
                    text: radio.filterText
                }
                QText {
                    anchors.right: parent.right
                    anchors.rightMargin: 28
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 27
                    opacity: 0.5
                    text: qsTr("Change") + " ›"
                }
                MouseArea {
                    id: touch
                    anchors.fill: parent
                    onClicked: control.mainStackView.push(filterPage)
                }
            }

            ListView {
                id: list
                readonly property var shown: stations.all ? radio.found : radio.favourites
                x: 30
                width: 660
                anchors.top: filter.bottom
                anchors.topMargin: stations.all ? 12 : 2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                clip: true
                spacing: 12
                model: shown.length
                // a station leaves the favourites only by a second tap, on "Remove": a stray one does nothing
                property string doubt: "" // the stream whose row asks
                onDoubtChanged: if (doubt) forget.restart()
                onMovementStarted: doubt = ""
                Timer {
                    id: forget
                    interval: 3000
                    onTriggered: list.doubt = ""
                }
                delegate: Rectangle {
                    id: row
                    readonly property var station: list.shown[index] || ["", ""]
                    readonly property bool starred: radio.isFavourite(station)
                    readonly property bool asking: starred && list.doubt === station[1]
                    width: list.width
                    height: 84
                    radius: 22
                    color: press.pressed ? "#2C2C2E" : "#1C1C1E"
                    onStarredChanged: star.requestPaint()
                    MouseArea {
                        id: press
                        anchors.fill: parent
                        onClicked: {
                            if (list.doubt) { // a tap beside "Remove" takes the question back
                                list.doubt = ""
                                return
                            }
                            radio.select(row.station)
                            control.mainStackView.pop()
                        }
                    }
                    QText {
                        x: 28
                        width: parent.width - (row.asking ? 230 : 138)
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        color: row.station[1] === radio.current[1] ? radio.colour : "white"
                        text: row.station[0]
                    }
                    Canvas {
                        id: star
                        anchors.right: parent.right
                        anchors.rightMargin: 22
                        anchors.verticalCenter: parent.verticalCenter
                        width: 48
                        height: 48
                        visible: !row.asking
                        onPaint: {
                            var c = getContext("2d")
                            c.reset()
                            c.beginPath()
                            for (var i = 0; i < 10; i++) {
                                var a = -Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? 10 : 22
                                c.lineTo(24 + r * Math.cos(a), 25 + r * Math.sin(a))
                            }
                            c.closePath()
                            c.lineWidth = 3
                            c.strokeStyle = row.starred ? "#FFC400" : "#8E8E93"
                            c.stroke()
                            if (row.starred) {
                                c.fillStyle = "#FFC400"
                                c.fill()
                            }
                        }
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.asking
                        width: 176
                        height: 60
                        radius: 30
                        color: "#FF453A"
                        QText {
                            anchors.centerIn: parent
                            text: qsTr("Remove")
                        }
                    }
                    MouseArea {
                        anchors.right: parent.right
                        width: row.asking ? 200 : 100
                        height: parent.height
                        onClicked: {
                            if (row.starred && !row.asking) {
                                list.doubt = row.station[1]
                                return
                            }
                            list.doubt = ""
                            var view = list, at = view.contentY // the row is rebuilt under the finger
                            radio.star(row.station)
                            view.contentY = at
                            view.returnToBounds()
                        }
                    }
                }
                QText {
                    anchors.centerIn: parent
                    width: parent.width - 60
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    opacity: 0.6
                    visible: list.count === 0
                    text: !stations.all ? qsTr("Empty. Mark stations with the star in \"All\"")
                          : radio.catalogueState === "error" || radio.failed ? qsTr("The list did not load. Tap to retry")
                          : radio.catalogueState !== "ready" || radio.sorting ? qsTr("Loading the list...")
                          : qsTr("Nothing found")
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: stations.all && (radio.catalogueState === "error" || radio.failed)
                    onClicked: radio.fill()
                }
            }
        }
    }
}
