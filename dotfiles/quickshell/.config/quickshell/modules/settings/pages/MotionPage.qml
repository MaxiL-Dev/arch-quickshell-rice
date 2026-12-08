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

    SettingsHeroCard {
        icon: "󰑐"
        title: Core.I18n.tr("Animaciones", "Motion")
        subtitle: Core.I18n.tr("Velocidad, curvas de transición, hover de islas y animaciones de Hyprland.",
                               "Speed, transition curves, island hover, and Hyprland animations.")
    }

    SettingsGroup {
        title: Core.I18n.tr("Global y accesibilidad", "Global & accessibility")

        SettingsToggleRow {
            label: Core.I18n.tr("Reducir animaciones", "Reduce motion")
            description: Core.I18n.tr("Desactiva las transiciones del shell y el giro del vinilo.",
                                      "Disables shell transitions and vinyl spinning.")
            checked: Config.reducedMotion
            onToggled: (next) => {
                Config.reducedMotion = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Velocidad de animaciones", "Animation speed")
            description: Config.reducedMotion
                ? Core.I18n.tr("Deshabilitado mientras Reducir animaciones está activo.",
                               "Disabled while Reduce motion is active.")
                : Core.I18n.tr("Escala la velocidad global de las transiciones de Quickshell (50% = más lento, 200% = más rápido).",
                               "Scales global Quickshell transition speed (50% = slower, 200% = faster).")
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
            label: Core.I18n.tr("Estilo de curva", "Easing curve")
            description: Core.I18n.tr("Curva de aceleración aplicada a aperturas, cierres y respuestas del shell.",
                                      "Easing curve applied to shell openings, closings, and feedback.")
            options: [
                { id: "smooth", label: Core.I18n.tr("Suave", "Smooth") },
                { id: "snappy", label: Core.I18n.tr("Ágil", "Snappy") },
                { id: "bouncy", label: Core.I18n.tr("Elástico", "Bouncy") },
                { id: "linear", label: Core.I18n.tr("Lineal", "Linear") }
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
                            text: Core.I18n.tr("Vista previa de curva y velocidad", "Curve & speed preview")
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Config.effectiveReducedMotion
                                ? Core.I18n.tr("Movimiento reducido activo (transición instantánea).",
                                               "Reduced motion active (instant transition).")
                                : Core.I18n.tr("Duración efectiva: " + Config.animDuration(320) + " ms",
                                               "Effective duration: " + Config.animDuration(320) + " ms")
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
                            text: Core.I18n.tr("Probar", "Test")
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
        title: Core.I18n.tr("Isla, satélites y paneles", "Island, satellites & panels")

        SettingsToggleRow {
            label: Core.I18n.tr("Efecto hover en las islas", "Island hover effect")
            description: Core.I18n.tr("Escala suavemente las islas colapsadas al pasar el puntero por encima.",
                                      "Smoothly scales collapsed islands when hovering.")
            checked: Config.motionIslandHover
            onToggled: (next) => {
                Config.motionIslandHover = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Intensidad del hover", "Hover intensity")
            description: Core.I18n.tr("Porcentaje de ampliación aplicado en el hover de las islas (2% – 10%).",
                                      "Scale percentage applied when hovering islands (2% – 10%).")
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
            label: Core.I18n.tr("Giro del vinilo al reproducir", "Spin vinyl while playing")
            description: Core.I18n.tr("Rota la carátula del satélite izquierdo mientras hay música reproduciéndose.",
                                      "Rotates the left satellite album cover while music is playing.")
            checked: Config.motionVinylSpin
            interactive: !Config.reducedMotion
            onToggled: (next) => {
                Config.motionVinylSpin = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Duración por vuelta del vinilo", "Vinyl rotation duration")
            description: Core.I18n.tr("Tiempo que tarda el vinilo en completar una rotación de 360°.",
                                      "Time for the vinyl cover to complete a full 360° spin.")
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
            label: Core.I18n.tr("Fundido entre páginas y submenús", "Page & submenu fade")
            description: Core.I18n.tr("Anima la aparición de páginas en Ajustes y submenús del Centro de Control.",
                                      "Animates page transitions in Settings and Control Center submenus.")
            checked: Config.motionPageFade
            interactive: !Config.reducedMotion
            onToggled: (next) => {
                Config.motionPageFade = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Mantener presionado en Energía", "Power hold-to-confirm duration")
            description: Core.I18n.tr("Duración requerida del anillo radial para confirmar acciones de energía.",
                                      "Required radial ring hold time to confirm power actions.")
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
        title: Core.I18n.tr("Compositor (Hyprland)", "Compositor (Hyprland)")

        SettingsToggleRow {
            label: Core.I18n.tr("Animaciones de Hyprland", "Hyprland animations")
            description: Core.I18n.tr("Activa o desactiva en tiempo real las animaciones nativas del compositor.",
                                      "Toggles native compositor animations in real time.")
            checked: Config.hyprAnimationsEnabled
            onToggled: (next) => {
                Config.hyprAnimationsEnabled = next
                Config.save()
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Ritmo de ventanas", "Window pace")
            description: Core.I18n.tr("Velocidad global de apertura, cierre y fundidos de ventanas en Hyprland.",
                                      "Global speed for Hyprland window open, close, and fade animations.")
            options: [
                { id: "fast", label: Core.I18n.tr("Rápido", "Fast") },
                { id: "balanced", label: Core.I18n.tr("Equilibrado", "Balanced") },
                { id: "fluid", label: Core.I18n.tr("Fluido", "Fluid") }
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
            label: Core.I18n.tr("Estilo de ventanas", "Window style")
            description: Core.I18n.tr("Animación al abrir y cerrar ventanas.", "Animation when opening and closing windows.")
            options: [
                { id: "popin", label: "Pop-in" },
                { id: "slide", label: Core.I18n.tr("Deslizar", "Slide") },
                { id: "none", label: Core.I18n.tr("Instantáneo", "Instant") }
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
            label: Core.I18n.tr("Cambio de escritorios", "Workspace transitions")
            description: Core.I18n.tr("Estilo de transición al cambiar entre workspaces en Hyprland.",
                                      "Transition style when switching workspaces in Hyprland.")
            options: [
                { id: "slide", label: Core.I18n.tr("Deslizar", "Slide") },
                { id: "fade", label: Core.I18n.tr("Fundido", "Fade") },
                { id: "none", label: Core.I18n.tr("Instantáneo", "Instant") }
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
        title: Core.I18n.tr("Modo Juego", "Game Mode")

        SettingsToggleRow {
            label: Core.I18n.tr("Desactivar animaciones de Hyprland en Modo Juego", "Disable Hyprland animations in Game Mode")
            description: Core.I18n.tr("Apaga animations:enabled en Hyprland automáticamente al activar Modo Juego.",
                                      "Automatically turns off Hyprland animations:enabled when Game Mode is active.")
            checked: Config.motionDisableHyprInGameMode
            onToggled: (next) => {
                Config.motionDisableHyprInGameMode = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Reducir animaciones del shell en Modo Juego", "Reduce shell animations in Game Mode")
            description: Core.I18n.tr("Fuerza transiciones instantáneas en Quickshell mientras Modo Juego está activo.",
                                      "Forces instant transitions in Quickshell while Game Mode is active.")
            checked: Config.motionReduceShellInGameMode
            onToggled: (next) => {
                Config.motionReduceShellInGameMode = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Mantenimiento", "Maintenance")

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Animaciones", "Reset Motion defaults")
            description: Core.I18n.tr("Restaura velocidad, curvas, hover, vinilo y animaciones de Hyprland a sus valores originales.",
                                      "Restores speed, curves, hover, vinyl, and Hyprland animation defaults.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            destructive: true
            onTriggered: {
                Config.resetMotionDefaults()
                Services.MotionService.scheduleApply()
            }
        }
    }
}
