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
        color: Theme.colors.foreground
        text: Services.Brightness.icon + " " + Services.Brightness.percent + "%"
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Services.ShellState.toggleControlCenter()
        onWheel: (wheel) => {
            Services.Brightness.stepBrightness(wheel.angleDelta.y > 0 ? 5 : -5)
        }
    }
}
