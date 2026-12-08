import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services
import "../components"

ColumnLayout {
    id: root

    signal lockRequested()

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰌾"
        title: Core.I18n.tr("Pantalla de Bloqueo", "Lock Screen")
        subtitle: Core.I18n.tr("Fondo, desenfoque, reloj, campo de contraseña e indicadores.",
                               "Background, blur, clock, password field, and status indicators.")
    }

    SettingsGroup {
        title: Core.I18n.tr("Fondo y desenfoque", "Background & blur")

        SettingsChoiceRow {
            label: Core.I18n.tr("Estilo de fondo", "Background style")
            description: Core.I18n.tr("Elegí entre el wallpaper desenfocado, la imagen original o negro OLED puro.",
                                      "Choose between blurred wallpaper, original image, or pure OLED black.")
            options: [
                { id: "blurred", label: Core.I18n.tr("Desenfocado", "Blurred") },
                { id: "wallpaper", label: Core.I18n.tr("Original", "Original") },
                { id: "oled", label: Core.I18n.tr("Negro OLED", "OLED Black") }
            ]
            currentValue: Config.lockBgMode
            onSelected: (optionId) => {
                if (Config.lockBgMode !== optionId) {
                    Config.lockBgMode = optionId
                    Config.save()
                    if (optionId === "blurred" && !Services.ThemeWallpaperService.lockWallpaperReady
                            && Services.ThemeWallpaperService.currentWallpaper !== "") {
                        Services.ThemeWallpaperService.generateLockWallpaper(
                            Services.ThemeWallpaperService.currentWallpaper,
                            Config.lockBlurRadius
                        )
                    }
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Intensidad de desenfoque", "Blur intensity")
            description: Config.lockBgMode !== "blurred"
                ? Core.I18n.tr("Disponible únicamente cuando el estilo de fondo es Desenfocado.",
                               "Available only when Background style is Blurred.")
                : (Services.ThemeWallpaperService.regeneratingLockBlur
                    ? Core.I18n.tr("Regenerando fondo desenfocado en segundo plano...",
                                   "Regenerating blurred background in the background...")
                    : Core.I18n.tr("Radio de desenfoque aplicado al fondo pre-renderizado (2 – 24).",
                                   "Blur radius applied to the pre-rendered background (2 – 24)."))
            value: Config.lockBlurRadius
            minVal: 2
            maxVal: 24
            stepSize: 1
            valueText: Services.ThemeWallpaperService.regeneratingLockBlur
                ? Core.I18n.tr("Regenerando...", "Regenerating...")
                : String(Config.lockBlurRadius)
            interactive: Config.lockBgMode === "blurred"
            onMoved: (v) => {
                const next = Math.max(2, Math.min(24, Math.round(v)))
                if (Config.lockBlurRadius !== next) {
                    Config.lockBlurRadius = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Oscurecimiento del fondo", "Background dimming")
            description: Config.lockBgMode === "oled"
                ? Core.I18n.tr("Deshabilitado en modo Negro OLED.", "Disabled in OLED Black mode.")
                : Core.I18n.tr("Velo oscuro sobre el fondo para mejorar el contraste del reloj y los controles.",
                               "Dark veil over the background to improve contrast for clock and controls.")
            value: Math.round(Config.lockDimOpacity * 100)
            minVal: 0
            maxVal: 80
            stepSize: 5
            unit: "%"
            interactive: Config.lockBgMode !== "oled"
            onMoved: (v) => {
                const snapped = Math.max(0, Math.min(80, Math.round(v / 5) * 5))
                const next = Math.round(snapped) / 100.0
                if (Math.abs(Config.lockDimOpacity - next) > 0.001) {
                    Config.lockDimOpacity = next
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Reloj y fecha", "Clock & date")

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar reloj", "Show clock")
            description: Core.I18n.tr("Muestra la hora principal en la pantalla de bloqueo.",
                                      "Displays the main clock on the lock screen.")
            checked: Config.lockShowClock
            onToggled: (next) => {
                Config.lockShowClock = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Tamaño del reloj", "Clock size")
            description: Core.I18n.tr("Tamaño tipográfico de la hora principal.", "Font size of the main lock clock.")
            value: Config.lockClockSize
            minVal: 56
            maxVal: 120
            stepSize: 2
            unit: "px"
            interactive: Config.lockShowClock
            onMoved: (v) => {
                const next = Math.max(56, Math.min(120, Math.round(v)))
                if (Config.lockClockSize !== next) {
                    Config.lockClockSize = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar fecha debajo", "Show date below")
            description: Core.I18n.tr("Muestra la fecha completa debajo del reloj usando el idioma configurado.",
                                      "Displays the full date below the clock in the configured language.")
            checked: Config.lockShowDate
            interactive: Config.lockShowClock
            onToggled: (next) => {
                Config.lockShowDate = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar segundos", "Show seconds")
            description: Core.I18n.tr("Actualiza cada segundo únicamente mientras la pantalla está bloqueada.",
                                      "Updates every second only while the screen is locked.")
            checked: Config.lockShowSeconds
            interactive: Config.lockShowClock
            onToggled: (next) => {
                Config.lockShowSeconds = next
                Config.save()
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Posición del reloj", "Clock position")
            description: Core.I18n.tr("Ubicación vertical del bloque de hora y fecha.",
                                      "Vertical placement of the clock and date block.")
            options: [
                { id: "top", label: Core.I18n.tr("Superior", "Top") },
                { id: "center", label: Core.I18n.tr("Centrado", "Centered") }
            ]
            currentValue: Config.lockClockPosition
            interactive: Config.lockShowClock
            onSelected: (optionId) => {
                if (Config.lockClockPosition !== optionId) {
                    Config.lockClockPosition = optionId
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Autenticación y contraseña", "Authentication & password")

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar usuario y saludo", "Show user & greeting")
            description: Core.I18n.tr("Muestra el avatar y el saludo o nombre de usuario sobre la cápsula de contraseña.",
                                      "Shows the avatar and greeting or username above the password capsule.")
            checked: Config.lockShowGreeting
            onToggled: (next) => {
                Config.lockShowGreeting = next
                Config.save()
            }
        }

        // Custom greeting input row integrated seamlessly in SettingsGroup
        Item {
            id: greetingRow
            Layout.fillWidth: true
            implicitHeight: greetingCol.implicitHeight + 22
            opacity: Config.lockShowGreeting ? 1.0 : 0.48

            Timer {
                id: greetingSaveTimer
                interval: 350
                repeat: false
                onTriggered: {
                    const trimmed = greetingInput.text.trim()
                    if (Config.lockCustomGreeting !== trimmed) {
                        Config.lockCustomGreeting = trimmed
                        Config.save()
                    }
                }
            }

            Connections {
                target: Config
                function onLockCustomGreetingChanged() {
                    if (!greetingInput.activeFocus && greetingInput.text !== Config.lockCustomGreeting) {
                        greetingInput.text = Config.lockCustomGreeting
                    }
                }
            }

            Rectangle {
                visible: greetingRow.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            ColumnLayout {
                id: greetingCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: Core.I18n.tr("Saludo personalizado", "Custom greeting")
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
                        id: greetingInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        enabled: Config.lockShowGreeting
                        text: Config.lockCustomGreeting
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.italic: false
                        color: Theme.colors.fg
                        selectionColor: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.32)
                        selectedTextColor: Theme.colors.fg
                        clip: true

                        onTextChanged: {
                            if (enabled) {
                                greetingSaveTimer.restart()
                            }
                        }

                        onEditingFinished: {
                            greetingSaveTimer.stop()
                            const trimmed = text.trim()
                            if (Config.lockCustomGreeting !== trimmed) {
                                Config.lockCustomGreeting = trimmed
                                Config.save()
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            visible: greetingInput.text.length === 0
                            text: Core.I18n.tr("Saludo personalizado (vacío = nombre de usuario)", "Custom greeting (empty = username)")
                            elide: Text.ElideRight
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
            label: Core.I18n.tr("Ancho del campo de contraseña", "Password field width")
            description: Core.I18n.tr("Ancho de la cápsula de entrada de contraseña.", "Width of the password input capsule.")
            value: Config.lockInputWidth
            minVal: 220
            maxVal: 360
            stepSize: 4
            unit: "px"
            onMoved: (v) => {
                const next = Math.max(220, Math.min(360, Math.round(v)))
                if (Config.lockInputWidth !== next) {
                    Config.lockInputWidth = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar botón de envío (>)", "Show submit button (>)")
            description: Core.I18n.tr("Muestra el botón circular de confirmación dentro de la cápsula.",
                                      "Displays the circular submit button inside the capsule.")
            checked: Config.lockShowSubmitButton
            onToggled: (next) => {
                Config.lockShowSubmitButton = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Ocultar campo hasta interactuar", "Hide field until typing")
            description: Core.I18n.tr("Muestra la contraseña solo al escribir o hacer clic.",
                                      "Shows the password field only when typing or clicking.")
            checked: Config.lockHideInputUntilTyping
            onToggled: (next) => {
                Config.lockHideInputUntilTyping = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Aviso de Bloq Mayús", "Caps Lock warning")
            description: Core.I18n.tr("Muestra un aviso discreto cuando Bloq Mayús está activado.",
                                      "Shows a subtle indicator when Caps Lock is active.")
            checked: Config.lockShowCapsLock
            onToggled: (next) => {
                Config.lockShowCapsLock = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Limpiar contraseña al fallar", "Clear password on fail")
            description: Core.I18n.tr("Borra automáticamente el campo tras un intento fallido de autenticación.",
                                      "Automatically clears the field after a failed authentication attempt.")
            checked: Config.lockClearOnFail
            onToggled: (next) => {
                Config.lockClearOnFail = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Período de gracia al bloquear", "Lock grace period")
            description: Core.I18n.tr("Permite desbloquear moviendo el mouse o tocando una tecla durante los primeros segundos.",
                                      "Allows unlocking by moving the mouse or pressing a key within the first seconds.")
            value: Config.lockGraceSeconds
            minVal: 0
            maxVal: 15
            stepSize: 1
            valueText: Config.lockGraceSeconds === 0 ? Core.I18n.tr("Desactivado", "Disabled") : (Config.lockGraceSeconds + " s")
            onMoved: (v) => {
                const next = Math.max(0, Math.min(15, Math.round(v)))
                if (Config.lockGraceSeconds !== next) {
                    Config.lockGraceSeconds = next
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Información y controles", "Information & controls")

        SettingsToggleRow {
            label: Core.I18n.tr("Indicador de red y batería", "Network & battery indicator")
            description: Core.I18n.tr("Muestra una cápsula discreta arriba a la derecha con conexión y batería.",
                                      "Shows a subtle top-right pill with network and battery status.")
            checked: Config.lockShowStatus
            onToggled: (next) => {
                Config.lockShowStatus = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Distribución de teclado", "Keyboard layout")
            description: Core.I18n.tr("Muestra el código de layout activo (ES, US, etc.) en la pantalla de bloqueo.",
                                      "Shows the active layout code (ES, US, etc.) on the lock screen.")
            checked: Config.lockShowKeyboardLayout
            onToggled: (next) => {
                Config.lockShowKeyboardLayout = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mini reproductor multimedia", "Mini media player")
            description: Core.I18n.tr("Muestra controles de reproducción en la parte inferior si hay una pista activa.",
                                      "Shows playback controls at the bottom when a media track is active.")
            checked: Config.lockShowMedia
            onToggled: (next) => {
                Config.lockShowMedia = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Botones rápidos de energía", "Quick power buttons")
            description: Core.I18n.tr("Suspender, reiniciar y apagar con confirmación.",
                                      "Suspend, reboot, and power off with hold confirmation.")
            checked: Config.lockShowPowerButtons
            onToggled: (next) => {
                Config.lockShowPowerButtons = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Pruebas y mantenimiento", "Testing & maintenance")

        SettingsActionRow {
            label: Core.I18n.tr("Probar pantalla de bloqueo", "Test lock screen")
            description: Core.I18n.tr("Cierra Ajustes y activa inmediatamente la pantalla de bloqueo.",
                                      "Closes Settings and immediately activates the lock screen.")
            actionLabel: Core.I18n.tr("Bloquear ahora", "Lock now")
            onTriggered: root.lockRequested()
        }

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Pantalla de Bloqueo", "Reset Lock Screen defaults")
            description: Core.I18n.tr("Restaura fondo, reloj, contraseña e indicadores a sus valores originales.",
                                      "Restores background, clock, password, and indicator defaults.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            destructive: true
            onTriggered: Config.resetLockScreenDefaults()
        }
    }
}
