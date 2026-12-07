import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root

    property string label: ""
    property string description: ""
    property string actionLabel: ""
    property bool destructive: false
    property bool interactive: true

    signal triggered()

    Layout.fillWidth: true
    implicitHeight: Math.max(50, rowLayout.implicitHeight + 22)
    opacity: interactive ? 1.0 : 0.48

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
        onClicked: root.triggered()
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
                color: root.destructive ? Theme.colors.urgent : Theme.colors.fg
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

        Rectangle {
            visible: root.actionLabel !== ""
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: btnTxt.implicitWidth + 20
            implicitHeight: 28
            radius: 9
            color: {
                if (rowMouse.containsMouse && root.interactive) {
                    return root.destructive ? Theme.colors.urgent : Theme.colors.accent
                }
                return Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            Behavior on color {
                enabled: !Config.reducedMotion
                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            Text {
                id: btnTxt
                anchors.centerIn: parent
                text: root.actionLabel
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.italic: false
                color: {
                    if (rowMouse.containsMouse && root.interactive) {
                        return Theme.colors.accentFg
                    }
                    return root.destructive ? Theme.colors.urgent : Theme.colors.fg
                }
            }
        }

        Text {
            visible: root.actionLabel === ""
            Layout.alignment: Qt.AlignVCenter
            text: "󰅂"
            font.family: Theme.iconFontFamily
            font.pixelSize: 15
            font.italic: false
            color: rowMouse.containsMouse && root.interactive ? Theme.colors.accent : Theme.colors.fgMuted
        }
    }
}
