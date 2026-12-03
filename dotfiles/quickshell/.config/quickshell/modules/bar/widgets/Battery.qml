import QtQuick
import qs.config
import qs.services

Rectangle {
    implicitWidth: label.implicitWidth + 16
    implicitHeight: 22
    radius: Theme.radius
    color: Theme.colors.surface

    Text {
        id: label
        anchors.centerIn: parent
        font.family: Theme.fontFamily
        font.pixelSize: 12
        color: SystemInfo.batteryPercent <= 20 && SystemInfo.onBattery
               ? Theme.colors.urgent
               : Theme.colors.foreground
        text: (SystemInfo.onBattery ? "󰁹 " : "󰂄 ") + SystemInfo.batteryPercent + "%"
    }
}
