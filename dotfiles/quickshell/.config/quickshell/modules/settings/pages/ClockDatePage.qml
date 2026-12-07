import QtQuick
import QtQuick.Layouts
import qs.config
import "../components"

ColumnLayout {
    id: root

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰥔"
        title: "Reloj y Fecha"
        subtitle: "Formato horario, píldora del reloj y diseño del calendario."
    }

    SettingsGroup {
        title: "Formato de hora"

        SettingsToggleRow {
            label: "Formato de 24 horas"
            description: "Muestra la hora en ciclo 00–23 en lugar de 12 horas."
            checked: Config.clockUse24h
            onToggled: (next) => {
                Config.clockUse24h = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Mostrar AM/PM"
            description: Config.clockUse24h
                ? "Deshabilitado mientras el formato de 24 horas está activo."
                : "Agrega el indicador AM o PM junto a la hora."
            checked: Config.clockShowAmPm
            interactive: !Config.clockUse24h
            onToggled: (next) => {
                Config.clockShowAmPm = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Mostrar segundos"
            description: "Actualiza la hora cada segundo (desactivado sincroniza al minuto con 0% CPU)."
            checked: Config.clockShowSeconds
            onToggled: (next) => {
                Config.clockShowSeconds = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Cero inicial en horas"
            description: "Agrega un cero delante de horas de un solo dígito (09:05 en lugar de 9:05)."
            checked: Config.clockLeadingZero
            onToggled: (next) => {
                Config.clockLeadingZero = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Píldora central"

        SettingsChoiceRow {
            label: "Fecha junto a la hora"
            description: "Muestra la fecha compacta al lado del reloj en la píldora central."
            options: [
                { id: "none", label: "Oculta" },
                { id: "short", label: "Corta" },
                { id: "numeric", label: "Numérica" }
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
            label: "Tamaño del reloj"
            description: "Tamaño tipográfico del reloj en la píldora central."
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
            label: "Peso tipográfico"
            description: "Grosor de la fuente del reloj en la píldora central."
            options: [
                { id: "normal", label: "Normal" },
                { id: "medium", label: "Medio" },
                { id: "demibold", label: "Negrita" }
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
            label: "Al hacer clic en el reloj"
            description: "Vista que se abre al hacer clic izquierdo sobre la píldora central."
            options: [
                { id: "week", label: "Vista semanal" },
                { id: "calendar", label: "Calendario mensual" }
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
        title: "Calendario y vista semanal"

        SettingsChoiceRow {
            label: "Primer día de la semana"
            description: "Día inicial de las columnas en la vista semanal y el calendario mensual."
            options: [
                { id: "1", label: "Lunes" },
                { id: "0", label: "Domingo" }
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
            label: "Idioma de fechas"
            description: "Idioma usado para meses, días de la semana y fecha en pantalla de bloqueo."
            options: [
                { id: "es", label: "Español" },
                { id: "en", label: "Inglés" }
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
            label: "Resaltar fines de semana"
            description: "Destaca sábados y domingos en la vista semanal y en el calendario mensual."
            checked: Config.calendarHighlightWeekends
            onToggled: (next) => {
                Config.calendarHighlightWeekends = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Mostrar días de otros meses"
            description: "Muestra los números de días adyacentes fuera del mes actual en la grilla."
            checked: Config.calendarShowAdjacentDays
            onToggled: (next) => {
                Config.calendarShowAdjacentDays = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Reloj grande en vista semanal"
            description: "Muestra la hora ampliada encima de la tira semanal al expandir el reloj."
            checked: Config.clockWeekShowBigClock
            onToggled: (next) => {
                Config.clockWeekShowBigClock = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Restablecer"

        SettingsActionRow {
            label: "Restablecer valores de Reloj y Fecha"
            description: "Devuelve el formato horario, la píldora y el calendario a sus valores por defecto."
            actionLabel: "Restablecer"
            onTriggered: Config.resetClockDateDefaults()
        }
    }
}
