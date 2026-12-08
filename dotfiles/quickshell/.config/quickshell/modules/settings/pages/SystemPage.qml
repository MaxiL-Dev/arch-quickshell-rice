import QtQuick
import QtQuick.Layouts
import qs.config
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
        title: "Sistema"
        subtitle: "Información del equipo, entrada, atajos de Hyprland, respaldos y mantenimiento."
    }

    // Grupo 1 — Información del equipo
    SettingsGroup {
        title: "Información del equipo"

        InfoRow { label: "Equipo"; value: Services.SystemService.hostUser }
        InfoRow { label: "Sistema y Kernel"; value: Services.SystemService.osKernel }
        InfoRow { label: "Hyprland"; value: Services.SystemService.hyprVersion }
        InfoRow { label: "Procesador"; value: Services.SystemService.cpuModel }
        InfoRow { label: "Memoria RAM"; value: Services.SystemService.ramTotal }
        InfoRow { label: "Tiempo activo"; value: Services.SystemService.uptimeText }
        InfoRow {
            label: "Estado de Hyprland"
            value: Services.SystemService.hyprErrors === "" ? "Sin errores" : Services.SystemService.hyprErrors
            valueColor: Services.SystemService.hyprErrors === "" ? Theme.colors.accent : Theme.colors.urgent
        }

        SettingsActionRow {
            label: "Copiar resumen del sistema"
            description: "Copia los datos del equipo al portapapeles mediante wl-copy."
            actionLabel: root.copiedFeedback ? "Copiado" : "Copiar"
            onTriggered: {
                Services.SystemService.copySystemInfo()
                root.copiedFeedback = true
                copiedTimer.restart()
            }
        }
    }

    // Grupo 2 — Entrada y dispositivos (Hyprland)
    SettingsGroup {
        title: "Entrada y dispositivos (Hyprland)"

        SettingsChoiceRow {
            label: "Distribución de teclado"
            description: "Aplica kb_layout en vivo en Hyprland (LatAm + US activa Alt+Shift para alternar)."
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
            label: "Sensibilidad del mouse"
            description: "Ajusta input:sensitivity en Hyprland (-0.8 a +1.0)."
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
            label: "Aceleración del puntero"
            description: "Adaptativa para uso general o plana (1:1) para precisión y juegos."
            options: [
                { id: "adaptive", label: "Adaptativa" },
                { id: "flat", label: "Plana" }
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
            label: "Desplazamiento natural (Touchpad)"
            description: "Invierte la dirección de desplazamiento con dos dedos en el touchpad."
            checked: Config.sysTouchpadNaturalScroll
            onToggled: (next) => {
                Config.sysTouchpadNaturalScroll = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Tocar para hacer clic (Touchpad)"
            description: "Permite hacer clic tocando suavemente la superficie del touchpad."
            checked: Config.sysTouchpadTapToClick
            onToggled: (next) => {
                Config.sysTouchpadTapToClick = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Enfoque al mover el mouse"
            description: "Enfoca ventanas automáticamente al pasar el puntero (desactivado requiere clic)."
            checked: Config.sysFollowMouse
            onToggled: (next) => {
                Config.sysFollowMouse = next
                Config.save()
            }
        }
    }

    // Grupo 3 — Atajos de teclado
    SettingsGroup {
        title: "Atajos de teclado"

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
                                ? "Presioná una combinación..."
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
            label: "Restablecer atajos predeterminados"
            description: "Vuelve a los atajos originales definidos en hyprland.lua."
            actionLabel: "Restablecer"
            onTriggered: {
                root.capturingActionId = ""
                Config.resetKeybindDefaults()
            }
        }
    }

    // Grupo 4 — Aplicaciones y capturas
    SettingsGroup {
        title: "Aplicaciones y capturas"

        SettingsChoiceRow {
            label: "Terminal predeterminada"
            description: "Usada por el lanzador (apps de terminal) y por el atajo de Terminal (fallback a foot)."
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
            label: "Modo de captura"
            description: "Destino de las capturas ejecutadas desde el Centro de Control y el atajo."
            options: [
                { id: "both", label: "Guardar y copiar" },
                { id: "clipboard", label: "Portapapeles" },
                { id: "save", label: "Solo guardar" }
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
                    text: "Carpeta de capturas"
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
            label: "Retraso antes de capturar"
            description: "Espera en segundos antes de disparar hyprshot."
            value: Config.sysScreenshotDelaySec
            minVal: 0
            maxVal: 5
            stepSize: 1
            valueText: Config.sysScreenshotDelaySec === 0 ? "Sin retraso" : (Config.sysScreenshotDelaySec + " s")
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
        title: "Energía"

        SettingsChoiceRow {
            label: "Perfil de energía"
            description: Services.SystemService.powerProfileAvailable
                ? "Controla el perfil activo mediante power-profiles-daemon."
                : "power-profiles-daemon no disponible"
            options: [
                { id: "power-saver", label: "Ahorro" },
                { id: "balanced", label: "Equilibrado" },
                { id: "performance", label: "Rendimiento" }
            ]
            currentValue: Services.SystemService.powerProfile
            interactive: Services.SystemService.powerProfileAvailable
            onSelected: (optionId) => Services.SystemService.setPowerProfile(optionId)
        }
    }

    // Grupo 6 — Respaldo y mantenimiento
    SettingsGroup {
        title: "Respaldo y mantenimiento"

        SettingsActionRow {
            label: "Exportar configuración"
            description: Services.SystemService.exportFeedbackText !== ""
                ? Services.SystemService.exportFeedbackText
                : "Guarda una copia de ~/.config/quickshell/settings.json en tu carpeta personal."
            actionLabel: "Exportar"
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
                    text: "Importar configuración (settings.json)"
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
                            text: "Importar"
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
            label: "Recargar Hyprland"
            description: "Ejecuta hyprctl reload y reaplica animaciones, entrada y atajos de Quickshell."
            actionLabel: "Recargar"
            onTriggered: Services.SystemService.reloadHyprland()
        }

        SettingsActionRow {
            label: "Reiniciar Quickshell"
            description: "Relanza Quickshell limpiamente mediante scripts/start-shell.sh --restart."
            actionLabel: "Reiniciar"
            onTriggered: Services.SystemService.restartQuickshell()
        }

        SettingsActionRow {
            label: "Limpiar caché del shell"
            description: "Elimina archivos temporales en ~/.cache/quickshell (tamaño actual: " + Services.SystemService.cacheSize + ")."
            actionLabel: "Limpiar"
            onTriggered: Services.SystemService.clearCache()
        }

        SettingsActionRow {
            label: "Restablecer valores de Sistema"
            description: "Restaura entrada, atajos, terminal y capturas a sus valores originales."
            actionLabel: "Restablecer"
            onTriggered: Config.resetSystemDefaults()
        }

        SettingsActionRow {
            label: "Restablecer todos los ajustes"
            description: root.confirmResetAll
                ? "Volvé a hacer clic dentro de 4 s para restaurar TODAS las secciones a sus valores de fábrica."
                : "Restaura absolutamente todas las categorías de Quickshell a sus valores por defecto."
            actionLabel: root.confirmResetAll ? "¿Confirmar?" : "Restablecer todo"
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
