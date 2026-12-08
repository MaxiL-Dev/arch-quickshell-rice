import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import "../components"

ColumnLayout {
    id: root

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰕮"
        title: Core.I18n.tr("Barra e Isla", "Bar & Island")
        subtitle: Core.I18n.tr("Tamaño, separación, satélites laterales y barra de Modo Juego.",
                               "Size, spacing, side satellites, and Game Mode bar.")
    }

    SettingsGroup {
        title: Core.I18n.tr("Geometría y escala", "Geometry & scale")

        SettingsToggleRow {
            label: Core.I18n.tr("Modo Notch", "Notch Mode")
            description: Core.I18n.tr("Adhiere la isla al borde superior con esquinas superiores rectas.",
                                      "Attaches the island to the top edge with flat top corners.")
            checked: Config.notchMode
            onToggled: (next) => {
                Config.notchMode = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Escala general", "Overall scale")
            description: Core.I18n.tr("Escala proporcionalmente la isla, tipografía, satélites y paneles expandidos.",
                                      "Proportionally scales the island, typography, satellites, and expanded panels.")
            value: Config.islandScale
            minVal: 0.85
            maxVal: 1.20
            stepSize: 0.05
            valueText: Math.round(Config.islandScale * 100) + "%"
            onMoved: (v) => {
                const next = Math.round(v * 100) / 100
                if (Math.abs(Config.islandScale - next) > 0.001) {
                    Config.islandScale = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Altura de la isla", "Island height")
            description: Core.I18n.tr("Altura unificada de la píldora central y los satélites en reposo.",
                                      "Unified height of the center pill and satellites when idle.")
            value: Config.islandHeight
            minVal: 28
            maxVal: 44
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.islandHeight !== next) {
                    Config.islandHeight = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Ancho de la píldora", "Pill width")
            description: Core.I18n.tr("Ancho base de la píldora central del reloj en estado idle.",
                                      "Base width of the center clock pill when idle.")
            value: Config.islandCollapsedWidth
            minVal: 76
            maxVal: 140
            stepSize: 2
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.islandCollapsedWidth !== next) {
                    Config.islandCollapsedWidth = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Separación del borde superior", "Top edge gap")
            description: Config.notchMode
                ? Core.I18n.tr("Deshabilitado mientras el Modo Notch está activo.", "Disabled while Notch Mode is active.")
                : Core.I18n.tr("Margen superior respecto al borde del monitor.", "Top margin from the monitor edge.")
            value: Config.islandTopGap
            minVal: 0
            maxVal: 24
            stepSize: 1
            unit: "px"
            interactive: !Config.notchMode
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.islandTopGap !== next) {
                    Config.islandTopGap = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Separación entre islas", "Island spacing")
            description: Core.I18n.tr("Distancia horizontal entre la píldora central y los satélites laterales.",
                                      "Horizontal gap between the center pill and side satellites.")
            value: Config.islandSatelliteGap
            minVal: 2
            maxVal: 24
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.islandSatelliteGap !== next) {
                    Config.islandSatelliteGap = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Radio de esquinas (colapsada)", "Corner radius (collapsed)")
            description: Core.I18n.tr("Curvatura de la isla y satélites en reposo.", "Corner curvature of the idle island and satellites.")
            value: Config.islandCollapsedRadius
            minVal: 6
            maxVal: 22
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.islandCollapsedRadius !== next) {
                    Config.islandCollapsedRadius = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Radio de esquinas (expandida)", "Corner radius (expanded)")
            description: Core.I18n.tr("Curvatura de los paneles y popups al desplegarse.", "Corner curvature of expanded panels and popups.")
            value: Config.islandExpandedRadius
            minVal: 14
            maxVal: 34
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.islandExpandedRadius !== next) {
                    Config.islandExpandedRadius = next
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Islas satélites", "Side satellites")

        SettingsToggleRow {
            label: Core.I18n.tr("Satélite izquierdo (Multimedia)", "Left satellite (Media)")
            description: Core.I18n.tr("Muestra la píldora lateral izquierda para acceder al reproductor multimedia.",
                                      "Shows the left satellite pill to access the media player.")
            checked: Config.showLeftSatellite
            onToggled: (next) => {
                Config.showLeftSatellite = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Carátula de vinilo", "Vinyl album cover")
            description: Core.I18n.tr("Muestra la portada del álbum en el satélite izquierdo en lugar del ícono musical.",
                                      "Shows the album cover in the left satellite instead of the music icon.")
            checked: Config.showVinylCover
            interactive: Config.showLeftSatellite
            onToggled: (next) => {
                Config.showVinylCover = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Satélite derecho (Estado y Control)", "Right satellite (Status & Control)")
            description: Core.I18n.tr("Muestra la píldora lateral derecha con batería, workspaces, Wi-Fi y Centro de Control.",
                                      "Shows the right satellite pill with battery, workspaces, Wi-Fi, and Control Center.")
            checked: Config.showRightSatellite
            onToggled: (next) => {
                Config.showRightSatellite = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Modo Juego", "Game Mode")

        SettingsSliderRow {
            label: Core.I18n.tr("Altura de la barra superior", "Top bar height")
            description: Core.I18n.tr("Altura y zona exclusiva de la barra negra superior en Modo Juego.",
                                      "Height and exclusive zone of the top black bar in Game Mode.")
            value: Config.gameModeBarHeight
            minVal: 22
            maxVal: 36
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.gameModeBarHeight !== next) {
                    Config.gameModeBarHeight = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Separación entre íconos", "Icon spacing")
            description: Core.I18n.tr("Espaciado horizontal entre el reloj y los satélites dentro de la barra de Modo Juego.",
                                      "Horizontal gap between clock and satellites inside the Game Mode bar.")
            value: Config.gameModeClusterGap
            minVal: 2
            maxVal: 20
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.gameModeClusterGap !== next) {
                    Config.gameModeClusterGap = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Escala de los íconos", "Icon scale")
            description: Core.I18n.tr("Tamaño relativo de la hora e íconos dentro de la barra de Modo Juego.",
                                      "Relative size of the clock and icons inside the Game Mode bar.")
            value: Config.gameModeIconScale
            minVal: 0.60
            maxVal: 0.95
            stepSize: 0.02
            valueText: Math.round(Config.gameModeIconScale * 100) + "%"
            onMoved: (v) => {
                const next = Math.round(v * 100) / 100
                if (Math.abs(Config.gameModeIconScale - next) > 0.001) {
                    Config.gameModeIconScale = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Separación del panel desprendido", "Detached panel gap")
            description: Core.I18n.tr("Distancia vertical entre la barra de Modo Juego y cualquier panel abierto.",
                                      "Vertical gap between the Game Mode bar and any open panel.")
            value: Config.gameModePopupGap
            minVal: 4
            maxVal: 20
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.gameModePopupGap !== next) {
                    Config.gameModePopupGap = next
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Restablecer", "Reset")

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Barra e Isla", "Reset Bar & Island defaults")
            description: Core.I18n.tr("Devuelve la geometría, escala, satélites y Modo Juego a sus valores por defecto.",
                                      "Restores geometry, scale, satellites, and Game Mode to defaults.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            onTriggered: Config.resetBarIslandDefaults()
        }
    }
}
