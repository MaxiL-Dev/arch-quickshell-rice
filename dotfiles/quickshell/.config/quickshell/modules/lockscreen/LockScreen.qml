import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services

Scope {
    id: root

    property bool locked: false
    property bool authenticating: false
    property string errorText: ""
    property string passwordText: ""
    property string cachedWallpaper: ""
    property string activeWallpaper: ""
    property string _pendingPassword: ""
    property bool _hasPendingPassword: false
    property int shakeTick: 0

    readonly property string _candidateWallpaper: {
        const svcWp = (Services.ThemeWallpaperService.currentWallpaper || "").trim()
        if (svcWp !== "") return svcWp
        return cachedWallpaper
    }

    function _verifyWallpaper() {
        const cand = _candidateWallpaper
        if (cand === "") {
            activeWallpaper = ""
            return
        }
        const localPath = cand.startsWith("file://") ? cand.slice(7) : cand
        if (wpVerifyProc.running) wpVerifyProc.running = false
        wpVerifyProc.pendingPath = cand
        wpVerifyProc.command = ["test", "-f", localPath]
        wpVerifyProc.running = true
    }

    on_CandidateWallpaperChanged: _verifyWallpaper()

    readonly property string networkLabel: {
        const net = Services.NetworkService
        if (net.isWifi && net.connectedSsid !== "") return net.connectedSsid
        if (net.isWired) return "Ethernet"
        if (net.connected) return net.activeName
        return "Sin conexión"
    }

    function lock() {
        if (locked) return
        cachedWallpaperFile.reload()
        _verifyWallpaper()
        passwordText = ""
        errorText = ""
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

    FileView {
        id: cachedWallpaperFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/current-wallpaper"
        watchChanges: true
        printErrors: false
        onLoaded: root.cachedWallpaper = text().trim()
        onFileChanged: reload()
    }

    Process {
        id: wpVerifyProc
        property string pendingPath: ""
        onExited: (exitCode) => {
            root.activeWallpaper = (exitCode === 0) ? pendingPath : ""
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
                root.locked = false
                sessionLock.unlock()
            } else {
                root.passwordText = ""
                root.errorText = "Contraseña incorrecta"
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
                color: "#000000"

                property string timeText: ""
                property string dateText: ""
                property bool entered: false
                property bool errorBorderActive: false

                function updateClock() {
                    const now = new Date()
                    timeText = Core.DateUtils.formatTime(now)
                    dateText = Core.DateUtils.formatLongDate(now)
                }

                Component.onCompleted: {
                    updateClock()
                    entered = true
                    Qt.callLater(() => {
                        if (typeof pwInput !== "undefined" && pwInput !== null) {
                            pwInput.forceActiveFocus()
                        }
                    })
                }

                Timer {
                    interval: 1000
                    running: true
                    repeat: true
                    onTriggered: lockSurface.updateClock()
                }

                Timer {
                    id: errorBorderTimer
                    interval: 1600
                    repeat: false
                    onTriggered: lockSurface.errorBorderActive = false
                }

                Item {
                    id: keyRoot
                    anchors.fill: parent

                    // Software-safe low-resolution ambient blurred wallpaper (zero GPU shaders)
                    Image {
                        id: bgImg
                        anchors.fill: parent
                        visible: root.activeWallpaper !== "" && status === Image.Ready
                        source: root.activeWallpaper !== ""
                            ? (root.activeWallpaper.startsWith("file://") ? root.activeWallpaper : ("file://" + root.activeWallpaper))
                            : ""
                        sourceSize: lockSurface.width >= lockSurface.height ? Qt.size(64, 36) : Qt.size(36, 64)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        cache: true
                    }

                    // OLED contrast veil over blurred wallpaper
                    Rectangle {
                        anchors.fill: parent
                        visible: bgImg.visible
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#73000000" }
                            GradientStop { position: 1.0; color: "#8C000000" }
                        }
                    }

                    // Click anywhere on lock surface keeps focus on password input
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        onClicked: pwInput.forceActiveFocus()
                    }

                    // Foreground content with smooth fade-in (360ms OutQuint)
                    Item {
                        id: contentFade
                        anchors.fill: parent
                        opacity: lockSurface.entered ? 1.0 : 0.0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Config.reducedMotion ? 80 : 360
                                easing.type: Easing.OutQuint
                            }
                        }

                        // Top-centered Dynamic Island style OLED status pill
                        Rectangle {
                            anchors.top: parent.top
                            anchors.topMargin: 12
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitWidth: Math.min(parent.width - 48, statusRow.implicitWidth + 28)
                            height: 34
                            radius: 17
                            color: "#000000"
                            border.width: 0

                            RowLayout {
                                id: statusRow
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.width - 24)
                                spacing: 8

                                RowLayout {
                                    spacing: 6

                                    Text {
                                        text: Services.NetworkService.icon
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 13
                                        color: Services.NetworkService.connected ? Theme.accent : "#8E887E"
                                    }

                                    Text {
                                        text: root.networkLabel
                                        textFormat: Text.PlainText
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#EAE3D2"
                                        elide: Text.ElideRight
                                        Layout.maximumWidth: 160
                                    }
                                }

                                Text {
                                    visible: Services.SystemInfo.isLaptop
                                    text: "·"
                                    font.family: Theme.fonts.ui
                                    font.pixelSize: 12
                                    color: "#8E887E"
                                }

                                RowLayout {
                                    visible: Services.SystemInfo.isLaptop
                                    spacing: 5

                                    Text {
                                        text: Services.SystemInfo.onBattery ? "󰁹" : "󰂄"
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 13
                                        color: Services.SystemInfo.batteryPercent <= 20 && Services.SystemInfo.onBattery
                                            ? Theme.urgent
                                            : Theme.accent
                                    }

                                    Text {
                                        text: Services.SystemInfo.batteryPercent + "%"
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: Services.SystemInfo.batteryPercent <= 20 && Services.SystemInfo.onBattery
                                            ? Theme.urgent
                                            : "#EAE3D2"
                                    }
                                }

                                Text {
                                    visible: Services.MediaService.isPlaying && Services.MediaService.title !== ""
                                    text: "·"
                                    font.family: Theme.fonts.ui
                                    font.pixelSize: 12
                                    color: "#8E887E"
                                }

                                RowLayout {
                                    visible: Services.MediaService.isPlaying && Services.MediaService.title !== ""
                                    spacing: 5

                                    Text {
                                        text: "󰎈"
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 12
                                        color: Theme.accent
                                    }

                                    Text {
                                        text: Services.MediaService.title
                                        textFormat: Text.PlainText
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#EAE3D2"
                                        elide: Text.ElideRight
                                        Layout.maximumWidth: 160
                                    }
                                }
                            }
                        }

                        // Center clock & Spanish date
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: -64
                            spacing: 4

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: lockSurface.timeText
                                font.family: Theme.fonts.ui
                                font.pixelSize: 88
                                font.weight: Font.DemiBold
                                font.letterSpacing: -2
                                color: "#EAE3D2"
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: lockSurface.dateText
                                font.family: Theme.fonts.ui
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: Qt.rgba(0.918, 0.890, 0.824, 0.78)
                            }
                        }

                        // Bottom user identity, OLED password capsule & reserved feedback row
                        Column {
                            id: authCol
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 56
                            spacing: 12

                            // User avatar + username
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 8

                                Rectangle {
                                    width: 38
                                    height: 38
                                    radius: 19
                                    color: "#161514"
                                    border.width: 0

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰀄"
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 16
                                        color: Theme.accent
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Services.SystemInfo.username
                                    font.family: Theme.fonts.ui
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    color: "#EAE3D2"
                                }
                            }

                            // Password capsule container (shake target)
                            Item {
                                id: capsuleWrapper
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 300
                                height: 46

                                SequentialAnimation {
                                    id: shakeAnim
                                    running: false
                                    NumberAnimation { target: capsuleRect; property: "x"; to: -10; duration: 55; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: capsuleRect; property: "x"; to: 10; duration: 55; easing.type: Easing.InOutCubic }
                                    NumberAnimation { target: capsuleRect; property: "x"; to: -7; duration: 55; easing.type: Easing.InOutCubic }
                                    NumberAnimation { target: capsuleRect; property: "x"; to: 5; duration: 50; easing.type: Easing.InOutCubic }
                                    NumberAnimation { target: capsuleRect; property: "x"; to: 0; duration: 50; easing.type: Easing.OutCubic }
                                }

                                Connections {
                                    target: root
                                    function onShakeTickChanged() {
                                        if (root.shakeTick > 0) {
                                            lockSurface.errorBorderActive = true
                                            errorBorderTimer.restart()
                                            if (!Config.reducedMotion) {
                                                shakeAnim.restart()
                                            }
                                            Qt.callLater(() => pwInput.forceActiveFocus())
                                        }
                                    }
                                }

                                Rectangle {
                                    id: capsuleRect
                                    x: 0
                                    y: 0
                                    width: 300
                                    height: 46
                                    radius: 23
                                    color: "#000000"
                                    border.width: lockSurface.errorBorderActive ? 1.5 : 0
                                    border.color: lockSurface.errorBorderActive ? Theme.urgent : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 18
                                        anchors.rightMargin: 7
                                        spacing: 8

                                        TextInput {
                                            id: pwInput
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            focus: true
                                            echoMode: TextInput.Password
                                            font.family: Theme.fonts.ui
                                            font.pixelSize: 14
                                            color: "#EAE3D2"
                                            enabled: !root.authenticating
                                            clip: true

                                            cursorDelegate: Rectangle {
                                                width: 2
                                                color: Theme.accent
                                                visible: pwInput.cursorVisible && pwInput.activeFocus
                                            }

                                            Connections {
                                                target: root
                                                function onPasswordTextChanged() {
                                                    if (pwInput.text !== root.passwordText) {
                                                        pwInput.text = root.passwordText
                                                        pwInput.cursorPosition = pwInput.text.length
                                                    }
                                                }
                                            }

                                            onTextChanged: {
                                                if (root.passwordText !== text) {
                                                    root.passwordText = text
                                                    if (text.length > 0) {
                                                        if (root.errorText !== "") root.errorText = ""
                                                        if (lockSurface.errorBorderActive) {
                                                            lockSurface.errorBorderActive = false
                                                            errorBorderTimer.stop()
                                                        }
                                                    }
                                                }
                                            }

                                            onAccepted: root.submitPassword()

                                            Keys.onEscapePressed: (event) => {
                                                root.passwordText = ""
                                                root.errorText = ""
                                                lockSurface.errorBorderActive = false
                                                errorBorderTimer.stop()
                                                pwInput.forceActiveFocus()
                                                event.accepted = true
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: pwInput.text.length === 0
                                                text: "Contraseña..."
                                                font.family: Theme.fonts.ui
                                                font.pixelSize: 14
                                                color: "#7A766F"
                                            }
                                        }

                                        // Submit circle button (32x32, radius 16)
                                        Rectangle {
                                            id: submitBtn
                                            Layout.preferredWidth: 32
                                            Layout.preferredHeight: 32
                                            Layout.alignment: Qt.AlignVCenter
                                            radius: 16
                                            readonly property bool hasInput: pwInput.text.length > 0
                                            color: hasInput ? Theme.accent : "#1F1E1C"

                                            Behavior on color {
                                                enabled: !Config.reducedMotion
                                                ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                                            }

                                            SequentialAnimation {
                                                running: root.authenticating && !Config.reducedMotion
                                                loops: Animation.Infinite
                                                onRunningChanged: {
                                                    if (!running) submitBtn.opacity = 1.0
                                                }
                                                NumberAnimation { target: submitBtn; property: "opacity"; from: 1.0; to: 0.45; duration: 480; easing.type: Easing.InOutSine }
                                                NumberAnimation { target: submitBtn; property: "opacity"; from: 0.45; to: 1.0; duration: 480; easing.type: Easing.InOutSine }
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: "→"
                                                font.family: Theme.fonts.ui
                                                font.pixelSize: 15
                                                font.weight: Font.DemiBold
                                                color: submitBtn.hasInput ? "#000000" : "#7A766F"

                                                Behavior on color {
                                                    enabled: !Config.reducedMotion
                                                    ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                acceptedButtons: Qt.LeftButton
                                                cursorShape: submitBtn.hasInput && !root.authenticating ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                enabled: submitBtn.hasInput && !root.authenticating
                                                onClicked: root.submitPassword()
                                            }
                                        }
                                    }
                                }
                            }

                            // Fixed-height reserved feedback slot (never shifts layout)
                            Item {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 300
                                height: 20

                                Text {
                                    anchors.centerIn: parent
                                    visible: root.authenticating || root.errorText !== ""
                                    text: root.authenticating ? "Verificando..." : root.errorText
                                    font.family: Theme.fonts.ui
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: root.authenticating ? "#9C968B" : Theme.urgent
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
