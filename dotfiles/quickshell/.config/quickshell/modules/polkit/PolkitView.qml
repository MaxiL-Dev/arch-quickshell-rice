import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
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
        let raw = ""
        if (flow && flow.selectedIdentity && flow.selectedIdentity.displayName) {
            raw = String(flow.selectedIdentity.displayName)
        } else if (flow && flow.identities && flow.identities.length > 0 && flow.identities[0] && flow.identities[0].displayName) {
            raw = String(flow.identities[0].displayName)
        }
        raw = raw.replace(/^unix-user:/, "").trim()
        return raw !== "" ? raw : Services.SystemInfo.username
    }
    readonly property string localizedMessage: localizePolkitMessage(flow ? flow.message : "")
    readonly property string localizedPrompt: localizeInputPrompt(flow ? flow.inputPrompt : "")
    readonly property string displayError: {
        if (errorText !== "") return errorText
        if (flow && flow.supplementaryMessage !== "") {
            return localizePolkitError(flow.supplementaryMessage)
        }
        return ""
    }

    function localizeInputPrompt(rawPrompt) {
        const s = String(rawPrompt || "").trim()
        if (s === "" || /^password[:\s]*$/i.test(s) || /\bpassword\b/i.test(s)) {
            return Core.I18n.tr("Contraseña...", "Password...")
        }
        if (/\bpin\b/i.test(s)) {
            return "PIN..."
        }
        return Core.I18n.tr("Contraseña...", "Password...")
    }

    function localizePolkitMessage(rawMsg) {
        const s = String(rawMsg || "").trim()
        if (s === "") {
            return Core.I18n.tr("Se requieren permisos de administrador para continuar.", "Administrator privileges are required to continue.")
        }
        if (Core.I18n.isEn) {
            return s
        }

        let m = s.match(/^Authentication is needed to run\s+[`'"]([^`'"]+)[`'"]\s+as the super user\.?$/i)
        if (m) {
            return "Se requiere autenticación para ejecutar '" + m[1] + "' como administrador."
        }

        m = s.match(/^Authentication is needed to run\s+(.+?)\s+as the super user\.?$/i)
        if (m) {
            return "Se requiere autenticación para ejecutar " + m[1] + " como administrador."
        }

        if (/^Authentication is required to manage system services or (?:unit files|units)\.?$/i.test(s)) {
            return "Se requiere autenticación para administrar servicios del sistema."
        }

        if (/^Authentication is required to reload the systemd state\.?$/i.test(s)) {
            return "Se requiere autenticación para recargar el estado de systemd."
        }

        if (/^Authentication is required to set system environment variables\.?$/i.test(s)) {
            return "Se requiere autenticación para modificar variables de entorno del sistema."
        }

        if (/^Authentication is required to (?:reboot|restart) the system\.?$/i.test(s)) {
            return "Se requiere autenticación para reiniciar el sistema."
        }

        if (/^Authentication is required to (?:power off|shut ?down) the system\.?$/i.test(s)) {
            return "Se requiere autenticación para apagar el sistema."
        }

        if (/^Authentication is required to suspend the system\.?$/i.test(s)) {
            return "Se requiere autenticación para suspender el sistema."
        }

        if (/^Authentication is required to hibernate the system\.?$/i.test(s)) {
            return "Se requiere autenticación para hibernar el sistema."
        }

        m = s.match(/^Authentication is (?:required|needed) to\s+(.+?)\.?$/i)
        if (m) {
            const quoted = m[1].match(/[`'"]([^`'"]+)[`'"]/)
            if (quoted) {
                return "Se requiere autenticación para ejecutar '" + quoted[1] + "'."
            }
            return "Se requiere autenticación de administrador para continuar."
        }

        if (/\b(authentication|required|needed|super user|manage|system|services|units|password|please)\b/i.test(s)) {
            return "Se requiere autenticación de administrador para continuar."
        }

        return s
    }

    function localizePolkitError(rawErr) {
        const s = String(rawErr || "").trim()
        if (s === "") return ""

        if (/maximum number of tries|too many authentication failures|account locked/i.test(s)) {
            return Core.I18n.tr("Demasiados intentos fallidos. Esperá un momento.", "Too many failed attempts. Wait a moment.")
        }
        if (/user not known|unknown user/i.test(s)) {
            return Core.I18n.tr("Usuario desconocido.", "Unknown user.")
        }
        if (/authentication\s*(failed|failure|error)|sorry,\s*try again|incorrect password|wrong password|\b(authentication|password|incorrect|failed|denied|sorry|try again|permission)\b/i.test(s)) {
            return Core.I18n.tr("Contraseña incorrecta, intentá de nuevo.", "Incorrect password, try again.")
        }
        return s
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
            const msg = (root.flow && root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "")
                ? root.localizePolkitError(root.flow.supplementaryMessage)
                : ""
            root.errorText = msg !== "" ? msg : Core.I18n.tr("Contraseña incorrecta, intentá de nuevo.", "Incorrect password, try again.")
            pwInput.text = ""
            root.focusInput()
        }

        function onFailedChanged() {
            if (root.flow && root.flow.failed) {
                root.verifying = false
                const msg = (root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "")
                    ? root.localizePolkitError(root.flow.supplementaryMessage)
                    : ""
                root.errorText = msg !== "" ? msg : Core.I18n.tr("Contraseña incorrecta, intentá de nuevo.", "Incorrect password, try again.")
                pwInput.text = ""
                root.focusInput()
            }
        }

        function onSupplementaryMessageChanged() {
            if (root.flow && root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "") {
                root.verifying = false
                root.errorText = root.localizePolkitError(root.flow.supplementaryMessage)
                pwInput.text = ""
                root.focusInput()
            }
        }

        function onIsResponseRequiredChanged() {
            if (root.flow && root.flow.isResponseRequired && root.verifying) {
                root.verifying = false
                if (root.errorText === "") {
                    const msg = (root.flow.supplementaryIsError && root.flow.supplementaryMessage !== "")
                        ? root.localizePolkitError(root.flow.supplementaryMessage)
                        : ""
                    root.errorText = msg !== "" ? msg : Core.I18n.tr("Contraseña incorrecta, intentá de nuevo.", "Incorrect password, try again.")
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
                antialiasing: true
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
                    text: Core.I18n.tr("Autenticación requerida", "Authentication required")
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
                    text: Core.I18n.tr("Usuario: ", "User: ") + root.identityLabel
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.fonts.ui
                    font.pixelSize: 12
                    font.italic: false
                    color: Theme.colors.fgMuted
                }
            }
        }

        // Descriptive action message (always localized to Spanish)
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            text: root.localizedMessage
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
                antialiasing: true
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
                            text: root.localizedPrompt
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
                        antialiasing: true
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
                antialiasing: true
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
                    text: Core.I18n.tr("Cancelar", "Cancel")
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
                antialiasing: true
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
                    text: root.verifying ? Core.I18n.tr("Verificando...", "Verifying...") : Core.I18n.tr("Autenticar", "Authenticate")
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
