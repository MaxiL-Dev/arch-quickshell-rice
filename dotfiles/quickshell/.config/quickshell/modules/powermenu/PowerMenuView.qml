import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

FocusScope {
    id: root

    signal lockRequested()

    property int currentIndex: 0
    property int holdingIndex: -1
    property int activeRingIndex: -1
    property string holdSource: "" // "mouse" | "keyboard" | ""
    property real holdProgress: 0.0
    property bool actionTriggered: false
    property string uptimeText: "Activo …"

    readonly property int holdDuration: Config.motionPowerHoldMs
    readonly property bool isHolding: holdingIndex >= 0
    readonly property int animDuration: Config.animDuration(180)

    readonly property var actions: [
        {
            id: "suspend",
            label: Core.I18n.tr("Suspender", "Suspend"),
            prompt: Core.I18n.tr("Mantené presionado para suspender", "Hold to suspend"),
            icon: "󰤄",
            destructive: false
        },
        {
            id: "logout",
            label: Core.I18n.tr("Cerrar sesión", "Log out"),
            prompt: Core.I18n.tr("Mantené presionado para cerrar sesión", "Hold to log out"),
            icon: "󰍃",
            destructive: true
        },
        {
            id: "lock",
            label: Core.I18n.tr("Bloquear", "Lock"),
            prompt: Core.I18n.tr("Mantené presionado para bloquear", "Hold to lock"),
            icon: "󰌾",
            destructive: false
        },
        {
            id: "reboot",
            label: Core.I18n.tr("Reiniciar", "Reboot"),
            prompt: Core.I18n.tr("Mantené presionado para reiniciar", "Hold to reboot"),
            icon: "󰜉",
            destructive: true
        },
        {
            id: "poweroff",
            label: Core.I18n.tr("Apagar", "Power off"),
            prompt: Core.I18n.tr("Mantené presionado para apagar", "Hold to power off"),
            icon: "󰐥",
            destructive: true
        }
    ]

    readonly property var currentAction: (currentIndex >= 0 && currentIndex < actions.length)
        ? actions[currentIndex]
        : null

    function colorForAction(action) {
        if (!action) return Theme.fgMuted
        return action.destructive ? Theme.urgent : Theme.accent
    }

    readonly property color currentActionColor: colorForAction(currentAction)

    function formatUptimeSeconds(totalSec) {
        const sec = Math.max(0, Math.floor(totalSec))
        const days = Math.floor(sec / 86400)
        const hours = Math.floor((sec % 86400) / 3600)
        const mins = Math.floor((sec % 3600) / 60)
        const prefix = Core.I18n.tr("Activo ", "Up ")
        if (days > 0) {
            return hours > 0 ? `${prefix}${days} d ${hours} h` : `${prefix}${days} d`
        }
        if (hours > 0) {
            return mins > 0 ? `${prefix}${hours} h ${mins} m` : `${prefix}${hours} h`
        }
        if (mins > 0) {
            return `${prefix}${mins} m`
        }
        return `${prefix}< 1 m`
    }

    function refreshUptime() {
        if (!uptimeProc.running) {
            uptimeProc.running = true
        }
    }

    function resetState() {
        holdFillAnim.stop()
        holdResetAnim.stop()
        holdingIndex = -1
        activeRingIndex = -1
        holdSource = ""
        holdProgress = 0.0
        actionTriggered = false
    }

    function cancelHold() {
        if (holdingIndex === -1 && holdProgress <= 0.0) {
            return false
        }
        holdingIndex = -1
        holdSource = ""
        holdFillAnim.stop()
        if (holdProgress > 0.0) {
            holdResetAnim.from = holdProgress
            holdResetAnim.duration = Config.reducedMotion ? 70 : 200
            holdResetAnim.start()
        } else {
            activeRingIndex = -1
        }
        return true
    }

    function cancelPendingConfirm() {
        resetState()
        return true
    }

    function selectIndex(idx) {
        const clamped = ((idx % actions.length) + actions.length) % actions.length
        if (clamped !== currentIndex) {
            if (isHolding) {
                cancelHold()
            }
            currentIndex = clamped
        }
    }

    function startHold(idx, source) {
        if (!root.enabled || actionTriggered || idx < 0 || idx >= actions.length) {
            return
        }
        holdResetAnim.stop()
        holdFillAnim.stop()
        if (activeRingIndex !== idx) {
            holdProgress = 0.0
        }
        currentIndex = idx
        holdingIndex = idx
        activeRingIndex = idx
        holdSource = source
        holdFillAnim.from = holdProgress
        holdFillAnim.duration = Math.max(40, Math.round(holdDuration * (1.0 - holdProgress)))
        holdFillAnim.start()
    }

    function executeAction(actionId) {
        if (actionTriggered) return
        actionTriggered = true
        holdFillAnim.stop()
        holdResetAnim.stop()
        holdingIndex = -1
        activeRingIndex = -1
        holdSource = ""
        holdProgress = 0.0
        Core.ShellState.close()

        switch (actionId) {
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
        case "lock":
            root.lockRequested()
            break
        case "reboot":
            Quickshell.execDetached(["systemctl", "reboot"])
            break
        case "poweroff":
            Quickshell.execDetached(["systemctl", "poweroff"])
            break
        }
    }

    function closeMenu() {
        resetState()
        Core.ShellState.close()
    }

    function focusInput() {
        Qt.callLater(() => {
            if (root.enabled && root.visible) {
                keyCatcher.forceActiveFocus()
            }
        })
    }

    onHoldProgressChanged: {
        if (holdProgress <= 0.001 && holdingIndex === -1) {
            activeRingIndex = -1
        }
    }

    onEnabledChanged: {
        resetState()
        if (enabled) {
            currentIndex = 0
            refreshUptime()
            focusInput()
        }
    }

    onVisibleChanged: {
        if (visible && enabled) {
            focusInput()
        }
    }

    Process {
        id: uptimeProc
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (text || "").trim()
                if (raw !== "") {
                    const sec = parseFloat(raw.split(/\s+/)[0])
                    if (!isNaN(sec)) {
                        root.uptimeText = root.formatUptimeSeconds(sec)
                    }
                }
            }
        }
    }

    NumberAnimation {
        id: holdFillAnim
        target: root
        property: "holdProgress"
        to: 1.0
        duration: root.holdDuration
        easing.type: Easing.Linear
        onFinished: {
            if (root.holdingIndex >= 0 && root.holdProgress >= 0.999 && !root.actionTriggered) {
                const action = root.actions[root.holdingIndex]
                if (action) {
                    root.executeAction(action.id)
                }
            }
        }
    }

    NumberAnimation {
        id: holdResetAnim
        target: root
        property: "holdProgress"
        to: 0.0
        duration: 200
        easing.type: Easing.OutCubic
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: root.enabled

        Keys.onPressed: (event) => {
            if (!root.enabled) return

            if (event.key === Qt.Key_Escape) {
                root.closeMenu()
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
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                event.accepted = true
                if (event.isAutoRepeat) return
                root.startHold(root.currentIndex, "keyboard")
            }
        }

        Keys.onReleased: (event) => {
            if (!root.enabled) return

            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                event.accepted = true
                if (event.isAutoRepeat) return
                if (root.holdSource === "keyboard") {
                    root.cancelHold()
                }
            }
        }
    }

    // Absorb left-clicks on empty background; right-clicks pass to TapHandler
    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
        onClicked: keyCatcher.forceActiveFocus()
    }

    TapHandler {
        enabled: root.enabled
        acceptedButtons: Qt.RightButton
        onTapped: root.closeMenu()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 13

        // Top block: discreet centered system uptime
        Text {
            Layout.fillWidth: true
            Layout.preferredHeight: 18
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.uptimeText
            font.family: Theme.fonts.ui
            font.italic: false
            font.pixelSize: 12
            font.weight: Font.Normal
            color: Theme.fgMuted
        }

        // Center block: 5 circular action buttons with radial hold-to-confirm Canvas ring
        Row {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: 64
            spacing: Math.max(0, Math.min(4, Math.floor((root.width - 32 - 320) / 4)))

            Repeater {
                model: root.actions

                Item {
                    id: cardSlot
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === root.currentIndex
                    readonly property bool isHoldingThis: index === root.holdingIndex
                    readonly property bool isActiveVisual: isSelected || isHoldingThis
                    readonly property real ringProgress: index === root.activeRingIndex ? root.holdProgress : 0.0
                    readonly property color actionColor: root.colorForAction(modelData)

                    width: 64
                    height: 64

                    onRingProgressChanged: {
                        if (ringCanvas.visible) {
                            ringCanvas.requestPaint()
                        }
                    }

                    // Software-safe radial progress arc around the 52x52 circle (3px gap, 3px stroke)
                    Canvas {
                        id: ringCanvas
                        anchors.centerIn: parent
                        width: 64
                        height: 64
                        antialiasing: true
                        visible: cardSlot.ringProgress > 0

                        onVisibleChanged: {
                            if (visible) {
                                requestPaint()
                            }
                        }

                        Connections {
                            target: Theme
                            function onAccentChanged() {
                                if (ringCanvas.visible) ringCanvas.requestPaint()
                            }
                            function onUrgentChanged() {
                                if (ringCanvas.visible) ringCanvas.requestPaint()
                            }
                        }

                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            if (cardSlot.ringProgress <= 0) return

                            const cx = width / 2
                            const cy = height / 2
                            // Circle radius = 26, gap = 3 -> stroke centerline at 30.0 (outer edge 31.5 within 32)
                            const r = 30.0
                            const startAngle = -Math.PI / 2
                            const endAngle = startAngle + Math.PI * 2 * Math.min(1.0, Math.max(0.0, cardSlot.ringProgress))

                            ctx.lineWidth = 3
                            ctx.lineCap = "round"
                            ctx.strokeStyle = cardSlot.actionColor
                            ctx.beginPath()
                            ctx.arc(cx, cy, r, startAngle, endAngle, false)
                            ctx.stroke()
                        }
                    }

                    // 52x52 circular action button
                    Rectangle {
                        anchors.centerIn: parent
                        width: 52
                        height: 52
                        radius: 26
                        color: cardSlot.isActiveVisual
                            ? Qt.rgba(cardSlot.actionColor.r, cardSlot.actionColor.g, cardSlot.actionColor.b, 0.18)
                            : Theme.surface

                        Behavior on color {
                            ColorAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cardSlot.modelData.icon
                            font.family: Theme.fonts.icon
                            font.italic: false
                            font.pixelSize: 21
                            color: cardSlot.isActiveVisual ? cardSlot.actionColor : Theme.fg

                            Behavior on color {
                                ColorAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.PointingHandCursor

                        onEntered: {
                            if (!root.isHolding) {
                                root.selectIndex(cardSlot.index)
                            }
                        }

                        onPressed: root.startHold(cardSlot.index, "mouse")

                        onReleased: {
                            if (root.holdSource === "mouse") {
                                root.cancelHold()
                            }
                        }

                        onCanceled: {
                            if (root.holdSource === "mouse") {
                                root.cancelHold()
                            }
                        }

                        onContainsMouseChanged: {
                            if (!containsMouse && root.holdSource === "mouse" && root.holdingIndex === cardSlot.index) {
                                root.cancelHold()
                            }
                        }
                    }
                }
            }
        }

        // Bottom block: fixed-height dynamic action / hold-confirmation label
        Text {
            Layout.fillWidth: true
            Layout.preferredHeight: 20
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: root.currentAction
                ? (root.isHolding ? root.currentAction.prompt : root.currentAction.label)
                : ""
            font.family: Theme.fonts.ui
            font.italic: false
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: root.currentActionColor

            Behavior on color {
                ColorAnimation { duration: root.animDuration; easing.type: Easing.OutCubic }
            }
        }
    }
}
