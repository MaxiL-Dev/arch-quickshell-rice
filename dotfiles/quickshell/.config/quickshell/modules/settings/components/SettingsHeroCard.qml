import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    property string icon: "󰒓"
    property string title: ""
    property string subtitle: ""

    Layout.fillWidth: true
    implicitHeight: contentCol.implicitHeight + 40
    radius: 14
    color: Theme.colors.surface

    ColumnLayout {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 8

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 44
            Layout.preferredHeight: 44
            radius: 22
            color: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.16)

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.iconFontFamily
                font.pixelSize: 20
                font.italic: false
                color: Theme.colors.accent
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: 18
            font.weight: Font.DemiBold
            font.italic: false
            color: Theme.colors.fg
        }

        Text {
            Layout.fillWidth: true
            visible: root.subtitle !== ""
            horizontalAlignment: Text.AlignHCenter
            text: root.subtitle
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.italic: false
            color: Theme.colors.fgMuted
        }
    }
}
