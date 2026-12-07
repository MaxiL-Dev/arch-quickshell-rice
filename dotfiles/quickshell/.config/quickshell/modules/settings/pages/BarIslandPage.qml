import QtQuick
import QtQuick.Layouts
import qs.config
import "../components"

ColumnLayout {
    id: root

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰕮"
        title: "Barra e Isla"
        subtitle: "Tamaño, separación, satélites laterales y barra de Modo Juego."
    }

    SettingsGroup {
        title: "Geometría y escala"

        SettingsToggleRow {
            label: "Modo Notch"
            description: "Adhiere la isla al borde superior con esquinas superiores rectas."
            checked: Config.notchMode
            onToggled: (next) => {
                Config.notchMode = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Escala general"
            description: "Escala proporcionalmente la isla, tipografía, satélites y paneles expandidos."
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
            label: "Altura de la isla"
            description: "Altura unificada de la píldora central y los satélites en reposo."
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
            label: "Ancho de la píldora"
            description: "Ancho base de la píldora central del reloj en estado idle."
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
            label: "Separación del borde superior"
            description: Config.notchMode
                ? "Deshabilitado mientras el Modo Notch está activo."
                : "Margen superior respecto al borde del monitor."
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
            label: "Separación entre islas"
            description: "Distancia horizontal entre la píldora central y los satélites laterales."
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
            label: "Radio de esquinas (colapsada)"
            description: "Curvatura de la isla y satélites en reposo."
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
            label: "Radio de esquinas (expandida)"
            description: "Curvatura de los paneles y popups al desplegarse."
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
        title: "Islas satélites"

        SettingsToggleRow {
            label: "Satélite izquierdo (Multimedia)"
            description: "Muestra la píldora lateral izquierda para acceder al reproductor multimedia."
            checked: Config.showLeftSatellite
            onToggled: (next) => {
                Config.showLeftSatellite = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Vinilo giratorio al reproducir"
            description: "Muestra la carátula girando en el satélite izquierdo cuando hay portada activa."
            checked: Config.showVinylCover
            interactive: Config.showLeftSatellite
            onToggled: (next) => {
                Config.showVinylCover = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Satélite derecho (Estado y Control)"
            description: "Muestra la píldora lateral derecha con batería, workspaces, Wi-Fi y Centro de Control."
            checked: Config.showRightSatellite
            onToggled: (next) => {
                Config.showRightSatellite = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Modo Juego"

        SettingsSliderRow {
            label: "Altura de la barra superior"
            description: "Altura y zona exclusiva de la barra negra superior en Modo Juego."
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
            label: "Separación entre íconos"
            description: "Espaciado horizontal entre el reloj y los satélites dentro de la barra de Modo Juego."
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
            label: "Escala de los íconos"
            description: "Tamaño relativo de la hora e íconos dentro de la barra de Modo Juego."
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
            label: "Separación del panel desprendido"
            description: "Distancia vertical entre la barra de Modo Juego y cualquier panel abierto."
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
        title: "Restablecer"

        SettingsActionRow {
            label: "Restablecer valores de Barra e Isla"
            description: "Devuelve la geometría, escala, satélites y Modo Juego a sus valores por defecto."
            actionLabel: "Restablecer"
            onTriggered: Config.resetBarIslandDefaults()
        }
    }
}
