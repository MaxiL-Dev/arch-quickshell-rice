import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: "Search..."
    property string icon: ""
    property bool focused: input.activeFocus

    signal accepted()
    signal escapePressed()
    signal upPressed()
    signal downPressed()
    signal leftPressed()
    signal rightPressed()

    function focusInput() {
        input.forceActiveFocus()
    }

    function clear() {
        input.text = ""
    }

    implicitWidth: 320
    implicitHeight: 40
    radius: Theme.radiusMd
    color: Theme.surface
    border.width: 1
    border.color: focused ? Theme.accent : Theme.border

    Behavior on border.color {
        enabled: !Config.reducedMotion
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 8

        Text {
            visible: root.icon !== ""
            text: root.icon
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.fontSizeMd
            color: root.focused ? Theme.accent : Theme.fgMuted
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                visible: input.text.length === 0
                text: root.placeholder
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMd
                color: Theme.fgMuted
            }

            TextInput {
                id: input
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMd
                color: Theme.fg
                selectionColor: Theme.accent
                selectedTextColor: Theme.accentFg
                clip: true

                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Escape) {
                        root.escapePressed()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.accepted()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Up) {
                        root.upPressed()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Down) {
                        root.downPressed()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Left && input.text.length === 0) {
                        root.leftPressed()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Right && input.text.length === 0) {
                        root.rightPressed()
                        event.accepted = true
                    }
                }
            }
        }

        Text {
            visible: input.text.length > 0
            text: "󰅖"
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.fontSizeMd
            color: clearMouse.containsMouse ? Theme.fg : Theme.fgMuted

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.clear()
                    root.focusInput()
                }
            }
        }
    }
}
