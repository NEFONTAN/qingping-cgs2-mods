import QtQuick 2.14

// the upper or lower half of a flip card with its number: the whole card seen through a window of half its height
Item {
    id: half
    property bool lower: false
    property string text
    property real shade: 0
    height: 116
    width: 280
    clip: true
    Rectangle {
        y: half.lower ? -half.height : 0
        width: half.width
        height: half.height * 2
        radius: 22
        gradient: Gradient {
            GradientStop { position: 0; color: "#ffffff" }
            GradientStop { position: 0.5; color: "#e6e7ea" }
            GradientStop { position: 0.501; color: "#d3d5d9" }
            GradientStop { position: 1; color: "#f4f5f6" }
        }
        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 7
            text: half.text
            color: "#1d1f23"
            font.family: "DIN Condensed"
            font.pixelSize: 218
        }
        Rectangle {
            anchors.fill: parent
            radius: 22
            color: "black"
            opacity: half.shade
        }
    }
}
