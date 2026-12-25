import QtQuick 2.0
import QtQuick.Layouts 1.3
import Qing.Controls 1.0
import Qing.Frames 1.0

QBlankItem {
    showBackground: true
    opacity: enabled ? 1 : 0.4
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 30
        anchors.rightMargin: 30
        spacing: 0
        Image {
            source: "qrc:/modules/screen/backlight_min.png"
        }
        QSlider {
            Layout.fillWidth: true
            Layout.fillHeight: true
            stepSize: 10
            from: 0
            to: 500
            Component.onCompleted: value = mods.minBrightness
            onMoved: mods.minBrightness = value
        }
        Image {
            source: "qrc:/modules/screen/backlight_max.png"
        }
    }
}
