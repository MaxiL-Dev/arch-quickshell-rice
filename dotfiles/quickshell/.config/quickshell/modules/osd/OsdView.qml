import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

Item {
    id: root

    property string label: Core.I18n.tr("Volumen", "Volume")
    property string glyph: "󰕾"
    property int percent: 0
    property bool muted: false

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Config.innerPadding + 4
        anchors.rightMargin: Config.innerPadding + 4
        spacing: 10

        Text {
            text: root.glyph
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.fontSizeLg
            color: root.muted ? Theme.urgent : Theme.accent
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: root.label
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.fg
                }

                Text {
                    text: root.muted ? "Mute" : (root.percent + "%")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: root.muted ? Theme.urgent : Theme.fgMuted
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3
                color: Theme.surface

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * (root.percent / 100.0)
                    radius: 3
                    color: root.muted ? Theme.urgent : Theme.accent

                    Behavior on width {
                        enabled: !Config.reducedMotion
                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }
}
