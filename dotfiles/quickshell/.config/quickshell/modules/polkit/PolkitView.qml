import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services

FocusScope {
    id: root

    property var flow: null
    signal cancelRequested()

    property bool showPassword: false
    property bool verifying: false
    property string errorText: ""

    readonly property int desiredHeight: Math.max(220, Math.ceil(mainCol.implicitHeight) + 48)
    readonly property bool canSubmit: !!flow && pwInput.text.length > 0 && !verifying
    readonly property string identityLabel: {
        if (flow && flow.selectedIdentity && flow.selectedIdentity.displayName) {
            return String(flow.selectedIdentity.displayName)
        }
        if (flow && flow.identities && flow.identities.length > 0 && flow.identities[0] && flow.identities[0].displayName) {
            return String(flow.identities[0].displayName)
        }
        return Services.SystemInfo.username
    }
    readonly property string displayError: {
        if (errorText !== "") return errorText
        if (flow && flow.supplementaryMessage !== "") return flow.supplementaryMessage
        return ""
    }

    function resetState() {
        verifying = false
        errorText = ""
        showPassword = false
        pwInput.text = ""
    }

    function focusInput() {
        Qt.callLater(() => {
            if (root.visible) {
                pwInput.forceActiveFocus()
            }
        })
    }

    function submitAuth() {
        if (!canSubmit) return
        verifying = true
        errorText = ""
        flow.submit(pwInput.text)
    }

    function cancelAuth() {
        resetState()
        cancelRequested()
    }

    onVisibleChanged: {
        if (visible) {
            resetState()
            focusInput()
        } else {
            resetState()
        }
    }

    onEnabledChanged: {
        if (enabled) {
            focusInput()
        }
    }

    onFlowChanged: {
        resetState()
        if (visible) {
            focusInput()
        }
    }

    Connections {
        target: root.flow

        function onAuthenticationFailed() {
            root.verifying = false
            root.errorText = (root.flow && root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "")
                ? root.flow.supplementaryMessage
                : "Contraseña incorrecta, intentá de nuevo"
            pwInput.text = ""
            root.focusInput()
        }

        function onFailedChanged() {
            if (root.flow && root.flow.failed) {
                root.verifying = false
                root.errorText = (root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "")
                    ? root.flow.supplementaryMessage
                    : "Contraseña incorrecta, intentá de nuevo"
                pwInput.text = ""
                root.focusInput()
            }
        }

        function onSupplementaryMessageChanged() {
            if (root.flow && root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "") {
                root.verifying = false
                root.errorText = root.flow.supplementaryMessage
                pwInput.text = ""
                root.focusInput()
            }
        }

        function onIsResponseRequiredChanged() {
            if (root.flow && root.flow.isResponseRequired && root.verifying) {
                root.verifying = false
                if (root.errorText === "") {
                    root.errorText = (root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "")
                        ? root.flow.supplementaryMessage
                        : "Contraseña incorrecta, intentá de nuevo"
                }
                pwInput.text = ""
                root.focusInput()
            }
        }

        function onAuthenticationSucceeded() {
            root.resetState()
        }
    }

    // Absorb left-clicks on empty surface background
    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
    }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 24
        spacing: 14

        // Borderless header: translucent accent icon circle + title + user subtitle
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 20
                border.width: 0
                color: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.16)

                Text {
                    anchors.centerIn: parent
                    text: "󰒃"
                    font.family: Theme.fonts.icon
                    font.pixelSize: 19
                    font.italic: false
                    color: Theme.colors.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Autenticación requerida"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.fonts.ui
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    font.italic: false
                    color: Theme.colors.fg
                }

                Text {
                    Layout.fillWidth: true
                    text: "Usuario: " + root.identityLabel
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.fonts.ui
                    font.pixelSize: 12
                    font.italic: false
                    color: Theme.colors.fgMuted
                }
            }
        }

        // Descriptive action message
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            text: root.flow && root.flow.message !== ""
                ? root.flow.message
                : "Se requieren permisos de administrador para continuar."
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
            font.family: Theme.fonts.ui
            font.pixelSize: 13
            font.italic: false
            color: Theme.colors.fgMuted
        }

        // Borderless OLED password input + error feedback
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 44
                radius: 12
                border.width: 0
                color: Theme.colors.surface

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 10
                    spacing: 8

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            visible: pwInput.text.length === 0
                            text: "Contraseña..."
                            elide: Text.ElideRight
                            font.family: Theme.fonts.ui
                            font.pixelSize: 14
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        TextInput {
                            id: pwInput
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            focus: root.visible
                            enabled: !root.verifying
                            echoMode: (root.showPassword || (root.flow && root.flow.responseVisible))
                                ? TextInput.Normal
                                : TextInput.Password
                            font.family: Theme.fonts.ui
                            font.pixelSize: 14
                            font.italic: false
                            color: Theme.colors.fg
                            selectionColor: Theme.colors.accent
                            selectedTextColor: Theme.colors.accentFg
                            clip: true

                            cursorDelegate: Rectangle {
                                width: 2
                                color: Theme.colors.accent
                                visible: pwInput.cursorVisible && pwInput.activeFocus
                            }

                            onTextChanged: {
                                if (text.length > 0 && !root.verifying && root.errorText !== "") {
                                    root.errorText = ""
                                }
                            }

                            Keys.onEscapePressed: (event) => {
                                event.accepted = true
                                root.cancelAuth()
                            }
                            Keys.onReturnPressed: (event) => {
                                event.accepted = true
                                root.submitAuth()
                            }
                            Keys.onEnterPressed: (event) => {
                                event.accepted = true
                                root.submitAuth()
                            }
                        }
                    }

                    Rectangle {
                        visible: !(root.flow && root.flow.responseVisible)
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 14
                        border.width: 0
                        color: eyeMouse.containsMouse
                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)
                            : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: root.showPassword ? "󰈉" : "󰈈"
                            font.family: Theme.fonts.icon
                            font.pixelSize: 16
                            font.italic: false
                            color: eyeMouse.containsMouse ? Theme.colors.fg : Theme.colors.fgMuted
                        }

                        MouseArea {
                            id: eyeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.showPassword = !root.showPassword
                                pwInput.forceActiveFocus()
                            }
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.displayError !== ""
                text: root.displayError
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                font.family: Theme.fonts.ui
                font.pixelSize: 12
                font.weight: Font.Medium
                font.italic: false
                color: (root.errorText !== "" || (root.flow && root.flow.supplementaryIsError))
                    ? Theme.colors.urgent
                    : Theme.colors.warning
            }
        }

        // Action pills aligned right
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 10

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: cancelTxt.implicitWidth + 32
                implicitHeight: 36
                radius: 18
                border.width: 0
                color: cancelMouse.containsMouse
                    ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)
                    : Theme.colors.surface

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    id: cancelTxt
                    anchors.centerIn: parent
                    text: "Cancelar"
                    font.family: Theme.fonts.ui
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    font.italic: false
                    color: Theme.colors.fg
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cancelAuth()
                }
            }

            Rectangle {
                implicitWidth: authTxt.implicitWidth + 36
                implicitHeight: 36
                radius: 18
                border.width: 0
                color: Theme.colors.accent
                opacity: (!root.canSubmit && !root.verifying)
                    ? 0.45
                    : (root.verifying ? 0.75 : (authMouse.containsMouse ? 0.88 : 1.0))

                Behavior on opacity {
                    enabled: !Config.reducedMotion
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    id: authTxt
                    anchors.centerIn: parent
                    text: root.verifying ? "Verificando..." : "Autenticar"
                    font.family: Theme.fonts.ui
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    font.italic: false
                    color: Theme.colors.accentFg
                }

                MouseArea {
                    id: authMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.canSubmit
                    acceptedButtons: Qt.LeftButton
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.submitAuth()
                }
            }
        }
    }
}
