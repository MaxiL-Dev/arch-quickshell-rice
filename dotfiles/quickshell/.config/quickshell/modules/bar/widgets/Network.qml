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
        color: Services.Network.connected ? Theme.colors.foreground : Theme.colors.warning
        text: Services.Network.icon
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Services.ShellState.toggleControlCenter()
    }
}
