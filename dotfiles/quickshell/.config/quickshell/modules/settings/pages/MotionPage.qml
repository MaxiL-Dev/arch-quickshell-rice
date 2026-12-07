import QtQuick
import QtQuick.Layouts
import qs.config
import "../components"

ColumnLayout {
    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰑐"
        title: "Animaciones"
        subtitle: "Controlá las curvas BezierSpline, respuesta de hover y modo de movimiento reducido."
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
