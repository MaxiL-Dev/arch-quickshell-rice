import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services
import "../components"

ColumnLayout {
    id: root

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰑐"
        title: "Animaciones"
        subtitle: "Velocidad, curvas de transición, hover de islas y animaciones de Hyprland."
    }

    SettingsGroup {
        title: "Global y accesibilidad"

        SettingsToggleRow {
            label: "Reducir animaciones"
            description: "Desactiva las transiciones del shell y el giro del vinilo."
            checked: Config.reducedMotion
            onToggled: (next) => {
                Config.reducedMotion = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Velocidad de animaciones"
            description: Config.reducedMotion
                ? "Deshabilitado mientras Reducir animaciones está activo."
                : "Escala la velocidad global de las transiciones de Quickshell (50% = más lento, 200% = más rápido)."
            value: Math.round(Config.motionSpeed * 100)
            minVal: 50
            maxVal: 200
            stepSize: 10
            unit: "%"
            interactive: !Config.reducedMotion
            onMoved: (v) => {
                const snapped = Math.max(50, Math.min(200, Math.round(v / 10) * 10))
                const next = Math.round(snapped) / 100.0
                if (Math.abs(Config.motionSpeed - next) > 0.001) {
                    Config.motionSpeed = next
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: "Estilo de curva"
            description: "Curva de aceleración aplicada a aperturas, cierres y respuestas del shell."
            options: [
                { id: "smooth", label: "Suave" },
                { id: "snappy", label: "Ágil" },
                { id: "bouncy", label: "Elástico" },
                { id: "linear", label: "Lineal" }
            ]
            currentValue: Config.motionCurve
            interactive: !Config.reducedMotion
            onSelected: (optionId) => {
                if (Config.motionCurve !== optionId) {
                    Config.motionCurve = optionId
                    Config.save()
                }
            }
        }

        // Interactive one-shot motion preview row (0% CPU when idle)
        Item {
            id: previewRow
            Layout.fillWidth: true
            implicitHeight: previewCol.implicitHeight + 22

            property real pillProgress: 0.0

            function runPreview() {
                previewSeq.stop()
                pillProgress = 0.0
                if (Config.effectiveReducedMotion) {
                    pillProgress = 1.0
                    instantResetTimer.restart()
                    return
                }
                const dur = Config.animDuration(320)
                const ease = Config.animEasingType()
                const over = Config.animOvershoot()
                fwdAnim.duration = dur
                fwdAnim.easing.type = ease
                fwdAnim.easing.overshoot = over
                backAnim.duration = dur
                backAnim.easing.type = ease
                backAnim.easing.overshoot = over
                previewSeq.start()
            }

            Timer {
                id: instantResetTimer
                interval: 220
                repeat: false
                onTriggered: previewRow.pillProgress = 0.0
            }

            SequentialAnimation {
                id: previewSeq
                running: false

                NumberAnimation {
                    id: fwdAnim
                    target: previewRow
                    property: "pillProgress"
                    from: 0.0
                    to: 1.0
                    duration: 320
                    easing.type: Easing.OutCubic
                }

                PauseAnimation { duration: 140 }

                NumberAnimation {
                    id: backAnim
                    target: previewRow
                    property: "pillProgress"
                    from: 1.0
                    to: 0.0
                    duration: 320
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                visible: previewRow.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            ColumnLayout {
                id: previewCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: "Vista previa de curva y velocidad"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Config.effectiveReducedMotion
                                ? "Movimiento reducido activo (transición instantánea)."
                                : ("Duración efectiva: " + Config.animDuration(320) + " ms")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }
                    }

                    Rectangle {
                        implicitWidth: testLabel.implicitWidth + 24
                        implicitHeight: 30
                        radius: 10
                        color: testMouse.containsMouse
                            ? Theme.colors.surfaceHover
                            : Theme.colors.surfaceAlt
                        border.width: 0
                        antialiasing: true

                        Text {
                            id: testLabel
                            anchors.centerIn: parent
                            text: "Probar"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: Theme.colors.accent
                        }

                        MouseArea {
                            id: testMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: previewRow.runPreview()
                        }
                    }
                }

                // Track + sliding accent capsule
                Rectangle {
                    id: previewTrack
                    Layout.fillWidth: true
                    height: 28
                    radius: 14
                    color: "#000000"
                    border.width: 0
                    antialiasing: true

                    Rectangle {
                        id: previewPill
                        y: 4
                        width: 56
                        height: 20
                        radius: 10
                        color: Theme.colors.accent
                        border.width: 0
                        antialiasing: true
                        x: 4 + Math.max(0, previewTrack.width - width - 8) * previewRow.pillProgress
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: "Isla, satélites y paneles"

        SettingsToggleRow {
            label: "Efecto hover en las islas"
            description: "Escala suavemente las islas colapsadas al pasar el puntero por encima."
            checked: Config.motionIslandHover
            onToggled: (next) => {
                Config.motionIslandHover = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Intensidad del hover"
            description: "Porcentaje de ampliación aplicado en el hover de las islas (2% – 10%)."
            value: Math.round((Config.motionHoverScale - 1.0) * 100)
            minVal: 2
            maxVal: 10
            stepSize: 1
            unit: "%"
            interactive: Config.motionIslandHover && !Config.reducedMotion
            onMoved: (v) => {
                const pct = Math.max(2, Math.min(10, Math.round(v)))
                const next = Math.round((1.0 + pct / 100.0) * 100) / 100.0
                if (Math.abs(Config.motionHoverScale - next) > 0.0001) {
                    Config.motionHoverScale = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: "Giro del vinilo al reproducir"
            description: "Rota la carátula del satélite izquierdo mientras hay música reproduciéndose."
            checked: Config.motionVinylSpin
            interactive: !Config.reducedMotion
            onToggled: (next) => {
                Config.motionVinylSpin = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Duración por vuelta del vinilo"
            description: "Tiempo que tarda el vinilo en completar una rotación de 360°."
            value: Config.motionVinylDurationSec
            minVal: 6
            maxVal: 24
            stepSize: 1
            unit: "s"
            interactive: Config.motionVinylSpin && !Config.reducedMotion
            onMoved: (v) => {
                const next = Math.max(6, Math.min(24, Math.round(v)))
                if (Config.motionVinylDurationSec !== next) {
                    Config.motionVinylDurationSec = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: "Fundido entre páginas y submenús"
            description: "Anima la aparición de páginas en Ajustes y submenús del Centro de Control."
            checked: Config.motionPageFade
            interactive: !Config.reducedMotion
            onToggled: (next) => {
                Config.motionPageFade = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Mantener presionado en Energía"
            description: "Duración requerida del anillo radial para confirmar acciones de energía."
            value: Config.motionPowerHoldMs
            minVal: 500
            maxVal: 2000
            stepSize: 100
            valueText: (Config.motionPowerHoldMs / 1000.0).toFixed(1) + " s"
            onMoved: (v) => {
                const next = Math.max(500, Math.min(2000, Math.round(v / 100) * 100))
                if (Config.motionPowerHoldMs !== next) {
                    Config.motionPowerHoldMs = next
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: "Compositor (Hyprland)"

        SettingsToggleRow {
            label: "Animaciones de Hyprland"
            description: "Activa o desactiva en tiempo real las animaciones nativas del compositor."
            checked: Config.hyprAnimationsEnabled
            onToggled: (next) => {
                Config.hyprAnimationsEnabled = next
                Config.save()
            }
        }

        SettingsChoiceRow {
            label: "Ritmo de ventanas"
            description: "Velocidad global de apertura, cierre y fundidos de ventanas en Hyprland."
            options: [
                { id: "fast", label: "Rápido" },
                { id: "balanced", label: "Equilibrado" },
                { id: "fluid", label: "Fluido" }
            ]
            currentValue: Config.hyprAnimPreset
            interactive: Config.hyprAnimationsEnabled
            onSelected: (optionId) => {
                if (Config.hyprAnimPreset !== optionId) {
                    Config.hyprAnimPreset = optionId
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: "Estilo de ventanas"
            description: "Animación al abrir y cerrar ventanas."
            options: [
                { id: "popin", label: "Pop-in" },
                { id: "slide", label: "Deslizar" },
                { id: "none", label: "Instantáneo" }
            ]
            currentValue: Config.hyprWindowStyle
            interactive: Config.hyprAnimationsEnabled
            onSelected: (optionId) => {
                if (Config.hyprWindowStyle !== optionId) {
                    Config.hyprWindowStyle = optionId
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: "Cambio de escritorios"
            description: "Estilo de transición al cambiar entre workspaces en Hyprland."
            options: [
                { id: "slide", label: "Deslizar" },
                { id: "fade", label: "Fundido" },
                { id: "none", label: "Instantáneo" }
            ]
            currentValue: Config.hyprWorkspaceStyle
            interactive: Config.hyprAnimationsEnabled
            onSelected: (optionId) => {
                if (Config.hyprWorkspaceStyle !== optionId) {
                    Config.hyprWorkspaceStyle = optionId
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: "Modo Juego"

        SettingsToggleRow {
            label: "Desactivar animaciones de Hyprland en Modo Juego"
            description: "Apaga animations:enabled en Hyprland automáticamente al activar Modo Juego."
            checked: Config.motionDisableHyprInGameMode
            onToggled: (next) => {
                Config.motionDisableHyprInGameMode = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Reducir animaciones del shell en Modo Juego"
            description: "Fuerza transiciones instantáneas en Quickshell mientras Modo Juego está activo."
            checked: Config.motionReduceShellInGameMode
            onToggled: (next) => {
                Config.motionReduceShellInGameMode = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Mantenimiento"

        SettingsActionRow {
            label: "Restablecer valores de Animaciones"
            description: "Restaura velocidad, curvas, hover, vinilo y animaciones de Hyprland a sus valores originales."
            actionLabel: "Restablecer"
            destructive: true
            onTriggered: {
                Config.resetMotionDefaults()
                Services.MotionService.scheduleApply()
            }
        }
    }
}
