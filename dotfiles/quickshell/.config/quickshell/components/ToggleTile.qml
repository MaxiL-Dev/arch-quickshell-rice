import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool hasSubmenu: false
    property bool interactive: true

    signal toggled()
    signal submenuClicked()

    implicitWidth: 160
    implicitHeight: 54
    radius: Theme.radiusMd
    color: active ? Theme.accent : (bodyMouse.containsMouse ? Theme.surfaceHover : Theme.surface)
    border.width: 1
    border.color: active ? Theme.accent : Theme.border

    Behavior on color {
        enabled: !Config.reducedMotion
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    Behavior on border.color {
        enabled: !Config.reducedMotion
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: root.hasSubmenu ? 6 : 12
                spacing: 10

                Text {
                    visible: root.icon !== ""
                    text: root.icon
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSizeLg
                    color: root.active ? Theme.accentFg : Theme.accent
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: root.title
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: root.active ? Theme.accentFg : Theme.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.subtitle !== ""
                        text: root.subtitle
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        color: root.active ? Theme.accentFg : Theme.fgMuted
                        opacity: root.active ? 0.85 : 1.0
                    }
                }
            }

            MouseArea {
                id: bodyMouse
                anchors.fill: parent
                enabled: root.interactive
                hoverEnabled: true
                cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.toggled()
            }
        }

        Rectangle {
            visible: root.hasSubmenu
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Layout.topMargin: 10
            Layout.bottomMargin: 10
            color: root.active ? Theme.accentFg : Theme.border
            opacity: root.active ? 0.25 : 0.7
        }

        Item {
            visible: root.hasSubmenu
            Layout.preferredWidth: 34
            Layout.fillHeight: true

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: Theme.radiusSm
                color: subMouse.containsMouse
                    ? (root.active ? Qt.rgba(Theme.accentFg.r, Theme.accentFg.g, Theme.accentFg.b, 0.14) : Theme.surfaceHover)
                    : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "󰅂"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSizeMd
                    color: root.active ? Theme.accentFg : Theme.fgMuted
                }
            }

            MouseArea {
                id: subMouse
                anchors.fill: parent
                enabled: root.interactive
                hoverEnabled: true
                cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.submenuClicked()
            }
        }
    }
}
