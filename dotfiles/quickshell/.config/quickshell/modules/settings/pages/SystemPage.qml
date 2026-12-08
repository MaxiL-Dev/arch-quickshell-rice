import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services
import "../components"

ColumnLayout {
    id: root

    width: parent ? parent.width : 640
    spacing: 14

    property bool copiedFeedback: false
    property string capturingActionId: ""
    property bool confirmResetAll: false

    Component.onCompleted: Services.SystemService.refreshSystemInfo()

    Timer {
        id: copiedTimer
        interval: 1800
        repeat: false
        onTriggered: root.copiedFeedback = false
    }

    Timer {
        id: resetAllCancelTimer
        interval: 4000
        repeat: false
        onTriggered: root.confirmResetAll = false
    }

    function _qtKeyToHyprName(key) {
        if (key >= Qt.Key_A && key <= Qt.Key_Z) {
            return String.fromCharCode(65 + (key - Qt.Key_A))
        }
        if (key >= Qt.Key_0 && key <= Qt.Key_9) {
            return String.fromCharCode(48 + (key - Qt.Key_0))
        }
        if (key >= Qt.Key_F1 && key <= Qt.Key_F12) {
            return "F" + (1 + (key - Qt.Key_F1))
        }
        switch (key) {
        case Qt.Key_Return:
        case Qt.Key_Enter: return "Return"
        case Qt.Key_Space: return "Space"
        case Qt.Key_Print: return "Print"
        case Qt.Key_Tab: return "Tab"
        case Qt.Key_Backspace: return "BackSpace"
        case Qt.Key_Delete: return "Delete"
        case Qt.Key_Home: return "Home"
        case Qt.Key_End: return "End"
        case Qt.Key_PageUp: return "Prior"
        case Qt.Key_PageDown: return "Next"
        case Qt.Key_Left: return "left"
        case Qt.Key_Right: return "right"
        case Qt.Key_Up: return "up"
        case Qt.Key_Down: return "down"
        case Qt.Key_Comma: return "comma"
        case Qt.Key_Period: return "period"
        case Qt.Key_Minus: return "minus"
        case Qt.Key_Plus: return "plus"
        case Qt.Key_Slash: return "slash"
        case Qt.Key_Semicolon: return "semicolon"
        default: return ""
        }
    }

    function _isModifierOnlyKey(key) {
        return key === Qt.Key_Shift || key === Qt.Key_Control || key === Qt.Key_Alt
            || key === Qt.Key_Meta || key === Qt.Key_Super_L || key === Qt.Key_Super_R
            || key === Qt.Key_AltGr || key === Qt.Key_CapsLock
    }

    // Hidden key capture target active only while capturing a shortcut
    Item {
        id: keyCaptureTarget
        width: 0
        height: 0
        focus: root.capturingActionId !== ""

        Keys.onPressed: (event) => {
            if (root.capturingActionId === "") return
            event.accepted = true
            if (event.key === Qt.Key_Escape) {
                root.capturingActionId = ""
                return
            }
            if (root._isModifierOnlyKey(event.key)) return

            const keyName = root._qtKeyToHyprName(event.key)
            if (keyName === "") return

            const mods = []
            if (event.modifiers & Qt.MetaModifier) mods.push("SUPER")
            if (event.modifiers & Qt.ControlModifier) mods.push("CTRL")
            if (event.modifiers & Qt.AltModifier) mods.push("ALT")
            if (event.modifiers & Qt.ShiftModifier) mods.push("SHIFT")

            const combo = mods.join(" ") + "," + keyName
            Services.SystemService.setKeybind(root.capturingActionId, combo)
            root.capturingActionId = ""
        }
    }

    // Reusable read-only info row component
    component InfoRow: Item {
        id: infoItem
        property string label: ""
        property string value: "—"
        property color valueColor: Theme.colors.fg

        Layout.fillWidth: true
        implicitHeight: Math.max(42, infoRowLayout.implicitHeight + 16)

        Rectangle {
            visible: infoItem.y > 1
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            height: 1
            color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
        }

        RowLayout {
            id: infoRowLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12

            Text {
                text: infoItem.label
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
                font.italic: false
                color: Theme.colors.fgMuted
            }

            Item { Layout.fillWidth: true }

            Text {
                Layout.maximumWidth: 380
                text: infoItem.value !== "" ? infoItem.value : "—"
                textFormat: Text.PlainText
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
                font.italic: false
                color: infoItem.valueColor
            }
        }
    }

    SettingsHeroCard {
        icon: "󰒓"
        title: Core.I18n.tr("Sistema", "System")
        subtitle: Core.I18n.tr("Idioma, información del equipo, entrada, atajos de Hyprland, respaldos y mantenimiento.",
                               "Language, system info, input, Hyprland keybinds, backups, and maintenance.")
    }

    // Idioma de la interfaz (global en todo Quickshell)
    SettingsGroup {
        title: Core.I18n.tr("Idioma", "Language")

        SettingsChoiceRow {
            label: Core.I18n.tr("Idioma de la interfaz", "Interface language")
            description: Core.I18n.tr("Cambia el idioma de todos los menús, diálogos y ajustes de Quickshell en tiempo real.",
                                      "Changes the language of all Quickshell menus, dialogs, and settings in real time.")
            options: [
                { id: "es", label: "Español" },
                { id: "en", label: "English" }
            ]
            currentValue: Config.sysUiLanguage
            onSelected: (optionId) => {
                if (Config.sysUiLanguage !== optionId) {
                    Config.sysUiLanguage = optionId
                    Config.calendarLocale = optionId
                    Config.save()
                }
            }
        }
    }

    // Grupo 1 — Información del equipo
    SettingsGroup {
        title: Core.I18n.tr("Información del equipo", "System information")

        InfoRow { label: Core.I18n.tr("Equipo", "Host"); value: Services.SystemService.hostUser }
        InfoRow { label: Core.I18n.tr("Sistema y Kernel", "OS & Kernel"); value: Services.SystemService.osKernel }
        InfoRow { label: "Hyprland"; value: Services.SystemService.hyprVersion }
        InfoRow { label: Core.I18n.tr("Procesador", "Processor"); value: Services.SystemService.cpuModel }
        InfoRow { label: Core.I18n.tr("Memoria RAM", "Memory (RAM)"); value: Services.SystemService.ramTotal }
        InfoRow { label: Core.I18n.tr("Tiempo activo", "Uptime"); value: Services.SystemService.uptimeText }
        InfoRow {
            label: Core.I18n.tr("Estado de Hyprland", "Hyprland status")
            value: Services.SystemService.hyprErrors === "" ? Core.I18n.tr("Sin errores", "No errors") : Services.SystemService.hyprErrors
            valueColor: Services.SystemService.hyprErrors === "" ? Theme.colors.accent : Theme.colors.urgent
        }

        SettingsActionRow {
            label: Core.I18n.tr("Copiar resumen del sistema", "Copy system summary")
            description: Core.I18n.tr("Copia los datos del equipo al portapapeles mediante wl-copy.",
                                      "Copies system details to the clipboard via wl-copy.")
            actionLabel: root.copiedFeedback ? Core.I18n.tr("Copiado", "Copied") : Core.I18n.tr("Copiar", "Copy")
            onTriggered: {
                Services.SystemService.copySystemInfo()
                root.copiedFeedback = true
                copiedTimer.restart()
            }
        }
    }

    // Grupo 2 — Entrada y dispositivos (Hyprland)
    SettingsGroup {
        title: Core.I18n.tr("Entrada y dispositivos (Hyprland)", "Input & devices (Hyprland)")

        SettingsChoiceRow {
            label: Core.I18n.tr("Distribución de teclado", "Keyboard layout")
            description: Core.I18n.tr("Aplica kb_layout en vivo en Hyprland (LatAm + US activa Alt+Shift para alternar).",
                                      "Applies kb_layout live in Hyprland (LatAm + US enables Alt+Shift toggle).")
            options: [
                { id: "latam", label: "LatAm" },
                { id: "es", label: "ES" },
                { id: "us", label: "US" },
                { id: "latam,us", label: "LatAm + US" }
            ]
            currentValue: Config.sysKbLayout
            onSelected: (optionId) => {
                if (Config.sysKbLayout !== optionId) {
                    Config.sysKbLayout = optionId
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Sensibilidad del mouse", "Mouse sensitivity")
            description: Core.I18n.tr("Ajusta input:sensitivity en Hyprland (-0.8 a +1.0).",
                                      "Adjusts input:sensitivity in Hyprland (-0.8 to +1.0).")
            value: Config.sysMouseSensitivity
            minVal: -0.8
            maxVal: 1.0
            stepSize: 0.1
            valueText: (Config.sysMouseSensitivity > 0 ? "+" : "") + Config.sysMouseSensitivity.toFixed(1)
            onMoved: (v) => {
                const next = Math.max(-0.8, Math.min(1.0, Math.round(v * 10) / 10.0))
                if (Math.abs(Config.sysMouseSensitivity - next) > 0.001) {
                    Config.sysMouseSensitivity = next
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Aceleración del puntero", "Pointer acceleration")
            description: Core.I18n.tr("Adaptativa para uso general o plana (1:1) para precisión y juegos.",
                                      "Adaptive for general use or flat (1:1) for precision and gaming.")
            options: [
                { id: "adaptive", label: Core.I18n.tr("Adaptativa", "Adaptive") },
                { id: "flat", label: Core.I18n.tr("Plana", "Flat") }
            ]
            currentValue: Config.sysMouseAccelProfile
            onSelected: (optionId) => {
                if (Config.sysMouseAccelProfile !== optionId) {
                    Config.sysMouseAccelProfile = optionId
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Desplazamiento natural (Touchpad)", "Natural scrolling (Touchpad)")
            description: Core.I18n.tr("Invierte la dirección de desplazamiento con dos dedos en el touchpad.",
                                      "Inverts two-finger scroll direction on the touchpad.")
            checked: Config.sysTouchpadNaturalScroll
            onToggled: (next) => {
                Config.sysTouchpadNaturalScroll = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Tocar para hacer clic (Touchpad)", "Tap to click (Touchpad)")
            description: Core.I18n.tr("Permite hacer clic tocando suavemente la superficie del touchpad.",
                                      "Allows clicking by lightly tapping the touchpad surface.")
            checked: Config.sysTouchpadTapToClick
            onToggled: (next) => {
                Config.sysTouchpadTapToClick = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Enfoque al mover el mouse", "Focus follows mouse")
            description: Core.I18n.tr("Enfoca ventanas automáticamente al pasar el puntero (desactivado requiere clic).",
                                      "Automatically focuses windows on hover (disabled requires click).")
            checked: Config.sysFollowMouse
            onToggled: (next) => {
                Config.sysFollowMouse = next
                Config.save()
            }
        }
    }

    // Grupo 3 — Atajos de teclado
    SettingsGroup {
        title: Core.I18n.tr("Atajos de teclado", "Keyboard shortcuts")

        Repeater {
            model: Services.SystemService.keybindDefs

            Item {
                id: kbRowItem
                required property var modelData
                required property int index

                readonly property bool isCapturing: root.capturingActionId === modelData.id
                readonly property string curBind: {
                    const _dep = Config.sysKeybinds
                    return Services.SystemService.getBind(modelData.id)
                }
                readonly property bool isCustom: curBind !== modelData.defaultBind

                Layout.fillWidth: true
                implicitHeight: 50

                Rectangle {
                    visible: kbRowItem.y > 1
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    height: 1
                    color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
                }

                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: kbRowItem.modelData.label
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.colors.fg
                    }

                    // Individual restore button shown only when modified from default
                    Rectangle {
                        visible: kbRowItem.isCustom && !kbRowItem.isCapturing
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: 14
                        antialiasing: true
                        border.width: 0
                        color: restoreOneMouse.containsMouse ? Theme.colors.surfaceHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰜉"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 13
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        MouseArea {
                            id: restoreOneMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.SystemService.resetSingleKeybind(kbRowItem.modelData.id)
                        }
                    }

                    // Clickable keybind pill (click to enter capture mode; Esc cancels)
                    Rectangle {
                        implicitWidth: Math.max(96, bindLabel.implicitWidth + 22)
                        implicitHeight: 30
                        radius: 10
                        antialiasing: true
                        border.width: 0
                        color: kbRowItem.isCapturing
                            ? Theme.colors.accent
                            : (bindPillMouse.containsMouse ? Theme.colors.surfaceHover : Theme.colors.surfaceAlt)

                        Text {
                            id: bindLabel
                            anchors.centerIn: parent
                            text: kbRowItem.isCapturing
                                ? Core.I18n.tr("Presioná una combinación...", "Press a key combo...")
                                : Services.SystemService.formatDisplayBind(kbRowItem.curBind)
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: kbRowItem.isCapturing ? Theme.colors.accentFg : Theme.colors.fg
                        }

                        MouseArea {
                            id: bindPillMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (kbRowItem.isCapturing) {
                                    root.capturingActionId = ""
                                } else {
                                    root.capturingActionId = kbRowItem.modelData.id
                                    keyCaptureTarget.forceActiveFocus()
                                }
                            }
                        }
                    }
                }
            }
        }

        // Inline conflict warning if user tries to assign an already-used keybind
        Item {
            visible: Services.SystemService.keybindFeedbackText !== ""
            Layout.fillWidth: true
            implicitHeight: visible ? 32 : 0

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                text: Services.SystemService.keybindFeedbackText
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.italic: false
                color: Theme.colors.urgent
            }
        }

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer atajos predeterminados", "Reset default shortcuts")
            description: Core.I18n.tr("Vuelve a los atajos originales definidos en hyprland.lua.",
                                      "Restores the original shortcuts defined in hyprland.lua.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            onTriggered: {
                root.capturingActionId = ""
                Config.resetKeybindDefaults()
            }
        }
    }

    // Grupo 4 — Aplicaciones y capturas
    SettingsGroup {
        title: Core.I18n.tr("Aplicaciones y capturas", "Applications & screenshots")

        SettingsChoiceRow {
            label: Core.I18n.tr("Terminal predeterminada", "Default terminal")
            description: Core.I18n.tr("Usada por el lanzador (apps de terminal) y por el atajo de Terminal (fallback a foot).",
                                      "Used by the launcher (terminal apps) and Terminal shortcut (falls back to foot).")
            options: [
                { id: "foot", label: "foot" },
                { id: "alacritty", label: "Alacritty" },
                { id: "ghostty", label: "Ghostty" },
                { id: "kitty", label: "Kitty" }
            ]
            currentValue: Config.sysTerminalApp
            onSelected: (optionId) => {
                if (Config.sysTerminalApp !== optionId) {
                    Config.sysTerminalApp = optionId
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Modo de captura", "Screenshot mode")
            description: Core.I18n.tr("Destino de las capturas ejecutadas desde el Centro de Control y el atajo.",
                                      "Output destination for screenshots triggered from Control Center and shortcut.")
            options: [
                { id: "both", label: Core.I18n.tr("Guardar y copiar", "Save & copy") },
                { id: "clipboard", label: Core.I18n.tr("Portapapeles", "Clipboard") },
                { id: "save", label: Core.I18n.tr("Solo guardar", "Save only") }
            ]
            currentValue: Config.sysScreenshotMode
            onSelected: (optionId) => {
                if (Config.sysScreenshotMode !== optionId) {
                    Config.sysScreenshotMode = optionId
                    Config.save()
                }
            }
        }

        // Screenshot directory input row
        Item {
            id: shotDirRow
            Layout.fillWidth: true
            implicitHeight: shotDirCol.implicitHeight + 22
            opacity: Config.sysScreenshotMode === "clipboard" ? 0.48 : 1.0

            Timer {
                id: shotDirSaveTimer
                interval: 350
                repeat: false
                onTriggered: {
                    const trimmed = shotDirInput.text.trim()
                    if (trimmed !== "" && Config.sysScreenshotDir !== trimmed) {
                        Config.sysScreenshotDir = trimmed
                        Config.save()
                    }
                }
            }

            Connections {
                target: Config
                function onSysScreenshotDirChanged() {
                    if (!shotDirInput.activeFocus && shotDirInput.text !== Config.sysScreenshotDir) {
                        shotDirInput.text = Config.sysScreenshotDir
                    }
                }
            }

            Rectangle {
                visible: shotDirRow.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            ColumnLayout {
                id: shotDirCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: Core.I18n.tr("Carpeta de capturas", "Screenshots folder")
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    font.italic: false
                    color: Theme.colors.fg
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 10
                    color: Theme.colors.surfaceAlt
                    border.width: 0

                    TextInput {
                        id: shotDirInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        enabled: Config.sysScreenshotMode !== "clipboard"
                        text: Config.sysScreenshotDir
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.italic: false
                        color: Theme.colors.fg
                        selectionColor: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.32)
                        selectedTextColor: Theme.colors.fg
                        clip: true

                        onTextChanged: if (enabled) shotDirSaveTimer.restart()
                        onEditingFinished: {
                            shotDirSaveTimer.stop()
                            const trimmed = text.trim()
                            if (trimmed !== "" && Config.sysScreenshotDir !== trimmed) {
                                Config.sysScreenshotDir = trimmed
                                Config.save()
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: shotDirInput.text.length === 0
                            text: "~/Imágenes/Capturas"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }
                    }
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Retraso antes de capturar", "Screenshot delay")
            description: Core.I18n.tr("Espera en segundos antes de disparar hyprshot.",
                                      "Wait time in seconds before triggering hyprshot.")
            value: Config.sysScreenshotDelaySec
            minVal: 0
            maxVal: 5
            stepSize: 1
            valueText: Config.sysScreenshotDelaySec === 0 ? Core.I18n.tr("Sin retraso", "No delay") : (Config.sysScreenshotDelaySec + " s")
            onMoved: (v) => {
                const next = Math.max(0, Math.min(5, Math.round(v)))
                if (Config.sysScreenshotDelaySec !== next) {
                    Config.sysScreenshotDelaySec = next
                    Config.save()
                }
            }
        }
    }

    // Grupo 5 — Energía (condicional)
    SettingsGroup {
        title: Core.I18n.tr("Energía", "Power")

        SettingsChoiceRow {
            label: Core.I18n.tr("Perfil de energía", "Power profile")
            description: Services.SystemService.powerProfileAvailable
                ? Core.I18n.tr("Controla el perfil activo mediante power-profiles-daemon.",
                               "Controls the active profile via power-profiles-daemon.")
                : Core.I18n.tr("power-profiles-daemon no disponible", "power-profiles-daemon not available")
            options: [
                { id: "power-saver", label: Core.I18n.tr("Ahorro", "Power Saver") },
                { id: "balanced", label: Core.I18n.tr("Equilibrado", "Balanced") },
                { id: "performance", label: Core.I18n.tr("Rendimiento", "Performance") }
            ]
            currentValue: Services.SystemService.powerProfile
            interactive: Services.SystemService.powerProfileAvailable
            onSelected: (optionId) => Services.SystemService.setPowerProfile(optionId)
        }
    }

    // Grupo 6 — Respaldo y mantenimiento
    SettingsGroup {
        title: Core.I18n.tr("Respaldo y mantenimiento", "Backup & maintenance")

        SettingsActionRow {
            label: Core.I18n.tr("Exportar configuración", "Export settings")
            description: Services.SystemService.exportFeedbackText !== ""
                ? Services.SystemService.exportFeedbackText
                : Core.I18n.tr("Guarda una copia de ~/.config/quickshell/settings.json en tu carpeta personal.",
                               "Saves a copy of ~/.config/quickshell/settings.json to your home folder.")
            actionLabel: Core.I18n.tr("Exportar", "Export")
            onTriggered: Services.SystemService.exportSettings()
        }

        // Import settings row + quick backup chips
        Item {
            id: importRow
            Layout.fillWidth: true
            implicitHeight: importCol.implicitHeight + 22

            Rectangle {
                visible: importRow.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            ColumnLayout {
                id: importCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: Core.I18n.tr("Importar configuración (settings.json)", "Import settings (settings.json)")
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    font.italic: false
                    color: Theme.colors.fg
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        height: 36
                        radius: 10
                        color: Theme.colors.surfaceAlt
                        border.width: 0

                        TextInput {
                            id: importPathInput
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.italic: false
                            color: Theme.colors.fg
                            selectionColor: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.32)
                            selectedTextColor: Theme.colors.fg
                            clip: true
                            onAccepted: Services.SystemService.importSettingsFromFile(text)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: importPathInput.text.length === 0
                                text: "~/quickshell-settings-....json"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: importBtnText.implicitWidth + 24
                        implicitHeight: 36
                        radius: 10
                        antialiasing: true
                        border.width: 0
                        color: Theme.colors.accent
                        opacity: importBtnMouse.containsMouse ? 0.88 : 1.0

                        Text {
                            id: importBtnText
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Importar", "Import")
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: Theme.colors.accentFg
                        }

                        MouseArea {
                            id: importBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.SystemService.importSettingsFromFile(importPathInput.text)
                        }
                    }
                }

                // Quick-select chips for detected ~/quickshell-settings-*.json backups
                Flow {
                    Layout.fillWidth: true
                    visible: Services.SystemService.backupFiles.length > 0
                    spacing: 6

                    Repeater {
                        model: Services.SystemService.backupFiles

                        Rectangle {
                            required property string modelData
                            readonly property string shortName: modelData.split("/").pop()
                            readonly property string tildePath: modelData.startsWith(Services.SystemService.homeDir)
                                ? ("~" + modelData.slice(Services.SystemService.homeDir.length))
                                : modelData

                            implicitWidth: chipTxt.implicitWidth + 16
                            implicitHeight: 26
                            radius: 13
                            antialiasing: true
                            border.width: 0
                            color: chipMouse.containsMouse ? Theme.colors.surfaceHover : Theme.colors.surfaceAlt

                            Text {
                                id: chipTxt
                                anchors.centerIn: parent
                                text: shortName
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.italic: false
                                color: Theme.colors.fg
                            }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: importPathInput.text = tildePath
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: Services.SystemService.importFeedbackText !== ""
                    text: Services.SystemService.importFeedbackText
                    wrapMode: Text.WordWrap
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    font.italic: false
                    color: Services.SystemService.importFeedbackError ? Theme.colors.urgent : Theme.colors.accent
                }
            }
        }

        SettingsActionRow {
            label: Core.I18n.tr("Recargar Hyprland", "Reload Hyprland")
            description: Core.I18n.tr("Ejecuta hyprctl reload y reaplica animaciones, entrada y atajos de Quickshell.",
                                      "Runs hyprctl reload and reapplies Quickshell animations, input, and keybinds.")
            actionLabel: Core.I18n.tr("Recargar", "Reload")
            onTriggered: Services.SystemService.reloadHyprland()
        }

        SettingsActionRow {
            label: Core.I18n.tr("Reiniciar Quickshell", "Restart Quickshell")
            description: Core.I18n.tr("Relanza Quickshell limpiamente mediante scripts/start-shell.sh --restart.",
                                      "Cleanly restarts Quickshell via scripts/start-shell.sh --restart.")
            actionLabel: Core.I18n.tr("Reiniciar", "Restart")
            onTriggered: Services.SystemService.restartQuickshell()
        }

        SettingsActionRow {
            label: Core.I18n.tr("Limpiar caché del shell", "Clear shell cache")
            description: Core.I18n.tr("Elimina archivos temporales en ~/.cache/quickshell (tamaño actual: " + Services.SystemService.cacheSize + ").",
                                      "Removes temporary files in ~/.cache/quickshell (current size: " + Services.SystemService.cacheSize + ").")
            actionLabel: Core.I18n.tr("Limpiar", "Clear")
            onTriggered: Services.SystemService.clearCache()
        }

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Sistema", "Reset System defaults")
            description: Core.I18n.tr("Restaura idioma, entrada, atajos, terminal y capturas a sus valores originales.",
                                      "Restores language, input, keybinds, terminal, and screenshot defaults.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            onTriggered: Config.resetSystemDefaults()
        }

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer todos los ajustes", "Reset all settings")
            description: root.confirmResetAll
                ? Core.I18n.tr("Volvé a hacer clic dentro de 4 s para restaurar TODAS las secciones a sus valores de fábrica.",
                               "Click again within 4 s to restore ALL sections to factory defaults.")
                : Core.I18n.tr("Restaura absolutamente todas las categorías de Quickshell a sus valores por defecto.",
                               "Restores every Quickshell settings category to its default values.")
            actionLabel: root.confirmResetAll ? Core.I18n.tr("¿Confirmar?", "Confirm?") : Core.I18n.tr("Restablecer todo", "Reset all")
            destructive: true
            onTriggered: {
                if (!root.confirmResetAll) {
                    root.confirmResetAll = true
                    resetAllCancelTimer.restart()
                } else {
                    resetAllCancelTimer.stop()
                    root.confirmResetAll = false
                    Config.resetAllDefaults()
                }
            }
        }
    }
}
