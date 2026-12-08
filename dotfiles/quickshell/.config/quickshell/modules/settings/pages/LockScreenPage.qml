import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services
import "../components"

ColumnLayout {
    id: root

    signal lockRequested()

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰌾"
        title: "Pantalla de Bloqueo"
        subtitle: "Fondo, desenfoque, reloj, campo de contraseña e indicadores."
    }

    SettingsGroup {
        title: "Fondo y desenfoque"

        SettingsChoiceRow {
            label: "Estilo de fondo"
            description: "Elegí entre el wallpaper desenfocado, la imagen original o negro OLED puro."
            options: [
                { id: "blurred", label: "Desenfocado" },
                { id: "wallpaper", label: "Original" },
                { id: "oled", label: "Negro OLED" }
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
            label: "Intensidad de desenfoque"
            description: Config.lockBgMode !== "blurred"
                ? "Disponible únicamente cuando el estilo de fondo es Desenfocado."
                : (Services.ThemeWallpaperService.regeneratingLockBlur
                    ? "Regenerando fondo desenfocado en segundo plano..."
                    : "Radio de desenfoque aplicado al fondo pre-renderizado (2 – 24).")
            value: Config.lockBlurRadius
            minVal: 2
            maxVal: 24
            stepSize: 1
            valueText: Services.ThemeWallpaperService.regeneratingLockBlur
                ? "Regenerando..."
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
            label: "Oscurecimiento del fondo"
            description: Config.lockBgMode === "oled"
                ? "Deshabilitado en modo Negro OLED."
                : "Velo oscuro sobre el fondo para mejorar el contraste del reloj y los controles."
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
        title: "Reloj y fecha"

        SettingsToggleRow {
            label: "Mostrar reloj"
            description: "Muestra la hora principal en la pantalla de bloqueo."
            checked: Config.lockShowClock
            onToggled: (next) => {
                Config.lockShowClock = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Tamaño del reloj"
            description: "Tamaño tipográfico de la hora principal."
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
            label: "Mostrar fecha debajo"
            description: "Muestra la fecha completa debajo del reloj usando el idioma configurado."
            checked: Config.lockShowDate
            interactive: Config.lockShowClock
            onToggled: (next) => {
                Config.lockShowDate = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Mostrar segundos"
            description: "Actualiza cada segundo únicamente mientras la pantalla está bloqueada."
            checked: Config.lockShowSeconds
            interactive: Config.lockShowClock
            onToggled: (next) => {
                Config.lockShowSeconds = next
                Config.save()
            }
        }

        SettingsChoiceRow {
            label: "Posición del reloj"
            description: "Ubicación vertical del bloque de hora y fecha."
            options: [
                { id: "top", label: "Superior" },
                { id: "center", label: "Centrado" }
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
        title: "Autenticación y contraseña"

        SettingsToggleRow {
            label: "Mostrar usuario y saludo"
            description: "Muestra el avatar y el saludo o nombre de usuario sobre la cápsula de contraseña."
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
                    text: "Saludo personalizado"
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
                            text: "Saludo personalizado (vacío = nombre de usuario)"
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
            label: "Ancho del campo de contraseña"
            description: "Ancho de la cápsula de entrada de contraseña."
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
            label: "Mostrar botón de envío (>)"
            description: "Muestra el botón circular de confirmación dentro de la cápsula."
            checked: Config.lockShowSubmitButton
            onToggled: (next) => {
                Config.lockShowSubmitButton = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Ocultar campo hasta interactuar"
            description: "Muestra la contraseña solo al escribir o hacer clic."
            checked: Config.lockHideInputUntilTyping
            onToggled: (next) => {
                Config.lockHideInputUntilTyping = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Aviso de Bloq Mayús"
            description: "Muestra un aviso discreto cuando Bloq Mayús está activado."
            checked: Config.lockShowCapsLock
            onToggled: (next) => {
                Config.lockShowCapsLock = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Limpiar contraseña al fallar"
            description: "Borra automáticamente el campo tras un intento fallido de autenticación."
            checked: Config.lockClearOnFail
            onToggled: (next) => {
                Config.lockClearOnFail = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Período de gracia al bloquear"
            description: "Permite desbloquear moviendo el mouse o tocando una tecla durante los primeros segundos."
            value: Config.lockGraceSeconds
            minVal: 0
            maxVal: 15
            stepSize: 1
            valueText: Config.lockGraceSeconds === 0 ? "Desactivado" : (Config.lockGraceSeconds + " s")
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
        title: "Información y controles"

        SettingsToggleRow {
            label: "Indicador de red y batería"
            description: "Muestra una cápsula discreta arriba a la derecha con conexión y batería."
            checked: Config.lockShowStatus
            onToggled: (next) => {
                Config.lockShowStatus = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Distribución de teclado"
            description: "Muestra el código de layout activo (ES, US, etc.) en la pantalla de bloqueo."
            checked: Config.lockShowKeyboardLayout
            onToggled: (next) => {
                Config.lockShowKeyboardLayout = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Mini reproductor multimedia"
            description: "Muestra controles de reproducción en la parte inferior si hay una pista activa."
            checked: Config.lockShowMedia
            onToggled: (next) => {
                Config.lockShowMedia = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Botones rápidos de energía"
            description: "Suspender, reiniciar y apagar con confirmación."
            checked: Config.lockShowPowerButtons
            onToggled: (next) => {
                Config.lockShowPowerButtons = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Pruebas y mantenimiento"

        SettingsActionRow {
            label: "Probar pantalla de bloqueo"
            description: "Cierra Ajustes y activa inmediatamente la pantalla de bloqueo."
            actionLabel: "Bloquear ahora"
            onTriggered: root.lockRequested()
        }

        SettingsActionRow {
            label: "Restablecer valores de Pantalla de Bloqueo"
            description: "Restaura fondo, reloj, contraseña e indicadores a sus valores originales."
            actionLabel: "Restablecer"
            destructive: true
            onTriggered: Config.resetLockScreenDefaults()
        }
    }
}
