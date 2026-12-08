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
        icon: "󰥔"
        title: Core.I18n.tr("Reloj y Fecha", "Clock & Date")
        subtitle: Core.I18n.tr("Formato horario, píldora del reloj y diseño del calendario.",
                               "Time format, clock pill, and calendar layout.")
    }

    SettingsGroup {
        title: Core.I18n.tr("Formato de hora", "Time format")

        SettingsToggleRow {
            label: Core.I18n.tr("Formato de 24 horas", "24-hour format")
            description: Core.I18n.tr("Muestra la hora en ciclo 00–23 en lugar de 12 horas.",
                                      "Displays time in 00–23 format instead of 12-hour format.")
            checked: Config.clockUse24h
            onToggled: (next) => {
                Config.clockUse24h = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar AM/PM", "Show AM/PM")
            description: Config.clockUse24h
                ? Core.I18n.tr("Deshabilitado mientras el formato de 24 horas está activo.", "Disabled while 24-hour format is active.")
                : Core.I18n.tr("Agrega el indicador AM o PM junto a la hora.", "Appends AM or PM next to the time.")
            checked: Config.clockShowAmPm
            interactive: !Config.clockUse24h
            onToggled: (next) => {
                Config.clockShowAmPm = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar segundos", "Show seconds")
            description: Core.I18n.tr("Actualiza la hora cada segundo (desactivado sincroniza al minuto con 0% CPU).",
                                      "Updates every second (disabled syncs on the minute with 0% CPU).")
            checked: Config.clockShowSeconds
            onToggled: (next) => {
                Config.clockShowSeconds = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Cero inicial en horas", "Leading zero on hours")
            description: Core.I18n.tr("Agrega un cero delante de horas de un solo dígito (09:05 en lugar de 9:05).",
                                      "Adds a leading zero to single-digit hours (09:05 instead of 9:05).")
            checked: Config.clockLeadingZero
            onToggled: (next) => {
                Config.clockLeadingZero = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Píldora central", "Center pill")

        SettingsChoiceRow {
            label: Core.I18n.tr("Fecha junto a la hora", "Date next to clock")
            description: Core.I18n.tr("Muestra la fecha compacta al lado del reloj en la píldora central.",
                                      "Displays compact date beside the clock in the center pill.")
            options: [
                { id: "none", label: Core.I18n.tr("Oculta", "Hidden") },
                { id: "short", label: Core.I18n.tr("Corta", "Short") },
                { id: "numeric", label: Core.I18n.tr("Numérica", "Numeric") }
            ]
            currentValue: Config.clockPillDateMode
            onSelected: (optionId) => {
                if (Config.clockPillDateMode !== optionId) {
                    Config.clockPillDateMode = optionId
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Tamaño del reloj", "Clock size")
            description: Core.I18n.tr("Tamaño tipográfico del reloj en la píldora central.", "Font size of the center pill clock.")
            value: Config.clockFontSize
            minVal: 11
            maxVal: 16
            stepSize: 1
            unit: "px"
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.clockFontSize !== next) {
                    Config.clockFontSize = next
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Peso tipográfico", "Font weight")
            description: Core.I18n.tr("Grosor de la fuente del reloj en la píldora central.", "Font weight of the center pill clock.")
            options: [
                { id: "normal", label: Core.I18n.tr("Normal", "Normal") },
                { id: "medium", label: Core.I18n.tr("Medio", "Medium") },
                { id: "demibold", label: Core.I18n.tr("Negrita", "Semibold") }
            ]
            currentValue: Config.clockFontWeight
            onSelected: (optionId) => {
                if (Config.clockFontWeight !== optionId) {
                    Config.clockFontWeight = optionId
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Al hacer clic en el reloj", "On clock click")
            description: Core.I18n.tr("Vista que se abre al hacer clic izquierdo sobre la píldora central.",
                                      "View opened when left-clicking the center pill.")
            options: [
                { id: "week", label: Core.I18n.tr("Vista semanal", "Week view") },
                { id: "calendar", label: Core.I18n.tr("Calendario mensual", "Monthly calendar") }
            ]
            currentValue: Config.clockClickAction
            onSelected: (optionId) => {
                if (Config.clockClickAction !== optionId) {
                    Config.clockClickAction = optionId
                    Config.save()
                }
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Calendario y vista semanal", "Calendar & week view")

        SettingsChoiceRow {
            label: Core.I18n.tr("Primer día de la semana", "First day of week")
            description: Core.I18n.tr("Día inicial de las columnas en la vista semanal y el calendario mensual.",
                                      "Starting column day in week view and monthly calendar.")
            options: [
                { id: "1", label: Core.I18n.tr("Lunes", "Monday") },
                { id: "0", label: Core.I18n.tr("Domingo", "Sunday") }
            ]
            currentValue: String(Config.calendarFirstDay)
            onSelected: (optionId) => {
                const next = Number(optionId) === 0 ? 0 : 1
                if (Config.calendarFirstDay !== next) {
                    Config.calendarFirstDay = next
                    Config.save()
                }
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Idioma de fechas", "Date language")
            description: Core.I18n.tr("Idioma usado para meses, días de la semana y fecha en pantalla de bloqueo.",
                                      "Language used for months, weekdays, and lock screen date.")
            options: [
                { id: "es", label: "Español" },
                { id: "en", label: "English" }
            ]
            currentValue: Config.calendarLocale
            onSelected: (optionId) => {
                if (Config.calendarLocale !== optionId) {
                    Config.calendarLocale = optionId
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Resaltar fines de semana", "Highlight weekends")
            description: Core.I18n.tr("Destaca sábados y domingos en la vista semanal y en el calendario mensual.",
                                      "Highlights Saturdays and Sundays in week view and monthly calendar.")
            checked: Config.calendarHighlightWeekends
            onToggled: (next) => {
                Config.calendarHighlightWeekends = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Mostrar días de otros meses", "Show adjacent month days")
            description: Core.I18n.tr("Muestra los números de días adyacentes fuera del mes actual en la grilla.",
                                      "Shows adjacent day numbers outside the current month in the grid.")
            checked: Config.calendarShowAdjacentDays
            onToggled: (next) => {
                Config.calendarShowAdjacentDays = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Reloj grande en vista semanal", "Large clock in week view")
            description: Core.I18n.tr("Muestra la hora ampliada encima de la tira semanal al expandir el reloj.",
                                      "Shows the large clock above the week strip when expanding the clock.")
            checked: Config.clockWeekShowBigClock
            onToggled: (next) => {
                Config.clockWeekShowBigClock = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: Core.I18n.tr("Restablecer", "Reset")

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Reloj y Fecha", "Reset Clock & Date defaults")
            description: Core.I18n.tr("Devuelve el formato horario, la píldora y el calendario a sus valores por defecto.",
                                      "Restores time format, pill, and calendar settings to defaults.")
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            onTriggered: Config.resetClockDateDefaults()
        }
    }
}
