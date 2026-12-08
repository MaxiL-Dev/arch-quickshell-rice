import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import "../components"

ColumnLayout {
    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰏘"
        title: Core.I18n.tr("Apariencia", "Appearance")
        subtitle: Core.I18n.tr("Personalizá la paleta OLED dinámica, temas activos, radios de bordes y fondos de pantalla.",
                               "Customize the dynamic OLED palette, active themes, corner radii, and wallpapers.")
    }

    SettingsGroup {
        title: Core.I18n.tr("Próximamente", "Coming soon")

        Item {
            Layout.fillWidth: true
            implicitHeight: 56

            Text {
                anchors.centerIn: parent
                text: Core.I18n.tr("Opciones en preparación", "Options coming soon")
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.italic: false
                color: Theme.colors.fgMuted
            }
        }
    }
}
