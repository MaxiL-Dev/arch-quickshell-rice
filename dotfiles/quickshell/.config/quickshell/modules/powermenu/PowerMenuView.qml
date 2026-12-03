import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

Item {
    id: root

    signal lockRequested()

    property int currentIndex: 0
    property string pendingConfirmId: ""

    readonly property color accentColor: Theme.colors.accent !== "" ? Theme.colors.accent : Theme.accent
    readonly property color urgentColor: Theme.colors.urgent !== "" ? Theme.colors.urgent : "#D96B6B"
    readonly property int animDuration: Config.reducedMotion ? 80 : 220

    readonly property var actions: [
        { id: "lock", label: "Bloquear", icon: "󰌾", urgentTint: false, needsConfirm: false },
        { id: "suspend", label: "Suspender", icon: "󰤄", urgentTint: false, needsConfirm: false },
        { id: "logout", label: "Cerrar sesión", icon: "󰍃", urgentTint: false, needsConfirm: true },
        { id: "reboot", label: "Reiniciar", icon: "󰜉", urgentTint: true, needsConfirm: true },
        { id: "poweroff", label: "Apagar", icon: "󰐥", urgentTint: true, needsConfirm: true }
    ]

    function cancelPendingConfirm() {
        if (pendingConfirmId !== "") {
            pendingConfirmId = ""
            return true
        }
        return false
    }

    function selectIndex(idx) {
        const clamped = ((idx % actions.length) + actions.length) % actions.length
        if (clamped !== currentIndex) {
            currentIndex = clamped
            pendingConfirmId = ""
        }
    }

    function triggerAction(item) {
        if (!item) return
        if (item.needsConfirm && pendingConfirmId !== item.id) {
            pendingConfirmId = item.id
            return
        }
        executeAction(item.id)
    }

    function executeAction(actionId) {
        pendingConfirmId = ""
        Core.ShellState.close()
        switch (actionId) {
        case "lock":
            root.lockRequested()
            break
        case "suspend":
            Quickshell.execDetached(["systemctl", "suspend"])
            break
        case "logout":
            Quickshell.execDetached([
                "hyprctl",
                "dispatch",
                Hyprland.usingLua ? "hl.dsp.exit()" : "exit"
            ])
            break
        case "reboot":
            Quickshell.execDetached(["systemctl", "reboot"])
            break
        case "poweroff":
            Quickshell.execDetached(["systemctl", "poweroff"])
            break
        }
    }

    onEnabledChanged: {
        if (enabled) {
            currentIndex = 0
            pendingConfirmId = ""
            Qt.callLater(() => {
                if (root.enabled) {
                    keyCatcher.forceActiveFocus()
                }
            })
        } else {
            pendingConfirmId = ""
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: root.enabled

        Keys.onPressed: (event) => {
            if (!root.enabled) return

            if (event.key === Qt.Key_Escape) {
                if (!root.cancelPendingConfirm()) {
                    Core.ShellState.close()
                }
                event.accepted = true
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H || event.key === Qt.Key_Backtab) {
                root.selectIndex(root.currentIndex - 1)
                event.accepted = true
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                root.selectIndex(root.currentIndex + 1)
                event.accepted = true
            } else if (event.key === Qt.Key_Tab) {
                if (event.modifiers & Qt.ShiftModifier) {
                    root.selectIndex(root.currentIndex - 1)
                } else {
                    root.selectIndex(root.currentIndex + 1)
                }
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.triggerAction(root.actions[root.currentIndex])
                event.accepted = true
            }
        }
    }

    TapHandler {
        enabled: root.enabled
        acceptedButtons: Qt.RightButton
        onTapped: {
            if (!root.cancelPendingConfirm()) {
                Core.ShellState.close()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 12

        // Compact header
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: "Energía"
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: "#EAE3D2"
            }

            Item { Layout.fillWidth: true }

            Text {
                Layout.maximumWidth: 340
                elide: Text.ElideLeft
                text: root.pendingConfirmId !== ""
                    ? "Presioná Enter o hacé clic de nuevo para confirmar"
                    : "Enter para ejecutar · Esc"
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: root.pendingConfirmId !== "" ? "#EAE3D2" : "#7A766F"
            }
        }

        // 5-card power actions row
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: root.actions

                Rectangle {
                    id: card
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === root.currentIndex
                    readonly property bool isConfirming: root.pendingConfirmId === modelData.id
                    readonly property color highlightColor: modelData.urgentTint
                        ? root.urgentColor
                        : root.accentColor

                    Layout.fillWidth: true
                    Layout.preferredHeight: 98
                    radius: 18
                    scale: isSelected ? 1.03 : 1.0
                    color: isSelected ? "#21201E" : "#161514"
                    border.width: isSelected ? 1.5 : 0
                    border.color: Qt.rgba(
                        highlightColor.r,
                        highlightColor.g,
                        highlightColor.b,
                        isSelected ? 1.0 : 0.0
                    )

                    Behavior on scale {
                        NumberAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                    }

                    Behavior on color {
                        ColorAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                    }

                    Behavior on border.width {
                        NumberAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                    }

                    Behavior on border.color {
                        ColorAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                    }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 4
                        spacing: 10

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 40
                            height: 40
                            radius: 20
                            color: card.isSelected ? card.highlightColor : "#262523"

                            Behavior on color {
                                ColorAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: card.modelData.icon
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 18
                                color: card.isSelected
                                    ? "#000000"
                                    : (card.modelData.urgentTint ? root.urgentColor : "#EAE3D2")

                                Behavior on color {
                                    ColorAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: card.isConfirming ? "¿Confirmar?" : card.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: card.isSelected ? Font.DemiBold : Font.Medium
                            color: "#EAE3D2"
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectIndex(card.index)
                        onClicked: {
                            root.selectIndex(card.index)
                            root.triggerAction(card.modelData)
                        }
                    }
                }
            }
        }
    }
}
