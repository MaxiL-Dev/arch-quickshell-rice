import QtQuick
import QtQuick.Layouts
import qs.config
import "../components"

ColumnLayout {
    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰂚"
        title: "Notificaciones"
        subtitle: "Gestioná el modo No molestar, duración de las cápsulas toast e historial de alertas."
    }

    SettingsGroup {
        title: "Próximamente"

        Item {
            Layout.fillWidth: true
            implicitHeight: 56

            Text {
                anchors.centerIn: parent
                text: "Opciones en preparación"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.italic: false
                color: Theme.colors.fgMuted
            }
        }
    }
}
