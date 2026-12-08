import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services
import "../components"

ColumnLayout {
    id: root

    readonly property var unmutedSeenApps: {
        const seen = Services.NotificationService.seenApps || []
        const _muted = Config.notifMutedApps
        const out = []
        for (let i = 0; i < seen.length; i++) {
            const name = String(seen[i] || "").trim()
            if (name !== "" && !Services.NotificationService.isAppMuted(name)) {
                out.push(name)
            }
        }
        return out
    }

    readonly property var mutedAppsList: {
        const list = Config.notifMutedApps || []
        const out = []
        for (let i = 0; i < list.length; i++) {
            const s = String(list[i] || "").trim()
            if (s !== "") out.push(s)
        }
        return out
    }

    function submitMuteApp() {
        const clean = muteInput.text.trim()
        if (clean === "") return
        Services.NotificationService.muteApp(clean)
        muteInput.text = ""
    }

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰂚"
        title: Core.I18n.tr("Notificaciones", "Notifications")
        subtitle: Core.I18n.tr("No molestar, avisos en la isla, privacidad e historial.",
                               "Do Not Disturb, island popups, privacy, and history.")
    }

    SettingsGroup {
        title: Core.I18n.tr("Silencio y comportamiento", "Silence & behavior")

        SettingsToggleRow {
            label: Core.I18n.tr("No molestar", "Do Not Disturb")
            description: Core.I18n.tr("Silencia los avisos emergentes (sincronizado en vivo con el Centro de Control).",
                                      "Mutes popup notifications (synced live with Control Center).")
            checked: Services.NotificationService.dnd
            onToggled: Services.NotificationService.toggleDnd()
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Silenciar en Modo Juego", "Mute in Game Mode")
            description: Core.I18n.tr("Activa el silencio automáticamente mientras el Modo Juego está activo.",
                                      "Automatically enables Do Not Disturb while Game Mode is active.")
            checked: Config.notifAutoDndGameMode
            onToggled: (next) => {
                Config.notifAutoDndGameMode = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Permitir urgentes en silencio", "Allow critical while muted")
            description: Core.I18n.tr("Muestra igualmente las notificaciones críticas aunque No molestar esté activo.",
                                      "Still displays critical notifications while Do Not Disturb is active.")
            checked: Config.notifAllowCriticalInDnd
            onToggled: (next) => {
                Config.notifAllowCriticalInDnd = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Pausar tiempo al pasar el mouse", "Pause timeout on hover")
            description: Core.I18n.tr("Detiene el cierre automático y la barra de tiempo mientras el cursor está sobre el aviso.",
                                      "Pauses auto-dismiss and progress bar while hovering over the toast.")
            checked: Config.notifPauseOnHover
            onToggled: (next) => {
                Config.notifPauseOnHover = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Descartar al hacer clic", "Click to dismiss")
            description: Core.I18n.tr("Cierra el aviso emergente al hacer clic izquierdo sobre él.",
                                      "Closes the popup toast when left-clicking on it.")
            checked: Config.notifClickToDismiss
            onToggled: (next) => {
                Config.notifClickToDismiss = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Avisos en la isla", "Island popups")

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar avisos emergentes", "Show popup toasts")
            description: Core.I18n.tr("Despliega cápsulas de notificación en la isla superior cuando llegan avisos.",
                                      "Displays notification toasts in the top island when alerts arrive.")
            checked: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifShowPopups = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Duración en pantalla", "Display duration")
            description: Config.notifShowPopups
                ? Core.I18n.tr("Tiempo predeterminado antes de ocultar automáticamente cada aviso.", "Default time before automatically hiding each toast.")
                : Core.I18n.tr("Deshabilitado mientras los avisos emergentes están apagados.", "Disabled while popup toasts are off.")
            value: Config.notifTimeoutSec
            minVal: 2
            maxVal: 15
            stepSize: 1
            unit: "s"
            interactive: Config.notifShowPopups
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifTimeoutSec !== next) {
                    Config.notifTimeoutSec = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Forzar duración configurada", "Override app timeout")
            description: Config.notifShowPopups
                ? Core.I18n.tr("Ignora la duración enviada por las aplicaciones y aplica siempre el tiempo configurado.", "Ignores app-requested timeout and always applies the configured duration.")
                : Core.I18n.tr("Deshabilitado mientras los avisos emergentes están apagados.", "Disabled while popup toasts are off.")
            checked: Config.notifOverrideAppTimeout
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifOverrideAppTimeout = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Ancho del aviso", "Toast width")
            description: Core.I18n.tr("Ancho de la cápsula de notificación al aparecer en la isla.", "Width of the notification capsule in the island.")
            value: Config.notifToastWidth
            minVal: 320
            maxVal: 500
            stepSize: 10
            unit: "px"
            interactive: Config.notifShowPopups
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifToastWidth !== next) {
                    Config.notifToastWidth = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Líneas máximas del texto", "Maximum body lines")
            description: Core.I18n.tr("Cantidad máxima de líneas visibles para el cuerpo del mensaje.", "Maximum visible lines for the notification body.")
            value: Config.notifMaxBodyLines
            minVal: 1
            maxVal: 4
            stepSize: 1
            interactive: Config.notifShowPopups
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifMaxBodyLines !== next) {
                    Config.notifMaxBodyLines = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar ícono de la aplicación", "Show app icon")
            description: Core.I18n.tr("Muestra el ícono o imagen de la aplicación en el lado izquierdo del aviso.", "Shows the app icon or image on the left of the toast.")
            checked: Config.notifShowIcons
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifShowIcons = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Ocultar vista previa (Privacidad)", "Hide preview (Privacy)")
            description: Core.I18n.tr("Esconde el contenido del mensaje en el aviso emergente.", "Hides message body content on popup toasts.")
            checked: Config.notifHidePreview
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifHidePreview = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Barra de tiempo restante", "Remaining time bar")
            description: Core.I18n.tr("Muestra una barra fina inferior que indica cuánto tiempo queda antes de ocultarse.", "Shows a thin bottom progress bar before auto-dismiss.")
            checked: Config.notifShowProgressBar
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifShowProgressBar = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Aplicaciones silenciadas", "Muted applications")

        SettingsToggleRow {
            label: Core.I18n.tr("Omitir apps silenciadas del historial", "Skip muted apps from history")
            description: Core.I18n.tr("Evita guardar las notificaciones de aplicaciones silenciadas en el Centro de Control.", "Prevents muted app notifications from being saved in Control Center.")
            checked: Config.notifMutedSkipHistory
            onToggled: (next) => {
                Config.notifMutedSkipHistory = next
                Config.save()
            }
        }

        // Manual mute input bar
        Item {
            Layout.fillWidth: true
            implicitHeight: 54

            Rectangle {
                visible: parent.y > 1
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

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 9
                    color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.05)
                    border.width: 1
                    border.color: muteInput.activeFocus
                        ? Theme.colors.accent
                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                    Behavior on border.color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        visible: muteInput.text.length === 0
                        text: Core.I18n.tr("Nombre de la app (ej. Discord, Spotify)...", "App name (e.g. Discord, Spotify)...")
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }

                    TextInput {
                        id: muteInput
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.italic: false
                        color: Theme.colors.fg
                        selectionColor: Theme.colors.accent
                        selectedTextColor: Theme.colors.accentFg
                        clip: true
                        onAccepted: root.submitMuteApp()
                    }
                }

                Rectangle {
                    readonly property bool canMute: muteInput.text.trim().length > 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: muteBtnTxt.implicitWidth + 24
                    implicitHeight: 34
                    radius: 9
                    opacity: canMute ? 1.0 : 0.5
                    color: canMute
                        ? (muteBtnMouse.containsMouse ? Qt.darker(Theme.colors.accent, 1.08) : Theme.colors.accent)
                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                    Behavior on color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: muteBtnTxt
                        anchors.centerIn: parent
                        text: Core.I18n.tr("Silenciar", "Mute")
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: parent.canMute ? Theme.colors.accentFg : Theme.colors.fgMuted
                    }

                    MouseArea {
                        id: muteBtnMouse
                        anchors.fill: parent
                        enabled: parent.canMute
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.submitMuteApp()
                    }
                }
            }
        }

        // Quick suggestions from seenApps (hidden when empty)
        Item {
            visible: root.unmutedSeenApps.length > 0
            Layout.fillWidth: true
            implicitHeight: suggCol.implicitHeight + 20

            Rectangle {
                visible: parent.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            ColumnLayout {
                id: suggCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: Core.I18n.tr("Sugerencias recientes", "Recent suggestions")
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    font.italic: false
                    color: Theme.colors.fgMuted
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.unmutedSeenApps

                        Rectangle {
                            id: chip
                            required property string modelData
                            implicitWidth: chipTxt.implicitWidth + 18
                            implicitHeight: 26
                            radius: 8
                            color: chipMouse.containsMouse
                                ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.2)
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)
                            border.width: 1
                            border.color: chipMouse.containsMouse
                                ? Theme.colors.accent
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            Text {
                                id: chipTxt
                                anchors.centerIn: parent
                                text: "+ " + chip.modelData
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                font.italic: false
                                color: chipMouse.containsMouse ? Theme.colors.accent : Theme.colors.fg
                            }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.NotificationService.muteApp(chip.modelData)
                            }
                        }
                    }
                }
            }
        }

        // Empty state when no muted apps
        Item {
            visible: root.mutedAppsList.length === 0
            Layout.fillWidth: true
            implicitHeight: 46

            Rectangle {
                visible: parent.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                text: Core.I18n.tr("Ninguna aplicación silenciada", "No muted applications")
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.italic: false
                color: Theme.colors.fgMuted
            }
        }

        // Active muted apps list
        ColumnLayout {
            visible: root.mutedAppsList.length > 0
            Layout.fillWidth: true
            spacing: 0

            Repeater {
                model: root.mutedAppsList

                Item {
                    id: mutedRow
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 44

                    Rectangle {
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
                            text: "󰂛"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 14
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            text: mutedRow.modelData
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        Rectangle {
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            radius: 7
                            color: unmuteMouse.containsMouse
                                ? Qt.rgba(Theme.colors.urgent.r, Theme.colors.urgent.g, Theme.colors.urgent.b, 0.16)
                                : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "×"
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                                font.italic: false
                                color: unmuteMouse.containsMouse ? Theme.colors.urgent : Theme.colors.fgMuted
                            }

                            MouseArea {
                                id: unmuteMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.NotificationService.unmuteApp(mutedRow.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Historial", "History")

        SettingsToggleRow {
            label: Core.I18n.tr("Guardar historial en Centro de Control", "Save history in Control Center")
            description: Core.I18n.tr("Conserva los avisos recibidos para consultarlos luego desde el satélite derecho.", "Keeps received notifications accessible from the right satellite.")
            checked: Config.notifSaveHistory
            onToggled: (next) => {
                Config.notifSaveHistory = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Máximo de notificaciones guardadas", "Maximum saved notifications")
            description: Config.notifSaveHistory
                ? Core.I18n.tr("Cantidad máxima de notificaciones almacenadas en el historial.", "Maximum number of notifications kept in history.")
                : Core.I18n.tr("Deshabilitado mientras el historial está desactivado.", "Disabled while history saving is off.")
            value: Config.notifMaxHistory
            minVal: 5
            maxVal: 50
            stepSize: 1
            interactive: Config.notifSaveHistory
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifMaxHistory !== next) {
                    Config.notifMaxHistory = next
                    Config.save()
                }
            }
        }

        SettingsActionRow {
            label: Core.I18n.tr("Vaciar historial de notificaciones", "Clear notification history")
            description: {
                const count = Services.NotificationService.count
                if (count === 0) return Core.I18n.tr("Historial vacío.", "History is empty.")
                return count === 1 ? Core.I18n.tr("1 guardada.", "1 saved.") : Core.I18n.tr(count + " guardadas.", count + " saved.")
            }
            actionLabel: Core.I18n.tr("Vaciar", "Clear")
            destructive: Services.NotificationService.count > 0
            interactive: Services.NotificationService.count > 0
            onTriggered: Services.NotificationService.clearAll()
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Pruebas y mantenimiento", "Testing & maintenance")

        SettingsActionRow {
            label: Core.I18n.tr("Enviar notificación de prueba", "Send test notification")
            description: Core.I18n.tr("Lanza un aviso de ejemplo para comprobar ancho, duración, privacidad y barra.",
                                      "Sends a sample notification to preview width, duration, privacy, and progress bar.")
            actionLabel: Core.I18n.tr("Probar", "Test")
            onTriggered: Services.NotificationService.sendTestNotification()
        }

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Notificaciones", "Reset Notifications defaults")
            description: Core.I18n.tr("Devuelve el silencio, diseño del aviso e historial a sus valores por defecto.",
                                      "Restores DND, toast layout, and history settings to defaults.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            onTriggered: Config.resetNotificationsDefaults()
        }
    }
}
