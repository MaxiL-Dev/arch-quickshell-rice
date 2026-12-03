import QtQuick
import qs.config
import qs.services as Services

Rectangle {
    implicitWidth: label.implicitWidth + 14
    implicitHeight: 22
    radius: Theme.radius
    color: Services.ShellState.controlCenterOpen
           ? Theme.colors.accent
           : (mouse.containsMouse ? Theme.colors.surfaceAlt : Theme.colors.surface)

    Text {
        id: label
        anchors.centerIn: parent
        font.family: Theme.fontFamily
        font.pixelSize: 12
        color: Services.ShellState.controlCenterOpen
               ? Theme.colors.background
               : (Services.Notifications.dnd ? Theme.colors.warning : Theme.colors.foreground)
        text: {
            const glyph = Services.Notifications.dnd ? "󰂛" : (Services.Notifications.count > 0 ? "󰂚" : "󰂜")
            return Services.Notifications.count > 0 ? (glyph + " " + Services.Notifications.count) : glyph
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (event) => {
            if (event.button === Qt.RightButton) {
                Services.Notifications.toggleDnd()
            } else {
                Services.ShellState.toggleControlCenter()
            }
        }
    }
}
