import QtQuick
import QtQuick.Layouts
import qs.config

FocusScope {
    id: root

    property var flow: null
    signal cancelRequested()

    function focusInput() {
        Qt.callLater(() => {
            if (root.visible) {
                pwInput.forceActiveFocus()
            }
        })
    }

    onVisibleChanged: {
        if (visible) {
            pwInput.text = ""
            focusInput()
        }
    }

    function submitAuth() {
        if (!flow) return
        flow.submit(pwInput.text)
        pwInput.text = ""
    }

    function cancelAuth() {
        pwInput.text = ""
        cancelRequested()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Config.innerPadding + 4
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                implicitWidth: 34
                implicitHeight: 34
                radius: 17
                color: Theme.surface
                border.width: 1
                border.color: Theme.accent

                Text {
                    anchors.centerIn: parent
                    text: "󰒃"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSizeLg
                    color: Theme.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: "Autenticación requerida"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMd
                    font.bold: true
                    color: Theme.fg
                }

                Text {
                    Layout.fillWidth: true
                    text: root.flow ? (root.flow.actionId || "") : ""
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    color: Theme.fgMuted
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: root.flow ? (root.flow.message || "Se requieren permisos elevados.") : ""
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            color: Theme.fg
        }

        Text {
            Layout.fillWidth: true
            visible: root.flow && root.flow.supplementaryMessage !== ""
            text: root.flow ? root.flow.supplementaryMessage : ""
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeXs
            color: root.flow && root.flow.supplementaryIsError ? Theme.urgent : Theme.warning
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 38
            radius: Theme.radiusMd
            color: Theme.surface
            border.width: 1
            border.color: pwInput.activeFocus ? Theme.accent : Theme.border

            TextInput {
                id: pwInput
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                focus: root.visible
                verticalAlignment: TextInput.AlignVCenter
                echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMd
                color: Theme.fg
                clip: true

                Keys.onEscapePressed: root.cancelAuth()
                Keys.onReturnPressed: root.submitAuth()
                Keys.onEnterPressed: root.submitAuth()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pwInput.text.length === 0
                    text: root.flow && root.flow.inputPrompt ? root.flow.inputPrompt : "Contraseña..."
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.fgMuted
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: cancelTxt.implicitWidth + 24
                implicitHeight: 32
                radius: 16
                color: cancelMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: Theme.border

                Text {
                    id: cancelTxt
                    anchors.centerIn: parent
                    text: "Cancel"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.fg
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cancelAuth()
                }
            }

            Rectangle {
                implicitWidth: authTxt.implicitWidth + 24
                implicitHeight: 32
                radius: 16
                color: authMouse.containsMouse ? Theme.accent : Theme.surfaceHover
                border.width: 1
                border.color: Theme.accent

                Text {
                    id: authTxt
                    anchors.centerIn: parent
                    text: "Authenticate"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: authMouse.containsMouse ? Theme.accentFg : Theme.fg
                }

                MouseArea {
                    id: authMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.submitAuth()
                }
            }
        }
    }
}
