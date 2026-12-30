import QtQuick 2.14

// hours or minutes: when the number changes, the upper flap falls and uncovers the new one
Item {
    id: card
    property string value
    property string before
    property string after
    property real turn: 1 // 0 the old number, 1 the new one
    width: 280
    height: 232
    onValueChanged: {
        if (value === after)
            return
        before = after === "" ? value : after
        after = value
        fall.restart()
    }
    Component.onCompleted: before = after = value
    NumberAnimation { id: fall; target: card; property: "turn"; from: 0; to: 1; duration: 500; easing.type: Easing.InOutQuad }

    FlipHalf { text: card.after }
    FlipHalf { lower: true; y: 116; text: card.turn < 1 ? card.before : card.after }
    FlipHalf { // the flap on its way down
        text: card.before
        visible: card.turn < 0.5
        shade: card.turn * 0.5
        transform: Scale { origin.y: 116; yScale: 1 - 2 * card.turn }
    }
    FlipHalf {
        lower: true
        y: 116
        text: card.after
        visible: card.turn >= 0.5 && card.turn < 1
        shade: (1 - card.turn) * 0.5
        transform: Scale { yScale: 2 * card.turn - 1 }
    }
    Rectangle { y: 114; width: 280; height: 4; color: "#8d9096" }
    Rectangle { x: -4; y: 100; width: 10; height: 32; radius: 5; color: "#b9bcc1" }
    Rectangle { x: 274; y: 100; width: 10; height: 32; radius: 5; color: "#b9bcc1" }
}
