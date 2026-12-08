import Quickshell
import Quickshell.Hyprland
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
    property string _pendingPassword: ""
    property bool _hasPendingPassword: false
    property int shakeTick: 0
    property date lockNow: new Date()
    property double lockedAtMs: 0
    property bool capsLockOn: false
    property string keyboardLayoutCode: ""

    readonly property string networkLabel: {
        const net = Services.NetworkService
        if (net.isWifi && net.connectedSsid !== "") return net.connectedSsid
        if (net.isWired) return "Ethernet"
        if (net.connected) return net.activeName
        return Core.I18n.tr("Sin conexión", "Disconnected")
    }

    function _formatLayoutCode(keymapName, rawLayout) {
        const km = String(keymapName || "").trim()
        const kmLower = km.toLowerCase()
        if (kmLower.indexOf("spanish") !== -1 || kmLower.indexOf("español") !== -1) return "ES"
        if (kmLower.indexOf("english") !== -1) return "US"
        if (kmLower.indexOf("portuguese") !== -1) return "PT"
        if (kmLower.indexOf("french") !== -1) return "FR"
        if (kmLower.indexOf("german") !== -1) return "DE"
        if (kmLower.indexOf("italian") !== -1) return "IT"
        const lay = String(rawLayout || "").split(",")[0].trim()
        if (lay !== "") return lay.slice(0, 2).toUpperCase()
        if (km !== "") return km.slice(0, 2).toUpperCase()
        return ""
    }

    function refreshCapsLock() {
        if (!capsProc.running) {
            capsProc.running = true
        }
    }

    function refreshKeyboardLayout() {
        if (!layoutProc.running) {
            layoutProc.running = true
        }
    }

    function unlockImmediate() {
        authenticating = false
        _pendingPassword = ""
        _hasPendingPassword = false
        passwordText = ""
        errorText = ""
        locked = false
    }

    function tryGraceUnlock() {
        if (!locked || authenticating || Config.lockGraceSeconds <= 0) return false
        const elapsed = Date.now() - lockedAtMs
        // Guard first 250ms so releasing the lock shortcut/click does not instantly unlock
        if (elapsed >= 250 && elapsed < Config.lockGraceSeconds * 1000) {
            unlockImmediate()
            return true
        }
        return false
    }

    function lock() {
        if (locked) return
        Services.ClockService.syncNow()
        lockNow = new Date()
        lockedAtMs = Date.now()
        if (Config.lockBgMode === "blurred"
                && Services.ThemeWallpaperService.lockWallpaperUrl === ""
                && Services.ThemeWallpaperService.currentWallpaper !== "") {
            Services.ThemeWallpaperService.generateLockWallpaper(
                Services.ThemeWallpaperService.currentWallpaper,
                Config.lockBlurRadius
            )
        }
        passwordText = ""
        errorText = ""
        authenticating = false
        _pendingPassword = ""
        _hasPendingPassword = false
        if (Config.lockShowCapsLock) {
            refreshCapsLock()
        } else {
            capsLockOn = false
        }
        if (Config.lockShowKeyboardLayout) {
            refreshKeyboardLayout()
        }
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
            if (Config.lockClearOnFail) {
                passwordText = ""
            }
            errorText = Core.I18n.tr("No se pudo iniciar PAM", "Failed to start PAM")
            shakeTick++
        }
    }

    // Keep lock clock synced to global ClockService when seconds are off
    Connections {
        target: Services.ClockService
        function onNowChanged() {
            if (root.locked) {
                root.lockNow = Services.ClockService.now
            }
        }
    }

    // 1s timer active ONLY while locked AND lockShowSeconds is enabled (0% CPU unlocked)
    Timer {
        id: lockSecondsTimer
        interval: 1000
        repeat: true
        running: root.locked && Config.lockShowClock && Config.lockShowSeconds
        onTriggered: root.lockNow = new Date()
    }

    // Reactive keyboard layout updates from Hyprland IPC events (zero polling)
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!root.locked || !Config.lockShowKeyboardLayout || !event) return
            if (event.name === "activelayout") {
                root.refreshKeyboardLayout()
            }
        }
    }

    // One-shot Caps Lock LED reader (zero continuous polling)
    Process {
        id: capsProc
        command: [
            "sh", "-c",
            "for f in /sys/class/leds/*::capslock/brightness; do [ -r \"$f\" ] && grep -qx 1 \"$f\" && echo 1 && exit 0; done; echo 0"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                root.capsLockOn = text.trim() === "1"
            }
        }
    }

    // One-shot delayed re-check after Key_CapsLock press so LED state settles
    Timer {
        id: capsRecheckTimer
        interval: 40
        repeat: false
        onTriggered: if (root.locked && Config.lockShowCapsLock) root.refreshCapsLock()
    }

    // One-shot keyboard layout reader via hyprctl devices -j
    Process {
        id: layoutProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text || "{}")
                    const kbs = parsed.keyboards || []
                    let kb = null
                    for (let i = 0; i < kbs.length; i++) {
                        if (kbs[i] && kbs[i].main) {
                            kb = kbs[i]
                            break
                        }
                    }
                    if (!kb && kbs.length > 0) kb = kbs[0]
                    if (kb) {
                        root.keyboardLayoutCode = root._formatLayoutCode(kb.active_keymap, kb.layout)
                        if (kb.capsLock !== undefined && Config.lockShowCapsLock) {
                            root.capsLockOn = !!kb.capsLock
                        }
                    }
                } catch (e) {}
            }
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
                root.unlockImmediate()
            } else {
                if (Config.lockClearOnFail) {
                    root.passwordText = ""
                }
                root.errorText = Core.I18n.tr("Contraseña incorrecta", "Incorrect password")
                root.shakeTick++
            }
        }

        onError: (err) => {
            root.authenticating = false
            root._pendingPassword = ""
            root._hasPendingPassword = false
            if (Config.lockClearOnFail) {
                root.passwordText = ""
            }
            root.errorText = Core.I18n.tr("Error de autenticación", "Authentication error")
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

                readonly property string timeText: Core.DateUtils.formatTime(root.lockNow, { showSeconds: Config.lockShowSeconds })
                readonly property string dateText: Core.DateUtils.formatLongDate(root.lockNow, Config.calendarLocale)
                readonly property string greetingText: Config.lockCustomGreeting.trim() !== ""
                    ? Config.lockCustomGreeting.trim()
                    : Services.SystemInfo.username
                readonly property color widgetSurfaceColor: Config.lockBgMode === "oled"
                    ? Theme.colors.surface
                    : "#000000"
                readonly property string bgSource: {
                    if (!root.locked || Config.lockBgMode === "oled") return ""
                    if (Config.lockBgMode === "wallpaper") return Services.ThemeWallpaperService.currentWallpaperUrl
                    return Services.ThemeWallpaperService.lockWallpaperUrl !== ""
                        ? Services.ThemeWallpaperService.lockWallpaperUrl
                        : Services.ThemeWallpaperService.currentWallpaperUrl
                }

                property bool entered: false
                property bool errorBorderActive: false
                property bool inputRevealed: !Config.lockHideInputUntilTyping
                property real _lastMouseX: -1
                property real _lastMouseY: -1

                // Hold-to-confirm state for quick power buttons (900ms radial arc)
                property int powerHoldingIndex: -1
                property int powerActiveRingIndex: -1
                property real powerHoldProgress: 0.0
                property string powerHoverLabel: ""
                readonly property var powerActions: [
                    { id: "suspend", label: Core.I18n.tr("Mantené presionado para suspender", "Hold to suspend"), icon: "󰤄", destructive: false },
                    { id: "reboot", label: Core.I18n.tr("Mantené presionado para reiniciar", "Hold to reboot"), icon: "󰜉", destructive: true },
                    { id: "poweroff", label: Core.I18n.tr("Mantené presionado para apagar", "Hold to power off"), icon: "󰐥", destructive: true }
                ]

                function revealInput() {
                    if (!inputRevealed) {
                        inputRevealed = true
                    }
                    if (Config.lockHideInputUntilTyping) {
                        hideInputTimer.restart()
                    }
                }

                function startPowerHold(idx) {
                    if (idx < 0 || idx >= powerActions.length) return
                    powerResetAnim.stop()
                    powerFillAnim.stop()
                    if (powerActiveRingIndex !== idx) {
                        powerHoldProgress = 0.0
                    }
                    powerHoldingIndex = idx
                    powerActiveRingIndex = idx
                    powerFillAnim.from = powerHoldProgress
                    powerFillAnim.duration = Math.max(40, Math.round(Config.motionPowerHoldMs * (1.0 - powerHoldProgress)))
                    powerFillAnim.start()
                }

                function cancelPowerHold() {
                    if (powerHoldingIndex === -1 && powerHoldProgress <= 0.0) return
                    powerHoldingIndex = -1
                    powerFillAnim.stop()
                    if (powerHoldProgress > 0.0) {
                        powerResetAnim.from = powerHoldProgress
                        powerResetAnim.duration = Config.reducedMotion ? 70 : 180
                        powerResetAnim.start()
                    } else {
                        powerActiveRingIndex = -1
                    }
                }

                function executePowerAction(actionId) {
                    powerFillAnim.stop()
                    powerResetAnim.stop()
                    powerHoldingIndex = -1
                    powerActiveRingIndex = -1
                    powerHoldProgress = 0.0
                    if (actionId === "suspend") {
                        Quickshell.execDetached(["systemctl", "suspend"])
                    } else if (actionId === "reboot") {
                        Quickshell.execDetached(["systemctl", "reboot"])
                    } else if (actionId === "poweroff") {
                        Quickshell.execDetached(["systemctl", "poweroff"])
                    }
                }

                Component.onCompleted: {
                    Services.ClockService.syncNow()
                    root.lockNow = new Date()
                    entered = true
                    inputRevealed = !Config.lockHideInputUntilTyping
                    Qt.callLater(() => {
                        if (typeof pwInput !== "undefined" && pwInput !== null) {
                            pwInput.forceActiveFocus()
                        }
                    })
                }

                NumberAnimation {
                    id: powerFillAnim
                    target: lockSurface
                    property: "powerHoldProgress"
                    to: 1.0
                    duration: Config.motionPowerHoldMs
                    easing.type: Easing.Linear
                    onFinished: {
                        if (lockSurface.powerHoldingIndex >= 0 && lockSurface.powerHoldProgress >= 0.999) {
                            const act = lockSurface.powerActions[lockSurface.powerHoldingIndex]
                            if (act) lockSurface.executePowerAction(act.id)
                        }
                    }
                }

                NumberAnimation {
                    id: powerResetAnim
                    target: lockSurface
                    property: "powerHoldProgress"
                    to: 0.0
                    duration: 180
                    easing.type: Easing.OutCubic
                    onFinished: {
                        if (lockSurface.powerHoldingIndex === -1) {
                            lockSurface.powerActiveRingIndex = -1
                        }
                    }
                }

                Timer {
                    id: errorBorderTimer
                    interval: 1600
                    repeat: false
                    onTriggered: lockSurface.errorBorderActive = false
                }

                Timer {
                    id: hideInputTimer
                    interval: 8000
                    repeat: false
                    onTriggered: {
                        if (Config.lockHideInputUntilTyping
                                && root.passwordText.length === 0
                                && !root.authenticating
                                && root.errorText === "") {
                            lockSurface.inputRevealed = false
                        }
                    }
                }

                Item {
                    id: keyRoot
                    anchors.fill: parent

                    // Software-safe background (blurred, original wallpaper, or pure OLED #000000)
                    Image {
                        id: bgImg
                        anchors.fill: parent
                        visible: lockSurface.bgSource !== "" && status === Image.Ready
                        source: lockSurface.bgSource
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        cache: false
                    }

                    // Configurable OLED contrast dim veil (disabled in pure OLED mode)
                    Rectangle {
                        anchors.fill: parent
                        visible: Config.lockBgMode !== "oled" && bgImg.visible
                        color: "#000000"
                        opacity: Config.lockDimOpacity
                    }

                    // Click / hover catcher: supports grace-period unlock and keeps keyboard focus on pwInput
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        onPositionChanged: (mouse) => {
                            if (lockSurface._lastMouseX < 0) {
                                lockSurface._lastMouseX = mouse.x
                                lockSurface._lastMouseY = mouse.y
                                return
                            }
                            const dx = mouse.x - lockSurface._lastMouseX
                            const dy = mouse.y - lockSurface._lastMouseY
                            if ((dx * dx + dy * dy) >= 64) {
                                lockSurface._lastMouseX = mouse.x
                                lockSurface._lastMouseY = mouse.y
                                root.tryGraceUnlock()
                            }
                        }
                        onClicked: {
                            if (!root.tryGraceUnlock()) {
                                lockSurface.revealInput()
                                pwInput.forceActiveFocus()
                            }
                        }
                    }

                    // Foreground content with smooth fade-in
                    Item {
                        id: contentFade
                        anchors.fill: parent
                        opacity: lockSurface.entered ? 1.0 : 0.0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Config.animDuration(320)
                                easing.type: Config.animEasingType()
                            }
                        }

                        // Top-right discreet OLED status & keyboard layout badges
                        Row {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 18
                            anchors.rightMargin: 22
                            spacing: 8
                            visible: Config.lockShowStatus || Config.lockShowKeyboardLayout

                            // Keyboard layout badge (ES, US, etc.)
                            Rectangle {
                                visible: Config.lockShowKeyboardLayout && root.keyboardLayoutCode !== ""
                                implicitWidth: kbRow.implicitWidth + 20
                                height: 32
                                radius: 16
                                color: lockSurface.widgetSurfaceColor
                                border.width: 0
                                antialiasing: true

                                RowLayout {
                                    id: kbRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        text: "󰌌"
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 13
                                        font.italic: false
                                        color: Theme.colors.accent
                                    }

                                    Text {
                                        text: root.keyboardLayoutCode
                                        textFormat: Text.PlainText
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }
                                }
                            }

                            // Network + Battery capsule
                            Rectangle {
                                visible: Config.lockShowStatus
                                implicitWidth: Math.min(320, statusRow.implicitWidth + 24)
                                height: 32
                                radius: 16
                                color: lockSurface.widgetSurfaceColor
                                border.width: 0
                                antialiasing: true

                                RowLayout {
                                    id: statusRow
                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width - 20)
                                    spacing: 8

                                    RowLayout {
                                        spacing: 6

                                        Text {
                                            text: Services.NetworkService.icon
                                            font.family: Theme.fonts.icon
                                            font.pixelSize: 13
                                            font.italic: false
                                            color: Services.NetworkService.connected ? Theme.colors.accent : Theme.colors.fgMuted
                                        }

                                        Text {
                                            text: root.networkLabel
                                            textFormat: Text.PlainText
                                            font.family: Theme.fonts.ui
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            font.italic: false
                                            color: Theme.colors.fg
                                            elide: Text.ElideRight
                                            Layout.maximumWidth: 150
                                        }
                                    }

                                    Text {
                                        visible: Services.SystemInfo.isLaptop
                                        text: "·"
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 12
                                        font.italic: false
                                        color: Theme.colors.fgMuted
                                    }

                                    RowLayout {
                                        visible: Services.SystemInfo.isLaptop
                                        spacing: 5

                                        Text {
                                            text: Services.SystemInfo.onBattery ? "󰁹" : "󰂄"
                                            font.family: Theme.fonts.icon
                                            font.pixelSize: 13
                                            font.italic: false
                                            color: Services.SystemInfo.batteryPercent <= 20 && Services.SystemInfo.onBattery
                                                ? Theme.colors.urgent
                                                : Theme.colors.accent
                                        }

                                        Text {
                                            text: Services.SystemInfo.batteryPercent + "%"
                                            font.family: Theme.fonts.ui
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            font.italic: false
                                            color: Services.SystemInfo.batteryPercent <= 20 && Services.SystemInfo.onBattery
                                                ? Theme.colors.urgent
                                                : Theme.colors.fg
                                        }
                                    }
                                }
                            }
                        }

                        // Clock & Date block ("top" or "center")
                        Column {
                            id: clockBlock
                            visible: Config.lockShowClock
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: Config.lockClockPosition === "top"
                                ? Math.max(64, Math.round(parent.height * 0.13))
                                : Math.max(64, Math.round((parent.height - height) / 2 - 64))
                            spacing: 4

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: lockSurface.timeText
                                font.family: Theme.fonts.ui
                                font.italic: false
                                font.pixelSize: Config.lockClockSize
                                font.weight: Font.DemiBold
                                font.letterSpacing: -2
                                color: Theme.colors.fg
                            }

                            Text {
                                visible: Config.lockShowDate
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: lockSurface.dateText
                                font.family: Theme.fonts.ui
                                font.italic: false
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.78)
                            }
                        }

                        // Bottom user identity, OLED password capsule, Caps Lock & reserved feedback row
                        Column {
                            id: authCol
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 56
                            spacing: 10
                            opacity: lockSurface.inputRevealed ? 1.0 : 0.0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Config.animDuration(200)
                                    easing.type: Config.animEasingType()
                                }
                            }

                            // User avatar + greeting/username
                            Row {
                                visible: Config.lockShowGreeting
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 8

                                Rectangle {
                                    width: 38
                                    height: 38
                                    radius: 19
                                    color: Theme.colors.surface
                                    border.width: 0
                                    antialiasing: true

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰀄"
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 16
                                        font.italic: false
                                        color: Theme.colors.accent
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: lockSurface.greetingText
                                    textFormat: Text.PlainText
                                    font.family: Theme.fonts.ui
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: Theme.colors.fg
                                }
                            }

                            // Caps Lock warning pill (only when enabled and active)
                            Rectangle {
                                visible: Config.lockShowCapsLock && root.capsLockOn
                                anchors.horizontalCenter: parent.horizontalCenter
                                implicitWidth: capsRow.implicitWidth + 18
                                height: 26
                                radius: 13
                                color: Qt.rgba(Theme.colors.urgent.r, Theme.colors.urgent.g, Theme.colors.urgent.b, 0.18)
                                border.width: 0
                                antialiasing: true

                                Row {
                                    id: capsRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "󰪛"
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 12
                                        font.italic: false
                                        color: Theme.colors.urgent
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: Core.I18n.tr("Bloq Mayús activado", "Caps Lock is on")
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: Theme.colors.urgent
                                    }
                                }
                            }

                            // Password capsule container (shake target)
                            Item {
                                id: capsuleWrapper
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Config.lockInputWidth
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
                                            lockSurface.revealInput()
                                            lockSurface.errorBorderActive = true
                                            errorBorderTimer.restart()
                                            if (!Config.effectiveReducedMotion) {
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
                                    width: Config.lockInputWidth
                                    height: 46
                                    radius: 23
                                    color: lockSurface.widgetSurfaceColor
                                    border.width: lockSurface.errorBorderActive ? 1.5 : 0
                                    border.color: lockSurface.errorBorderActive ? Theme.colors.urgent : "transparent"
                                    antialiasing: true

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 18
                                        anchors.rightMargin: Config.lockShowSubmitButton ? 7 : 18
                                        spacing: 8

                                        TextInput {
                                            id: pwInput
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            focus: true
                                            echoMode: TextInput.Password
                                            font.family: Theme.fonts.ui
                                            font.pixelSize: 14
                                            font.italic: false
                                            color: Theme.colors.fg
                                            enabled: !root.authenticating
                                            clip: true

                                            cursorDelegate: Rectangle {
                                                width: 2
                                                color: Theme.colors.accent
                                                visible: pwInput.cursorVisible && pwInput.activeFocus && lockSurface.inputRevealed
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

                                            Keys.onPressed: (event) => {
                                                if (event.key === Qt.Key_CapsLock) {
                                                    if (Config.lockShowCapsLock) {
                                                        root.capsLockOn = !root.capsLockOn
                                                        capsRecheckTimer.restart()
                                                    }
                                                    return
                                                }
                                                if (root.tryGraceUnlock()) {
                                                    event.accepted = true
                                                    return
                                                }
                                                if (event.key !== Qt.Key_Escape) {
                                                    lockSurface.revealInput()
                                                }
                                            }

                                            onTextChanged: {
                                                if (root.passwordText !== text) {
                                                    root.passwordText = text
                                                    if (text.length > 0) {
                                                        lockSurface.revealInput()
                                                        hideInputTimer.stop()
                                                        if (root.errorText !== "") root.errorText = ""
                                                        if (lockSurface.errorBorderActive) {
                                                            lockSurface.errorBorderActive = false
                                                            errorBorderTimer.stop()
                                                        }
                                                    } else if (Config.lockHideInputUntilTyping) {
                                                        hideInputTimer.restart()
                                                    }
                                                }
                                            }

                                            onAccepted: root.submitPassword()

                                            Keys.onEscapePressed: (event) => {
                                                root.passwordText = ""
                                                root.errorText = ""
                                                lockSurface.errorBorderActive = false
                                                errorBorderTimer.stop()
                                                if (Config.lockHideInputUntilTyping) {
                                                    lockSurface.inputRevealed = false
                                                }
                                                pwInput.forceActiveFocus()
                                                event.accepted = true
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: pwInput.text.length === 0
                                                text: Core.I18n.tr("Contraseña...", "Password...")
                                                font.family: Theme.fonts.ui
                                                font.pixelSize: 14
                                                font.italic: false
                                                color: Theme.weekdayMuted
                                            }
                                        }

                                        // Submit circle button (32x32, radius 16, no border)
                                        Rectangle {
                                            id: submitBtn
                                            visible: Config.lockShowSubmitButton
                                            Layout.preferredWidth: 32
                                            Layout.preferredHeight: 32
                                            Layout.alignment: Qt.AlignVCenter
                                            radius: 16
                                            border.width: 0
                                            antialiasing: true
                                            readonly property bool hasInput: pwInput.text.length > 0
                                            color: hasInput ? Theme.colors.accent : Theme.colors.surfaceHover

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
                                                anchors.horizontalCenterOffset: 0.5
                                                text: "󰅂"
                                                font.family: Theme.iconFontFamily
                                                font.pixelSize: 15
                                                font.italic: false
                                                color: submitBtn.hasInput ? Theme.colors.accentFg : Theme.weekdayMuted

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
                                width: Config.lockInputWidth
                                height: 20

                                Text {
                                    anchors.centerIn: parent
                                    visible: root.authenticating || root.errorText !== ""
                                    text: root.authenticating ? Core.I18n.tr("Verificando...", "Verifying...") : root.errorText
                                    font.family: Theme.fonts.ui
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: root.authenticating ? Theme.colors.fgMuted : Theme.colors.urgent
                                }
                            }
                        }

                        // Bottom-left discreet mini media player (only when active player has track, zero cached images)
                        Rectangle {
                            id: miniMediaCard
                            visible: Config.lockShowMedia
                                && Services.MediaService.hasActivePlayer
                                && Services.MediaService.title !== ""
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 24
                            anchors.bottomMargin: 24
                            width: Math.min(310, Math.max(210, mediaRow.implicitWidth + 24))
                            height: 52
                            radius: 18
                            color: lockSurface.widgetSurfaceColor
                            border.width: 0
                            antialiasing: true

                            RowLayout {
                                id: mediaRow
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    radius: 15
                                    color: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.16)
                                    border.width: 0
                                    antialiasing: true

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰎈"
                                        font.family: Theme.fonts.icon
                                        font.pixelSize: 14
                                        font.italic: false
                                        color: Theme.colors.accent
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: Services.MediaService.title
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: Services.MediaService.artist !== ""
                                        text: Services.MediaService.artist
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font.family: Theme.fonts.ui
                                        font.pixelSize: 11
                                        font.italic: false
                                        color: Theme.colors.fgMuted
                                    }
                                }

                                Row {
                                    spacing: 4

                                    // Previous
                                    Rectangle {
                                        width: 28
                                        height: 28
                                        radius: 14
                                        color: prevMouse.containsMouse ? Theme.colors.surfaceHover : "transparent"
                                        border.width: 0
                                        antialiasing: true

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒮"
                                            font.family: Theme.fonts.icon
                                            font.pixelSize: 14
                                            font.italic: false
                                            color: Services.MediaService.canGoPrevious ? Theme.colors.fg : Theme.colors.fgMuted
                                        }

                                        MouseArea {
                                            id: prevMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Services.MediaService.previous()
                                                pwInput.forceActiveFocus()
                                            }
                                        }
                                    }

                                    // Play / Pause
                                    Rectangle {
                                        width: 30
                                        height: 30
                                        radius: 15
                                        color: playMouse.containsMouse ? Theme.colors.surfaceHover : Theme.colors.surface
                                        border.width: 0
                                        antialiasing: true

                                        Text {
                                            anchors.centerIn: parent
                                            text: Services.MediaService.isPlaying ? "󰏤" : "󰐊"
                                            font.family: Theme.fonts.icon
                                            font.pixelSize: 15
                                            font.italic: false
                                            color: Theme.colors.accent
                                        }

                                        MouseArea {
                                            id: playMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Services.MediaService.togglePlayPause()
                                                pwInput.forceActiveFocus()
                                            }
                                        }
                                    }

                                    // Next
                                    Rectangle {
                                        width: 28
                                        height: 28
                                        radius: 14
                                        color: nextMouse.containsMouse ? Theme.colors.surfaceHover : "transparent"
                                        border.width: 0
                                        antialiasing: true

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒭"
                                            font.family: Theme.fonts.icon
                                            font.pixelSize: 14
                                            font.italic: false
                                            color: Services.MediaService.canGoNext ? Theme.colors.fg : Theme.colors.fgMuted
                                        }

                                        MouseArea {
                                            id: nextMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Services.MediaService.next()
                                                pwInput.forceActiveFocus()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Bottom-right quick power buttons with 900ms radial hold-to-confirm
                        Column {
                            visible: Config.lockShowPowerButtons
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.rightMargin: 24
                            anchors.bottomMargin: 24
                            spacing: 8

                            // Discreet hold instruction hint above buttons
                            Rectangle {
                                anchors.right: parent.right
                                visible: lockSurface.powerHoverLabel !== ""
                                implicitWidth: powerHintText.implicitWidth + 18
                                height: 24
                                radius: 12
                                color: lockSurface.widgetSurfaceColor
                                border.width: 0
                                antialiasing: true

                                Text {
                                    id: powerHintText
                                    anchors.centerIn: parent
                                    text: lockSurface.powerHoverLabel
                                    font.family: Theme.fonts.ui
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: Theme.colors.fgMuted
                                }
                            }

                            Row {
                                anchors.right: parent.right
                                spacing: 10

                                Repeater {
                                    model: lockSurface.powerActions

                                    Item {
                                        id: pBtnWrap
                                        required property var modelData
                                        required property int index

                                        readonly property bool isRingActive: lockSurface.powerActiveRingIndex === index && lockSurface.powerHoldProgress > 0.001
                                        readonly property color ringColor: modelData.destructive ? Theme.colors.urgent : Theme.colors.accent

                                        width: 44
                                        height: 44

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 40
                                            height: 40
                                            radius: 20
                                            border.width: 0
                                            antialiasing: true
                                            color: pBtnMouse.containsMouse || pBtnWrap.isRingActive
                                                ? Theme.colors.surfaceHover
                                                : lockSurface.widgetSurfaceColor

                                            Behavior on color {
                                                enabled: !Config.reducedMotion
                                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: pBtnWrap.modelData.icon
                                                font.family: Theme.fonts.icon
                                                font.pixelSize: 16
                                                font.italic: false
                                                color: pBtnWrap.isRingActive || pBtnMouse.containsMouse
                                                    ? pBtnWrap.ringColor
                                                    : Theme.colors.fgMuted
                                            }
                                        }

                                        // Software-safe radial hold progress arc (paints ONLY while actively holding)
                                        Canvas {
                                            id: holdArcCanvas
                                            anchors.fill: parent
                                            visible: pBtnWrap.isRingActive
                                            antialiasing: true

                                            readonly property real prog: pBtnWrap.isRingActive ? lockSurface.powerHoldProgress : 0.0
                                            onProgChanged: if (visible) requestPaint()
                                            onVisibleChanged: if (visible) requestPaint()

                                            onPaint: {
                                                const ctx = getContext("2d")
                                                ctx.clearRect(0, 0, width, height)
                                                if (prog <= 0.001) return
                                                const cx = width / 2.0
                                                const cy = height / 2.0
                                                const r = (Math.min(width, height) / 2.0) - 2.0
                                                const startA = -Math.PI / 2.0
                                                const endA = startA + Math.PI * 2.0 * Math.min(1.0, prog)
                                                ctx.beginPath()
                                                ctx.arc(cx, cy, r, startA, endA, false)
                                                ctx.lineWidth = 2.4
                                                ctx.lineCap = "round"
                                                ctx.strokeStyle = pBtnWrap.ringColor
                                                ctx.stroke()
                                            }
                                        }

                                        MouseArea {
                                            id: pBtnMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: lockSurface.powerHoverLabel = pBtnWrap.modelData.label
                                            onExited: {
                                                if (lockSurface.powerHoldingIndex === pBtnWrap.index) {
                                                    lockSurface.cancelPowerHold()
                                                }
                                                if (lockSurface.powerHoverLabel === pBtnWrap.modelData.label) {
                                                    lockSurface.powerHoverLabel = ""
                                                }
                                            }
                                            onPressed: lockSurface.startPowerHold(pBtnWrap.index)
                                            onReleased: {
                                                lockSurface.cancelPowerHold()
                                                pwInput.forceActiveFocus()
                                            }
                                            onCanceled: {
                                                lockSurface.cancelPowerHold()
                                                pwInput.forceActiveFocus()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
