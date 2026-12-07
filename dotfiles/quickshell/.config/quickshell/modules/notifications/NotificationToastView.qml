import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.core as Core
import qs.services as Services

Item {
    id: root

    readonly property var notifSvc: Services.NotificationService
    property var _displayToast: null
    readonly property var toast: notifSvc.activeToast ? notifSvc.activeToast : _displayToast
    property real timeRatio: 1.0

    readonly property string rawImage: toast && toast.image ? toast.image : ""
    readonly property string rawAppIcon: toast && toast.appIcon ? toast.appIcon : ""
    readonly property string resolvedIcon: {
        if (!Config.notifShowIcons) return ""
        const candidate = rawImage !== "" ? rawImage : rawAppIcon
        if (candidate === "") return ""
        if (candidate.startsWith("/") || candidate.startsWith("file://") || candidate.startsWith("image://")) {
            return candidate
        }
        return Quickshell.hasThemeIcon(candidate) ? Quickshell.iconPath(candidate, "") : ""
    }
    readonly property bool isBitmapFile: resolvedIcon !== "" && (resolvedIcon.startsWith("/") || resolvedIcon.startsWith("file://"))
    readonly property bool keepLoaded: (root.enabled || root.visible) && Config.notifShowIcons
    readonly property string appLabel: toast && toast.appName ? toast.appName : "Sistema"
    readonly property string rawBody: toast && toast.body ? toast.body : ""
    readonly property string bodyDisplayText: Config.notifHidePreview ? "Contenido oculto" : rawBody
    readonly property string initialChar: {
        const trimmed = appLabel.trim()
        return trimmed.length > 0 ? trimmed.charAt(0).toUpperCase() : "N"
    }

    readonly property int desiredHeight: Math.max(
        68,
        Math.ceil(contentRow.implicitHeight) + (Config.notifShowProgressBar ? 28 : 24)
    )

    function _restartProgressAnim() {
        progressAnim.stop()
        if (!notifSvc.hasToast || !Config.notifShowProgressBar) {
            timeRatio = 1.0
            return
        }
        const total = Math.max(100, notifSvc.toastTotalMs)
        const rem = notifSvc.toastPaused
            ? Math.max(50, notifSvc.toastRemainingMs)
            : total
        const startRatio = Math.max(0.0, Math.min(1.0, rem / total))
        timeRatio = startRatio
        progressAnim.from = startRatio
        progressAnim.to = 0.0
        progressAnim.duration = rem
        progressAnim.start()
        if (notifSvc.toastPaused) {
            progressAnim.pause()
        }
    }

    NumberAnimation {
        id: progressAnim
        target: root
        property: "timeRatio"
        from: 1.0
        to: 0.0
        duration: 5000
    }

    Component.onCompleted: {
        if (notifSvc.activeToast) {
            _displayToast = notifSvc.activeToast
            _restartProgressAnim()
        }
    }

    Connections {
        target: root.notifSvc
        function onActiveToastChanged() {
            if (root.notifSvc.activeToast) {
                root._displayToast = root.notifSvc.activeToast
                if (!progressAnim.running && Config.notifShowProgressBar) {
                    root._restartProgressAnim()
                }
            } else {
                progressAnim.stop()
            }
        }
        function onToastRevisionChanged() {
            root._restartProgressAnim()
        }
        function onToastPausedChanged() {
            if (!progressAnim.running) return
            if (root.notifSvc.toastPaused) {
                progressAnim.pause()
            } else {
                progressAnim.resume()
            }
        }
    }

    Connections {
        target: Config
        function onNotifShowProgressBarChanged() {
            if (root.notifSvc.hasToast) {
                root._restartProgressAnim()
            } else {
                progressAnim.stop()
            }
        }
    }

    onVisibleChanged: {
        if (!visible && !notifSvc.activeToast) {
            _displayToast = null
            progressAnim.stop()
        }
    }

    onEnabledChanged: {
        if (!enabled) {
            notifSvc.toastHovered = false
            progressAnim.stop()
        } else if (notifSvc.hasToast && Config.notifShowProgressBar && !progressAnim.running) {
            _restartProgressAnim()
        }
    }

    onKeepLoadedChanged: avatarCanvas.syncImage()

    onResolvedIconChanged: {
        avatarCanvas.syncImage()
    }

    MouseArea {
        id: toastMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: root.enabled
        cursorShape: Config.notifClickToDismiss ? Qt.PointingHandCursor : Qt.ArrowCursor
        onContainsMouseChanged: {
            if (root.enabled) {
                root.notifSvc.toastHovered = containsMouse
            }
        }
        onClicked: {
            if (!Config.notifClickToDismiss) return
            const invoked = root.notifSvc.invokeDefaultToastAction()
            if (invoked) {
                Core.ShellState.closeIf("toast")
            } else {
                Core.ShellState.open("controlCenter")
            }
        }
    }

    TapHandler {
        enabled: root.enabled
        acceptedButtons: Qt.RightButton
        onTapped: {
            root.notifSvc.dismissToast()
            Core.ShellState.closeIf("toast")
        }
    }

    RowLayout {
        id: contentRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Config.notifShowProgressBar ? -2 : 0
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 12

        // Left circular avatar (38x38, no ring/border)
        Rectangle {
            visible: Config.notifShowIcons
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            Layout.alignment: Qt.AlignVCenter
            radius: 19
            color: Theme.colors.surface
            border.width: 0
            clip: true

            Image {
                id: bitmapProbe
                visible: false
                source: (root.keepLoaded && root.isBitmapFile) ? root.resolvedIcon : ""
                sourceSize: Qt.size(48, 48)
                asynchronous: true
                cache: false
                onStatusChanged: {
                    if (status === Image.Ready) {
                        avatarCanvas.syncImage()
                    }
                }
            }

            // Software-safe circular image clip via Canvas
            Canvas {
                id: avatarCanvas
                anchors.fill: parent
                antialiasing: true
                property string _loadedIconUrl: ""
                property bool iconDrawn: false
                readonly property bool imageReady: root.keepLoaded && root.isBitmapFile && (iconDrawn || isImageLoaded(root.resolvedIcon))
                visible: imageReady

                function syncImage() {
                    const targetUrl = (root.keepLoaded && root.isBitmapFile) ? root.resolvedIcon : ""
                    if (_loadedIconUrl !== "" && _loadedIconUrl !== targetUrl) {
                        unloadImage(_loadedIconUrl)
                        _loadedIconUrl = ""
                    }
                    if (targetUrl === "") {
                        iconDrawn = false
                        requestPaint()
                        return
                    }
                    if (isImageLoaded(targetUrl)) {
                        _loadedIconUrl = targetUrl
                        requestPaint()
                    } else {
                        iconDrawn = false
                        _loadedIconUrl = targetUrl
                        loadImage(targetUrl)
                    }
                }

                Component.onDestruction: {
                    if (_loadedIconUrl !== "") {
                        unloadImage(_loadedIconUrl)
                        _loadedIconUrl = ""
                    }
                }

                onImageLoaded: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    if (!root.keepLoaded || !root.isBitmapFile || !isImageLoaded(root.resolvedIcon)) {
                        iconDrawn = false
                        return
                    }

                    const r = width / 2
                    ctx.save()
                    ctx.beginPath()
                    ctx.arc(r, r, r, 0, Math.PI * 2)
                    ctx.closePath()
                    ctx.clip()

                    const iw = bitmapProbe.implicitWidth > 0 ? bitmapProbe.implicitWidth : width
                    const ih = bitmapProbe.implicitHeight > 0 ? bitmapProbe.implicitHeight : height
                    const scale = Math.max(width / iw, height / ih)
                    const dw = iw * scale
                    const dh = ih * scale
                    ctx.drawImage(root.resolvedIcon, (width - dw) / 2, (height - dh) / 2, dw, dh)
                    ctx.restore()
                    iconDrawn = true
                }
            }

            IconImage {
                id: themeIconImg
                anchors.centerIn: parent
                implicitSize: 22
                width: 22
                height: 22
                asynchronous: true
                backer.cache: false
                visible: Config.notifShowIcons && !root.isBitmapFile && root.resolvedIcon !== "" && status === Image.Ready
                source: (Config.notifShowIcons && !root.isBitmapFile) ? root.resolvedIcon : ""
            }

            Text {
                anchors.centerIn: parent
                visible: !avatarCanvas.visible && !themeIconImg.visible
                text: root.initialChar
                font.family: Theme.fonts.ui
                font.pixelSize: 14
                font.weight: Font.Bold
                font.italic: false
                color: (root.toast && root.toast.isCritical) ? Theme.colors.urgent : Theme.colors.accent
            }
        }

        // Right text block (UI sans-serif, clean, no timestamp or close button)
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: root.appLabel
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: Theme.fonts.ui
                font.pixelSize: 11
                font.weight: Font.Medium
                font.italic: false
                color: (root.toast && root.toast.isCritical) ? Theme.colors.urgent : Theme.colors.fgMuted
            }

            Text {
                Layout.fillWidth: true
                text: root.toast && root.toast.summary ? root.toast.summary : ""
                visible: text.length > 0
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: Theme.fonts.ui
                font.pixelSize: 13
                font.weight: Font.DemiBold
                font.italic: false
                color: Theme.colors.fg
            }

            Text {
                Layout.fillWidth: true
                text: root.bodyDisplayText
                visible: Config.notifHidePreview || root.rawBody.length > 0
                textFormat: Text.PlainText
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                elide: Text.ElideRight
                maximumLineCount: Config.notifMaxBodyLines
                font.family: Theme.fonts.ui
                font.pixelSize: 11
                font.weight: Font.Normal
                font.italic: false
                color: Theme.colors.fgMuted
            }
        }
    }

    // Optional bottom remaining-time progress bar
    Rectangle {
        visible: Config.notifShowProgressBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.bottomMargin: 5
        height: 2
        radius: 1
        color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(0, Math.round(parent.width * Math.max(0.0, Math.min(1.0, root.timeRatio))))
            radius: 1
            color: (root.toast && root.toast.isCritical) ? Theme.colors.urgent : Theme.colors.accent
        }
    }
}
