import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services
import "../components"

ColumnLayout {
    id: root

    property bool historyClearedFeedback: false
    property bool reloadFeedback: false

    width: parent ? parent.width : 640
    spacing: 14

    Timer {
        id: historyFeedbackTimer
        interval: 2200
        repeat: false
        onTriggered: root.historyClearedFeedback = false
    }

    Timer {
        id: reloadFeedbackTimer
        interval: 2200
        repeat: false
        onTriggered: root.reloadFeedback = false
    }

    SettingsHeroCard {
        icon: ""
        title: "Lanzador"
        subtitle: "Orden de aplicaciones, búsqueda inteligente y dimensiones de la lista."
    }

    SettingsGroup {
        title: "Orden e historial"

        SettingsChoiceRow {
            label: "Orden de aplicaciones"
            description: "Criterio usado al abrir el lanzador y para desempatar resultados."
            options: [
                { id: "frecency", label: "Más usadas" },
                { id: "recent", label: "Recientes" },
                { id: "alpha", label: "Alfabético" }
            ]
            currentValue: Config.launcherSortMode
            onSelected: (optionId) => {
                if (Config.launcherSortMode !== optionId) {
                    Config.launcherSortMode = optionId
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: "Priorizar coincidencias por nombre"
            description: "Coloca coincidencias exactas o de prefijo en el nombre por encima de descripciones."
            checked: Config.launcherPrioritizeNameMatch
            onToggled: (next) => {
                Config.launcherPrioritizeNameMatch = next
                Config.save()
            }
        }

        SettingsActionRow {
            label: "Limpiar historial de uso"
            description: {
                if (root.historyClearedFeedback) return "Historial de uso limpiado."
                const count = Services.LauncherService.usageCount
                if (count === 0) return "No hay aplicaciones registradas en el historial."
                return count === 1
                    ? "1 aplicación registrada en el historial."
                    : count + " aplicaciones registradas en el historial."
            }
            actionLabel: "Limpiar"
            destructive: Services.LauncherService.usageCount > 0
            interactive: Services.LauncherService.usageCount > 0
            onTriggered: {
                Services.LauncherService.clearUsageHistory()
                root.historyClearedFeedback = true
                historyFeedbackTimer.restart()
            }
        }
    }

    SettingsGroup {
        title: "Búsqueda y filtrado"

        SettingsToggleRow {
            label: "Búsqueda difusa (fuzzy)"
            description: "Permite encontrar aplicaciones escribiendo letras en orden sin que sean contiguas."
            checked: Config.launcherFuzzySearch
            onToggled: (next) => {
                Config.launcherFuzzySearch = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Buscar en descripciones y etiquetas"
            description: "Incluye nombre genérico, comentario y keywords del archivo .desktop."
            checked: Config.launcherSearchDescriptions
            onToggled: (next) => {
                Config.launcherSearchDescriptions = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Mostrar apps de terminal"
            description: "Incluye aplicaciones con Terminal=true y las ejecuta en foot -e."
            checked: Config.launcherShowTerminalApps
            onToggled: (next) => {
                Config.launcherShowTerminalApps = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Limpiar búsqueda al cerrar"
            description: "Reinicia el texto de búsqueda cada vez que cerrás el lanzador."
            checked: Config.launcherClearOnClose
            onToggled: (next) => {
                Config.launcherClearOnClose = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Diseño y dimensiones"

        SettingsSliderRow {
            label: "Ancho del lanzador"
            description: "Ancho del panel desplegado al abrir el lanzador."
            value: Config.launcherWidth
            minVal: 380
            maxVal: 580
            stepSize: 10
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.launcherWidth !== next) {
                    Config.launcherWidth = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: "Resultados visibles"
            description: "Cantidad máxima de aplicaciones visibles antes de hacer scroll."
            value: Config.launcherMaxVisible
            minVal: 4
            maxVal: 9
            stepSize: 1
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.launcherMaxVisible !== next) {
                    Config.launcherMaxVisible = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: "Mostrar íconos"
            description: "Muestra el ícono de cada aplicación al comienzo de la fila."
            checked: Config.launcherShowIcons
            onToggled: (next) => {
                Config.launcherShowIcons = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Tamaño de íconos"
            description: Config.launcherShowIcons
                ? "Tamaño de los íconos en la lista de aplicaciones."
                : "Deshabilitado mientras los íconos están ocultos."
            value: Config.launcherIconSize
            minVal: 20
            maxVal: 36
            stepSize: 1
            unit: "px"
            interactive: Config.launcherShowIcons
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.launcherIconSize !== next) {
                    Config.launcherIconSize = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: "Mostrar descripción de cada app"
            description: "Muestra la descripción secundaria debajo del nombre y compacta las filas al ocultarla."
            checked: Config.launcherShowDescriptions
            onToggled: (next) => {
                Config.launcherShowDescriptions = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Índice y mantenimiento"

        SettingsActionRow {
            label: "Recargar aplicaciones instaladas"
            description: root.reloadFeedback
                ? "Índice de aplicaciones actualizado."
                : "Vuelve a explorar y refrescar la lista de entradas .desktop."
            actionLabel: "Recargar"
            onTriggered: {
                Services.LauncherService.reloadApps()
                root.reloadFeedback = true
                reloadFeedbackTimer.restart()
            }
        }

        SettingsActionRow {
            label: "Restablecer valores de Lanzador"
            description: "Devuelve el orden, búsqueda y dimensiones del lanzador a sus valores por defecto sin borrar el historial."
            actionLabel: "Restablecer"
            onTriggered: Config.resetLauncherDefaults()
        }
    }
}
