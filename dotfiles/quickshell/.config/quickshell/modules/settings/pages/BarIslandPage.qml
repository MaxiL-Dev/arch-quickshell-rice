import QtQuick
import QtQuick.Layouts
import qs.config
import "../components"

ColumnLayout {
    id: root

    // Local preview-only states (do not alter live island geometry in this stage)
    property bool previewNotchMode: false
    property bool previewAlwaysMedia: true
    property real previewCollapsedWidth: 92
    property real previewCollapsedHeight: 34
    property real previewEdgeGap: 8
    property real previewCornerRadius: 17
    property string previewAlignment: "center"

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰍹"
        title: "Barra e Isla"
        subtitle: "Ajustá la geometría, posición superior, satélites y comportamiento de la Dynamic Island."
    }

    SettingsGroup {
        title: "Estructura y posición"

        SettingsToggleRow {
            label: "Modo Notch superior"
            description: "Adhiere la isla al borde superior de la pantalla con esquinas superiores rectas."
            checked: root.previewNotchMode
            onToggled: (next) => root.previewNotchMode = next
        }

        SettingsToggleRow {
            label: "Mostrar satélite multimedia siempre"
            description: "Mantiene visible el satélite izquierdo incluso cuando no hay reproducción activa."
            checked: root.previewAlwaysMedia
            onToggled: (next) => root.previewAlwaysMedia = next
        }

        SettingsChoiceRow {
            label: "Alineación del conjunto"
            description: "Posición base de la píldora central y los satélites en el monitor activo."
            options: [
                { id: "left", label: "Izquierda" },
                { id: "center", label: "Centro" },
                { id: "right", label: "Derecha" }
            ]
            currentValue: root.previewAlignment
            onSelected: (optId) => root.previewAlignment = optId
        }
    }

    SettingsGroup {
        title: "Dimensiones de muestra"

        SettingsSliderRow {
            label: "Ancho de la píldora en reposo"
            description: "Controla el ancho base de la píldora central del reloj en estado idle."
            value: root.previewCollapsedWidth
            minVal: 76
            maxVal: 180
            stepSize: 2
            unit: "px"
            onMoved: (v) => root.previewCollapsedWidth = v
        }

        SettingsSliderRow {
            label: "Altura unificada"
            description: "Altura compartida entre la píldora central y los satélites laterales."
            value: root.previewCollapsedHeight
            minVal: 28
            maxVal: 48
            stepSize: 1
            unit: "px"
            onMoved: (v) => root.previewCollapsedHeight = v
        }

        SettingsSliderRow {
            label: "Separación superior"
            description: "Margen superior respecto al borde del monitor cuando el Modo Notch está apagado."
            value: root.previewEdgeGap
            minVal: 0
            maxVal: 24
            stepSize: 1
            unit: "px"
            onMoved: (v) => root.previewEdgeGap = v
        }

        SettingsSliderRow {
            label: "Radio de esquinas"
            description: "Curvatura en estado colapsado para mantener la estética de cápsula OLED."
            value: root.previewCornerRadius
            minVal: 8
            maxVal: 24
            stepSize: 1
            unit: "px"
            onMoved: (v) => root.previewCornerRadius = v
        }
    }

    SettingsGroup {
        title: "Acciones rápidas"

        SettingsActionRow {
            label: "Restablecer valores de muestra"
            description: "Devuelve los controles de demostración a su estado inicial."
            actionLabel: "Restablecer"
            onTriggered: {
                root.previewNotchMode = false
                root.previewAlwaysMedia = true
                root.previewCollapsedWidth = 92
                root.previewCollapsedHeight = 34
                root.previewEdgeGap = 8
                root.previewCornerRadius = 17
                root.previewAlignment = "center"
            }
        }
    }
}
