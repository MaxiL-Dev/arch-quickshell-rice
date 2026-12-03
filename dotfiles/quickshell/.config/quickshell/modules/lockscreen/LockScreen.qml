import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.config
import qs.services as Services

Scope {
    id: root

    property bool locked: false
    property bool promptVisible: false
    property bool authenticating: false
    property string errorText: ""
    property string passwordText: ""
    property string _pendingPassword: ""
    property bool _hasPendingPassword: false
    property int shakeTick: 0

    function lock() {
        if (locked) return
        passwordText = ""
        errorText = ""
        promptVisible = false
        authenticating = false
        _pendingPassword = ""
        _hasPendingPassword = false
        locked = true
    }

    function submitPassword() {
        if (authenticating || passwordText.length === 0) return
        errorText = ""
        authenticating = true
        _pendingPassword = passwordText
        _hasPendingPassword = true
        if (!pam.start()) {
            authenticating = false
            _pendingPassword = ""
            _hasPendingPassword = false
            errorText = "No se pudo iniciar PAM"
            shakeTick++
        }
    }

    PamContext {
        id: pam
        config: "system-auth"
        user: Services.SystemInfo.username

        onResponseRequiredChanged: {
            if (pam.responseRequired && root._hasPendingPassword) {
                const pw = root._pendingPassword
                root._pendingPassword = ""
                root._hasPendingPassword = false
                pam.respond(pw)
            }
        }

        onCompleted: (result) => {
            root.authenticating = false
            root._pendingPassword = ""
            root._hasPendingPassword = false
            if (result === PamResult.Success) {
                root.passwordText = ""
                root.errorText = ""
                root.promptVisible = false
                root.locked = false
                sessionLock.unlock()
            } else {
                root.passwordText = ""
                root.errorText = pam.message !== "" ? pam.message : "Contraseña incorrecta"
                root.shakeTick++
            }
        }

        onError: (err) => {
            root.authenticating = false
            root._pendingPassword = ""
            root._hasPendingPassword = false
            root.passwordText = ""
            root.errorText = "Error de autenticación"
            root.shakeTick++
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: root.locked

        surface: Component {
            WlSessionLockSurface {
                id: lockSurface
                color: Theme.bg

                property string timeText: ""
                property string dateText: ""

                function updateClock() {
                    const now = new Date()
                    timeText = Qt.formatDateTime(now, "HH:mm")
                    dateText = Qt.formatDateTime(now, "dddd, dd MMMM")
                }

                Component.onCompleted: updateClock()

                Timer {
                    interval: 1000
                    running: true
                    repeat: true
                    onTriggered: lockSurface.updateClock()
                }

                Item {
                    id: keyRoot
                    anchors.fill: parent
                    focus: true

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            root.passwordText = ""
                            root.errorText = ""
                            root.promptVisible = false
                            event.accepted = true
                            return
                        }
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (!root.promptVisible) {
                                root.promptVisible = true
                                Qt.callLater(() => pwInput.forceActiveFocus())
                            } else {
                                root.submitPassword()
                            }
                            event.accepted = true
                            return
                        }
                        if (!root.promptVisible && event.text && event.text.length > 0 && event.key !== Qt.Key_Backspace) {
                            root.promptVisible = true
                            root.passwordText += event.text
                            Qt.callLater(() => {
                                pwInput.forceActiveFocus()
                                pwInput.cursorPosition = pwInput.text.length
                            })
                            event.accepted = true
                        }
                    }

                    // Background wallpaper (blurred when !reducedMotion, clean scrim fallback in VM)
                    Image {
                        id: bgImg
                        anchors.fill: parent
                        visible: Services.ThemeWallpaperService.currentWallpaper !== ""
                        source: Services.ThemeWallpaperService.currentWallpaper !== ""
                            ? ("file://" + Services.ThemeWallpaperService.currentWallpaper)
                            : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    MultiEffect {
                        anchors.fill: bgImg
                        source: bgImg
                        visible: bgImg.visible && bgImg.status === Image.Ready && !Config.reducedMotion
                        blurEnabled: true
                        blur: 0.75
                        blurMax: 32
                    }

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.72) }
                            GradientStop { position: 1.0; color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.88) }
                        }
                    }

                    // Top-right mini status pill (Wi-Fi + Battery if laptop)
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 20
                        implicitWidth: statusRow.implicitWidth + 24
                        implicitHeight: 34
                        radius: 17
                        color: Theme.bgAlpha
                        border.width: 1
                        border.color: Theme.border

                        RowLayout {
                            id: statusRow
                            anchors.centerIn: parent
                            spacing: 10

                            RowLayout {
                                spacing: 6

                                Text {
                                    text: Services.NetworkService.icon
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    color: Theme.fg
                                }

                                Text {
                                    text: Services.NetworkService.activeName
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    color: Theme.fg
                                }
                            }

                            RowLayout {
                                visible: Services.SystemInfo.isLaptop
                                spacing: 5

                                Text {
                                    text: Services.SystemInfo.onBattery ? "󰁹" : "󰂄"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    color: Services.SystemInfo.batteryPercent <= 20 && Services.SystemInfo.onBattery
                                        ? Theme.urgent
                                        : Theme.fg
                                }

                                Text {
                                    text: Services.SystemInfo.batteryPercent + "%"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    color: Services.SystemInfo.batteryPercent <= 20 && Services.SystemInfo.onBattery
                                        ? Theme.urgent
                                        : Theme.fg
                                }
                            }
                        }
                    }

                    // Centered large clock & date
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -70
                        spacing: 6

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: lockSurface.timeText
                            font.family: Theme.fontFamily
                            font.pixelSize: 78
                            font.bold: true
                            color: Theme.fg
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: lockSurface.dateText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLg
                            color: Theme.fgMuted
                        }
                    }

                    // Bottom user badge & password prompt
                    Column {
                        id: authCol
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 64
                        spacing: 12

                        SequentialAnimation {
                            id: shakeAnim
                            running: false
                            NumberAnimation { target: authCol; property: "anchors.horizontalCenterOffset"; to: -12; duration: 55 }
                            NumberAnimation { target: authCol; property: "anchors.horizontalCenterOffset"; to: 12; duration: 55 }
                            NumberAnimation { target: authCol; property: "anchors.horizontalCenterOffset"; to: -8; duration: 55 }
                            NumberAnimation { target: authCol; property: "anchors.horizontalCenterOffset"; to: 0; duration: 55 }
                        }

                        Connections {
                            target: root
                            function onShakeTickChanged() {
                                if (!Config.reducedMotion && root.shakeTick > 0) {
                                    shakeAnim.restart()
                                }
                            }
                        }

                        // Avatar & username
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 10

                            Rectangle {
                                width: 38
                                height: 38
                                radius: 19
                                color: Theme.surface
                                border.width: 1
                                border.color: Theme.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰀄"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSizeLg
                                    color: Theme.accent
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Services.SystemInfo.username
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeMd
                                font.bold: true
                                color: Theme.fg
                            }
                        }

                        // Password pill (revealed on keypress or click)
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 280
                            height: root.promptVisible ? 44 : 0
                            opacity: root.promptVisible ? 1.0 : 0.0
                            visible: height > 0
                            radius: 22
                            color: Theme.bgAlpha
                            border.width: 1
                            border.color: root.errorText !== "" ? Theme.urgent : Theme.accent
                            clip: true

                            Behavior on height {
                                enabled: !Config.reducedMotion
                                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            Behavior on opacity {
                                enabled: !Config.reducedMotion
                                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 14
                                spacing: 8

                                TextInput {
                                    id: pwInput
                                    Layout.fillWidth: true
                                    echoMode: TextInput.Password
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeMd
                                    color: Theme.fg
                                    text: root.passwordText
                                    enabled: !root.authenticating
                                    clip: true

                                    onTextChanged: {
                                        if (root.passwordText !== text) {
                                            root.passwordText = text
                                        }
                                    }
                                    onAccepted: root.submitPassword()

                                    Keys.onEscapePressed: {
                                        root.passwordText = ""
                                        root.errorText = ""
                                        root.promptVisible = false
                                        keyRoot.forceActiveFocus()
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: pwInput.text.length === 0
                                        text: root.authenticating ? "Verificando..." : "Contraseña..."
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.fgMuted
                                    }
                                }

                                Text {
                                    text: root.authenticating ? "󰑐" : "󰌑"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSizeMd
                                    color: Theme.accent
                                }
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: !root.promptVisible
                            text: "Escribí tu contraseña para desbloquear"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: root.errorText !== ""
                            text: root.errorText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: Theme.urgent
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        onClicked: {
                            if (!root.promptVisible) {
                                root.promptVisible = true
                            }
                            pwInput.forceActiveFocus()
                        }
                    }
                }
            }
        }
    }
}
