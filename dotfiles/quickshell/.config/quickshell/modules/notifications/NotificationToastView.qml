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

    readonly property string rawImage: toast && toast.image ? toast.image : ""
    readonly property string rawAppIcon: toast && toast.appIcon ? toast.appIcon : ""
    readonly property string resolvedIcon: {
        const candidate = rawImage !== "" ? rawImage : rawAppIcon
        if (candidate === "") return ""
        if (candidate.startsWith("/") || candidate.startsWith("file://") || candidate.startsWith("image://")) {
            return candidate
        }
        return Quickshell.hasThemeIcon(candidate) ? Quickshell.iconPath(candidate, "") : ""
    }
    readonly property bool isBitmapFile: resolvedIcon !== "" && (resolvedIcon.startsWith("/") || resolvedIcon.startsWith("file://"))
    readonly property string appLabel: toast && toast.appName ? toast.appName : "Sistema"
    readonly property string initialChar: {
        const trimmed = appLabel.trim()
        return trimmed.length > 0 ? trimmed.charAt(0).toUpperCase() : "N"
    }

    Component.onCompleted: {
        if (notifSvc.activeToast) {
            _displayToast = notifSvc.activeToast
        }
    }

    Connections {
        target: root.notifSvc
        function onActiveToastChanged() {
            if (root.notifSvc.activeToast) {
                root._displayToast = root.notifSvc.activeToast
            }
        }
    }

    onVisibleChanged: {
        if (!visible && !notifSvc.activeToast) {
            _displayToast = null
        }
    }

    onEnabledChanged: {
        if (!enabled) {
            notifSvc.toastHovered = false
        }
    }

    onResolvedIconChanged: {
        if (isBitmapFile) {
            avatarCanvas.syncImage()
        } else {
            avatarCanvas.requestPaint()
        }
    }

    MouseArea {
        id: toastMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: {
            if (root.enabled) {
                root.notifSvc.toastHovered = containsMouse
            }
        }
        onClicked: {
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
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 12

        // Left circular avatar (38x38, no ring/border)
        Rectangle {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            Layout.alignment: Qt.AlignVCenter
            radius: 19
            color: Theme.surface
            border.width: 0
            clip: true

            Image {
                id: bitmapProbe
                visible: false
                source: root.isBitmapFile ? root.resolvedIcon : ""
                sourceSize: Qt.size(76, 76)
                asynchronous: true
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
                readonly property bool imageReady: root.isBitmapFile && isImageLoaded(root.resolvedIcon)
                visible: imageReady

                function syncImage() {
                    if (!root.isBitmapFile) {
                        requestPaint()
                        return
                    }
                    if (isImageLoaded(root.resolvedIcon)) {
                        requestPaint()
                    } else {
                        loadImage(root.resolvedIcon)
                    }
                }

                onImageLoaded: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    if (!root.isBitmapFile || !isImageLoaded(root.resolvedIcon)) return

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
                }
            }

            IconImage {
                id: themeIconImg
                anchors.centerIn: parent
                implicitSize: 22
                visible: !root.isBitmapFile && root.resolvedIcon !== "" && status === Image.Ready
                source: !root.isBitmapFile ? root.resolvedIcon : ""
            }

            Text {
                anchors.centerIn: parent
                visible: !avatarCanvas.visible && !themeIconImg.visible
                text: root.initialChar
                font.family: Theme.fonts.ui
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.accent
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
                color: Theme.fgMuted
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
                color: Theme.fg
            }

            Text {
                Layout.fillWidth: true
                text: root.toast && root.toast.body ? root.toast.body : ""
                visible: text.length > 0
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: Theme.fonts.ui
                font.pixelSize: 11
                font.weight: Font.Normal
                color: Theme.fgMuted
            }
        }
    }
}
