import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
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
        title: Core.I18n.tr("Lanzador", "Launcher")
        subtitle: Core.I18n.tr("Orden de aplicaciones, búsqueda inteligente y dimensiones de la lista.",
                               "App sorting, smart search, and list dimensions.")
    }

    SettingsGroup {
        title: Core.I18n.tr("Orden e historial", "Sorting & history")

        SettingsChoiceRow {
            label: Core.I18n.tr("Orden de aplicaciones", "Application order")
            description: Core.I18n.tr("Criterio usado al abrir el lanzador y para desempatar resultados.",
                                      "Order used when opening the launcher and breaking ties.")
            options: [
                { id: "frecency", label: Core.I18n.tr("Más usadas", "Most used") },
                { id: "recent", label: Core.I18n.tr("Recientes", "Recent") },
                { id: "alpha", label: Core.I18n.tr("Alfabético", "Alphabetical") }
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
            label: Core.I18n.tr("Priorizar coincidencias por nombre", "Prioritize name matches")
            description: Core.I18n.tr("Coloca coincidencias exactas o de prefijo en el nombre por encima de descripciones.",
                                      "Ranks exact or prefix name matches above description matches.")
            checked: Config.launcherPrioritizeNameMatch
            onToggled: (next) => {
                Config.launcherPrioritizeNameMatch = next
                Config.save()
            }
        }

        SettingsActionRow {
            label: Core.I18n.tr("Limpiar historial de uso", "Clear usage history")
            description: {
                if (root.historyClearedFeedback) return Core.I18n.tr("Historial de uso limpiado.", "Usage history cleared.")
                const count = Services.LauncherService.usageCount
                if (count === 0) return Core.I18n.tr("No hay aplicaciones registradas en el historial.", "No applications recorded in history.")
                return count === 1
                    ? Core.I18n.tr("1 aplicación registrada en el historial.", "1 application recorded in history.")
                    : Core.I18n.tr(count + " aplicaciones registradas en el historial.", count + " applications recorded in history.")
            }
            actionLabel: Core.I18n.tr("Limpiar", "Clear")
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
        title: Core.I18n.tr("Búsqueda y filtrado", "Search & filtering")

        SettingsToggleRow {
            label: Core.I18n.tr("Búsqueda difusa (fuzzy)", "Fuzzy search")
            description: Core.I18n.tr("Permite encontrar aplicaciones escribiendo letras en orden sin que sean contiguas.",
                                      "Finds apps by matching non-contiguous characters in order.")
            checked: Config.launcherFuzzySearch
            onToggled: (next) => {
                Config.launcherFuzzySearch = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Buscar en descripciones y etiquetas", "Search descriptions & keywords")
            description: Core.I18n.tr("Incluye nombre genérico, comentario y keywords del archivo .desktop.",
                                      "Includes generic name, comment, and .desktop keywords.")
            checked: Config.launcherSearchDescriptions
            onToggled: (next) => {
                Config.launcherSearchDescriptions = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar apps de terminal", "Show terminal apps")
            description: Core.I18n.tr("Incluye aplicaciones con Terminal=true y las ejecuta en la terminal predeterminada.",
                                      "Includes Terminal=true apps and runs them in the default terminal.")
            checked: Config.launcherShowTerminalApps
            onToggled: (next) => {
                Config.launcherShowTerminalApps = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Limpiar búsqueda al cerrar", "Clear search on close")
            description: Core.I18n.tr("Reinicia el texto de búsqueda cada vez que cerrás el lanzador.",
                                      "Resets search query whenever the launcher closes.")
            checked: Config.launcherClearOnClose
            onToggled: (next) => {
                Config.launcherClearOnClose = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Diseño y dimensiones", "Layout & dimensions")

        SettingsSliderRow {
            label: Core.I18n.tr("Ancho del lanzador", "Launcher width")
            description: Core.I18n.tr("Ancho del panel desplegado al abrir el lanzador.", "Width of the expanded launcher panel.")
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
            label: Core.I18n.tr("Resultados visibles", "Visible results")
            description: Core.I18n.tr("Cantidad máxima de aplicaciones visibles antes de hacer scroll.",
                                      "Maximum visible applications before scrolling.")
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
            label: Core.I18n.tr("Mostrar íconos", "Show icons")
            description: Core.I18n.tr("Muestra el ícono de cada aplicación al comienzo de la fila.",
                                      "Shows each application's icon at the start of the row.")
            checked: Config.launcherShowIcons
            onToggled: (next) => {
                Config.launcherShowIcons = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Tamaño de íconos", "Icon size")
            description: Config.launcherShowIcons
                ? Core.I18n.tr("Tamaño de los íconos en la lista de aplicaciones.", "Size of icons in the application list.")
                : Core.I18n.tr("Deshabilitado mientras los íconos están ocultos.", "Disabled while icons are hidden.")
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
            label: Core.I18n.tr("Mostrar descripción de cada app", "Show app descriptions")
            description: Core.I18n.tr("Muestra la descripción secundaria debajo del nombre y compacta las filas al ocultarla.",
                                      "Shows the secondary description under the app name and compacts rows when hidden.")
            checked: Config.launcherShowDescriptions
            onToggled: (next) => {
                Config.launcherShowDescriptions = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Índice y mantenimiento", "Index & maintenance")

        SettingsActionRow {
            label: Core.I18n.tr("Recargar aplicaciones instaladas", "Reload installed apps")
            description: root.reloadFeedback
                ? Core.I18n.tr("Índice de aplicaciones actualizado.", "Application index refreshed.")
                : Core.I18n.tr("Vuelve a explorar y refrescar la lista de entradas .desktop.", "Rescans and refreshes .desktop entries.")
            actionLabel: Core.I18n.tr("Recargar", "Reload")
            onTriggered: {
                Services.LauncherService.reloadApps()
                root.reloadFeedback = true
                reloadFeedbackTimer.restart()
            }
        }

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Lanzador", "Reset Launcher defaults")
            description: Core.I18n.tr("Devuelve el orden, búsqueda y dimensiones del lanzador a sus valores por defecto sin borrar el historial.",
                                      "Restores launcher sorting, search, and dimensions without clearing usage history.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            onTriggered: Config.resetLauncherDefaults()
        }
    }
}
