import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

Item {
    id: root

    property int selectedIndex: 0
    signal lockRequested()

    readonly property var actions: [
        { id: "lock", label: "Lock", icon: "󰌾", danger: false },
        { id: "suspend", label: "Suspend", icon: "󰤄", danger: false },
        { id: "logout", label: "Log Out", icon: "󰍃", danger: false },
        { id: "reboot", label: "Reboot", icon: "󰜉", danger: true },
        { id: "poweroff", label: "Power Off", icon: "󰐥", danger: true }
    ]

    onVisibleChanged: {
        if (visible) {
            selectedIndex = 0
            keyCatcher.forceActiveFocus()
        }
    }

    function executeAction(actionId) {
        Core.ShellState.close()
        switch (actionId) {
        case "lock":
            root.lockRequested()
            break
        case "suspend":
            execProc.command = ["systemctl", "suspend"]
            execProc.running = true
            break
        case "logout":
            execProc.command = ["hyprctl", "dispatch", "hl.dsp.exit()"]
            execProc.running = true
            break
        case "reboot":
            execProc.command = ["systemctl", "reboot"]
            execProc.running = true
            break
        case "poweroff":
            execProc.command = ["systemctl", "poweroff"]
            execProc.running = true
            break
        }
    }

    Process {
        id: execProc
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: root.visible

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                Core.ShellState.close()
                event.accepted = true
            } else if (event.key === Qt.Key_Left) {
                root.selectedIndex = (root.selectedIndex - 1 + root.actions.length) % root.actions.length
                event.accepted = true
            } else if (event.key === Qt.Key_Right) {
                root.selectedIndex = (root.selectedIndex + 1) % root.actions.length
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.executeAction(root.actions[root.selectedIndex].id)
                event.accepted = true
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Config.innerPadding + 4
        spacing: 10

        Repeater {
            model: root.actions

            Rectangle {
                required property var modelData
                required property int index

                readonly property bool isSelected: index === root.selectedIndex || btnMouse.containsMouse

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radiusMd
                color: isSelected
                    ? (modelData.danger ? Theme.urgent : Theme.accent)
                    : Theme.surface
                border.width: 1
                border.color: isSelected
                    ? (modelData.danger ? Theme.urgent : Theme.accent)
                    : Theme.border

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.icon
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 22
                        color: isSelected ? Theme.accentFg : (modelData.danger ? Theme.urgent : Theme.fg)
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.label
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        font.bold: true
                        color: isSelected ? Theme.accentFg : Theme.fg
                    }
                }

                MouseArea {
                    id: btnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = index
                    onClicked: root.executeAction(modelData.id)
                }
            }
        }
    }
}
