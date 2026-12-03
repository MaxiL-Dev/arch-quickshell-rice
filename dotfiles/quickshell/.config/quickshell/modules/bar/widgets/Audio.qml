import QtQuick
import qs.config
import qs.services as Services

Rectangle {
    implicitWidth: label.implicitWidth + 14
    implicitHeight: 22
    radius: Theme.radius
    color: mouse.containsMouse ? Theme.colors.surfaceAlt : Theme.colors.surface

    Text {
        id: label
        anchors.centerIn: parent
        font.family: Theme.fontFamily
        font.pixelSize: 12
        color: Services.Audio.muted ? Theme.colors.subtext : Theme.colors.foreground
        text: Services.Audio.icon + " " + (Services.Audio.ready ? (Services.Audio.volumePercent + "%") : "--")
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor

        onClicked: (event) => {
            if (event.button === Qt.RightButton) {
                Services.ShellState.toggleControlCenter()
            } else {
                Services.Audio.toggleMute()
            }
        }

        onWheel: (wheel) => {
            Services.Audio.stepVolume(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
        }
    }
}
