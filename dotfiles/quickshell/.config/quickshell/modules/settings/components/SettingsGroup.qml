import QtQuick
import QtQuick.Layouts
import qs.config

ColumnLayout {
    id: root

    property string title: ""
    default property alias content: rowsCol.data

    Layout.fillWidth: true
    spacing: 6

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        visible: root.title !== ""
        text: root.title
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
        font.italic: false
        color: Theme.colors.fgMuted
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: rowsCol.implicitHeight
        radius: 14
        color: Theme.colors.surface
        clip: true

        ColumnLayout {
            id: rowsCol
            width: parent.width
            spacing: 0
        }
    }
}
