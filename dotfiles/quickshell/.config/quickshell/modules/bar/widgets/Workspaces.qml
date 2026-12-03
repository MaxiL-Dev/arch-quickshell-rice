import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.config

RowLayout {
    required property string screenName
    spacing: 6

    Repeater {
        model: 5

        Rectangle {
            readonly property int wsId: index + 1
            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)
            readonly property bool isFocused: ws ? ws.focused : false
            readonly property bool isOccupied: ws !== undefined

            width: isFocused ? 28 : 20
            height: 20
            radius: Theme.radius
            color: isFocused ? Theme.colors.accent : (isOccupied ? Theme.colors.surface : "transparent")

            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text: wsId
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: isFocused ? Theme.colors.background : Theme.colors.foreground
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch(
                    Hyprland.usingLua
                        ? `hl.dsp.focus({ workspace = ${wsId} })`
                        : `workspace ${wsId}`
                )
            }
        }
    }
}
