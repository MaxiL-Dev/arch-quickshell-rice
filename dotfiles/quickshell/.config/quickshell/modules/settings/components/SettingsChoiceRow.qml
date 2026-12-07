import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root

    property string label: ""
    property string description: ""
    // Array of { id: "...", label: "..." }
    property var options: []
    property string currentValue: ""
    property bool interactive: true

    signal selected(string optionId)

    Layout.fillWidth: true
    implicitHeight: Math.max(54, rowLayout.implicitHeight + 22)
    opacity: interactive ? 1.0 : 0.48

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

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: segRow.implicitWidth + 6
            implicitHeight: 30
            radius: 10
            color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)

            RowLayout {
                id: segRow
                anchors.centerIn: parent
                spacing: 3

                Repeater {
                    model: root.options

                    Rectangle {
                        id: choicePill
                        required property var modelData
                        readonly property bool active: modelData.id === root.currentValue

                        implicitWidth: choiceTxt.implicitWidth + 18
                        implicitHeight: 24
                        radius: 8
                        color: choicePill.active
                            ? Theme.colors.accent
                            : (choiceMouse.containsMouse && root.interactive
                                ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)
                                : "transparent")

                        Behavior on color {
                            enabled: !Config.reducedMotion
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        Text {
                            id: choiceTxt
                            anchors.centerIn: parent
                            text: choicePill.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: choicePill.active ? Font.DemiBold : Font.Medium
                            font.italic: false
                            color: choicePill.active ? Theme.colors.accentFg : Theme.colors.fg
                        }

                        MouseArea {
                            id: choiceMouse
                            anchors.fill: parent
                            enabled: root.interactive
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.selected(choicePill.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
