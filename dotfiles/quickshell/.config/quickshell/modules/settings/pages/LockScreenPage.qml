import QtQuick
import QtQuick.Layouts
import qs.config
import "../components"

ColumnLayout {
    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰌾"
        title: "Pantalla de Bloqueo"
        subtitle: "Configurá el bloqueo nativo con WlSessionLock, PAM y fondo gaussiano pre-renderizado."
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
