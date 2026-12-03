import QtQuick
import qs.config

Text {
    font.family: Theme.fontFamily
    font.pixelSize: 13
    color: Theme.colors.foreground

    function updateTime() {
        text = Qt.formatDateTime(new Date(), "ddd dd MMM  HH:mm")
    }

    Component.onCompleted: updateTime()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: updateTime()
    }
}
