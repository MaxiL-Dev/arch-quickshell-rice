import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root

    property string label: ""
    property string description: ""
    property bool checked: false
    property bool interactive: true

    signal toggled(bool nextValue)

    Layout.fillWidth: true
    implicitHeight: Math.max(50, rowLayout.implicitHeight + 22)
    opacity: interactive ? 1.0 : 0.48

    // Hover tint
    Rectangle {
        anchors.fill: parent
        color: rowMouse.containsMouse && root.interactive
            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.04)
            : "transparent"

        Behavior on color {
            enabled: !Config.reducedMotion
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    // Automatic 1px hairline divider for rows after the first visible row in SettingsGroup
    Rectangle {
        visible: root.y > 1
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        height: 1
        color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.toggled(!root.checked)
    }

    RowLayout {
        id: rowLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 14

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: root.label
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
                font.italic: false
                color: Theme.colors.fg
            }

            Text {
                Layout.fillWidth: true
                visible: root.description !== ""
                text: root.description
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.italic: false
                color: Theme.colors.fgMuted
            }
        }

        // Pill switch 40x22
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 40
            implicitHeight: 22
            radius: 11
            color: root.checked
                ? Theme.colors.accent
                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.16)

            Behavior on color {
                enabled: !Config.reducedMotion
                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            Rectangle {
                width: 16
                height: 16
                radius: 8
                anchors.verticalCenter: parent.verticalCenter
                x: root.checked ? parent.width - width - 3 : 3
                color: root.checked ? Theme.colors.accentFg : Theme.colors.fg

                Behavior on x {
                    enabled: !Config.reducedMotion
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }
            }
        }
    }
}
