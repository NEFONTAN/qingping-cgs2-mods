import QtQuick 2.14
import Qing.Controls 1.0
import Qing.Frames 1.0
import "qrc:/Modules/SystemUpdate"

// The add-on's own updates. update.sh does the work: asked through /tmp/qp_update.want, it answers in
// /tmp/qp_update_status. Nothing goes out without a tap here.
QChildPage {
    id: page
    title: qsTr("Add-ons")
    property string version
    property string answer: ""
    readonly property var words: answer.split(" ")
    readonly property bool busy: ["checking", "downloading", "building", "restart"].indexOf(words[0]) >= 0
    readonly property bool installing: words[0] === "building" || words[0] === "restart"

    function put(file, text) {
        var request = new XMLHttpRequest()
        request.open("PUT", "file:///tmp/" + file)
        request.send(text)
    }
    function read(url, done) {
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState === XMLHttpRequest.DONE && request.responseText)
                done(request.responseText.trim())
        }
        request.open("GET", url)
        request.send()
    }
    function ask(what) {
        answer = what === "check" ? "checking" : "downloading"
        patience.restart()
        put("qp_update_status", answer) // an earlier answer is no answer
        put("qp_update.want", what)
    }
    function failure(why) {
        return why === "download" ? qsTranslate("SystemUpdatePage", "Download failed")
             : why === "firmware" ? qsTr("Not for your firmware")
             : why === "battery" ? qsTr("Put the device on the charger")
             : why === "memory" ? qsTr("Not enough memory, restart the device")
             : why === "signature" ? qsTr("The file is damaged or not the author's")
             : qsTranslate("SystemUpdatePage", "Install failed")
    }
    Component.onCompleted: read("file:///data/mods/VERSION", function (text) { page.version = text })
    Timer {
        interval: 500
        running: page.busy
        repeat: true
        onTriggered: page.read("file:///tmp/qp_update_status", function (text) { page.answer = text })
    }
    Timer {
        id: patience
        interval: 180000
        onTriggered: if (page.busy) page.answer = "error late"
    }

    StateIcon {
        id: sign
        anchors.top: parent.top
        anchors.topMargin: 60
        anchors.horizontalCenter: parent.horizontalCenter
        running: page.words[0] === "checking" || page.words[0] === "building"
        arrowRotation: page.words[0] === "downloading" ? 180 : 0
    }
    Column {
        anchors.top: sign.bottom
        anchors.topMargin: 60
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 20
        QText {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 26
            visible: text !== ""
            text: page.words[0] === "latest" ? qsTranslate("CheckUpdate", "Your system is up to date")
                  : page.words[0] === "error" ? page.failure(page.words[1]) : ""
        }
        QText {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 26
            opacity: 0.5
            text: qsTranslate("CheckUpdate", "Current version: ") + page.version
        }
        QText {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 26
            visible: page.words[0] === "new"
            text: qsTranslate("CheckUpdate", "New version available: ") + (page.words[1] || "")
        }
        QText {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 26
            color: "#314EFD"
            visible: page.words[0] === "downloading"
            text: qsTranslate("CheckUpdate", "Downloading... ")
        }
        QText {
            width: 600
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 26
            visible: page.installing
            text: qsTranslate("CheckUpdate", "The device will automatically restart after the installation is finished.")
        }
    }
    QButton {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !page.busy
        text: page.words[0] === "new" ? qsTranslate("CheckUpdate", "Update Now")
                                      : qsTranslate("CheckUpdate", "Check for Updates")
        onClicked: page.ask(page.words[0] === "new" ? "install" : "check")
    }
}
