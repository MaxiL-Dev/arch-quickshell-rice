import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services

Item {
    id: root

    readonly property var media: Services.MediaService
    property bool draggingSeek: false
    property real dragRatio: 0.0
    readonly property bool hasArt: media.hasActivePlayer && media.artUrl !== ""
    readonly property bool keepLoaded: root.enabled || root.visible

    onKeepLoadedChanged: coverCanvas.syncCover()

    function launchSpotify() {
        Quickshell.execDetached([
            "sh", "-c",
            "if command -v spotify >/dev/null 2>&1; then exec spotify; "
            + "elif command -v spotify-launcher >/dev/null 2>&1; then exec spotify-launcher; "
            + "elif command -v flatpak >/dev/null 2>&1 && flatpak info com.spotify.Client >/dev/null 2>&1; then exec flatpak run com.spotify.Client; "
            + "else exec xdg-open 'https://open.spotify.com'; fi"
        ])
        Core.ShellState.close()
    }

    onHasArtChanged: coverCanvas.syncCover()
    Connections {
        target: Services.MediaService
        function onArtUrlChanged() { coverCanvas.syncCover() }
    }

    // Absorb left-clicks on empty card background; right-clicks pass to TapHandler
    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
    }

    // Outer OLED black frame margin (10px) around inner content
    Item {
        id: innerCard
        anchors.fill: parent
        anchors.margins: 10
        clip: true

        // Software-safe zero-cost blurred ambient background (only when active player has cover art)
        Image {
            id: ambientImg
            anchors.fill: parent
            visible: root.media.hasActivePlayer && root.hasArt && status === Image.Ready
            source: (root.keepLoaded && root.hasArt) ? root.media.artUrl : ""
            sourceSize.width: 24
            sourceSize.height: 24
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            cache: false
        }

        // Dark contrast veil over blurred art
        Rectangle {
            anchors.fill: parent
            visible: ambientImg.visible
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.60) }
                GradientStop { position: 1.0; color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.76) }
            }
        }

        // Software-safe 4-corner rounding mask for ambient image (leaves interior untouched)
        Canvas {
            id: cardMask
            anchors.fill: parent
            z: 20
            visible: ambientImg.visible
            antialiasing: true

            Component.onCompleted: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                if (width <= 0 || height <= 0) return

                const r = 18
                ctx.fillStyle = "#000000"

                // Top-left corner
                ctx.beginPath()
                ctx.moveTo(0, 0)
                ctx.lineTo(r, 0)
                ctx.arcTo(0, 0, 0, r, r)
                ctx.closePath()
                ctx.fill()

                // Top-right corner
                ctx.beginPath()
                ctx.moveTo(width, 0)
                ctx.lineTo(width, r)
                ctx.arcTo(width, 0, width - r, 0, r)
                ctx.closePath()
                ctx.fill()

                // Bottom-right corner
                ctx.beginPath()
                ctx.moveTo(width, height)
                ctx.lineTo(width - r, height)
                ctx.arcTo(width, height, width, height - r, r)
                ctx.closePath()
                ctx.fill()

                // Bottom-left corner
                ctx.beginPath()
                ctx.moveTo(0, height)
                ctx.lineTo(0, height - r)
                ctx.arcTo(0, height, r, height, r)
                ctx.closePath()
                ctx.fill()
            }
        }

        // Empty state when no MPRIS player is active (pure #000000 OLED, no nested card)
        Item {
            id: emptyState
            anchors.fill: parent
            visible: !root.media.hasActivePlayer

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.max(0, parent.width - 28)
                spacing: 10

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 48
                    radius: 24
                    color: spotifyBtnMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                    scale: spotifyBtnMouse.containsMouse ? 1.08 : 1.0

                    Behavior on color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    Behavior on scale {
                        enabled: !Config.reducedMotion
                        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰓇"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 22
                        color: Theme.accent
                    }

                    MouseArea {
                        id: spotifyBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.launchSpotify()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: Core.I18n.tr("Sin reproducción activa", "No active playback")
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.fg
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    text: Core.I18n.tr("Tocá el ícono para abrir Spotify o reproducí un video", "Click the icon to open Spotify or play a video")
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.fgMuted
                }
            }

            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: Core.ShellState.collapse("left")
            }
        }

        // Active MPRIS player layout
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 12
            anchors.bottomMargin: 14
            visible: root.media.hasActivePlayer
            spacing: 14

            // Left column: 116x116 rounded cover / thumbnail (radius: 12, transparent corners via Canvas clip)
            Item {
                Layout.preferredWidth: 116
                Layout.preferredHeight: 116
                Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft

                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: Theme.surface
                    visible: coverSource.status !== Image.Ready || !coverCanvas.artDrawn

                    Text {
                        anchors.centerIn: parent
                        text: "󰎈"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 30
                        color: Theme.weekdayMuted
                    }
                }

                Image {
                    id: coverSource
                    visible: false
                    source: (root.keepLoaded && root.hasArt) ? root.media.artUrl : ""
                    sourceSize: Qt.size(160, 160)
                    asynchronous: true
                    cache: false
                    onStatusChanged: coverCanvas.syncCover()
                    onSourceChanged: coverCanvas.syncCover()
                }

                Canvas {
                    id: coverCanvas
                    anchors.fill: parent
                    antialiasing: true
                    property bool artDrawn: false
                    property string _loadedArtUrl: ""
                    visible: root.hasArt && coverSource.status === Image.Ready

                    function syncCover() {
                        const targetUrl = (root.keepLoaded && root.hasArt) ? root.media.artUrl : ""
                        if (_loadedArtUrl !== "" && _loadedArtUrl !== targetUrl) {
                            unloadImage(_loadedArtUrl)
                            _loadedArtUrl = ""
                        }
                        if (targetUrl === "") {
                            artDrawn = false
                            requestPaint()
                            return
                        }
                        if (isImageLoaded(targetUrl)) {
                            _loadedArtUrl = targetUrl
                            requestPaint()
                        } else {
                            artDrawn = false
                            _loadedArtUrl = targetUrl
                            loadImage(targetUrl)
                        }
                    }

                    Component.onDestruction: {
                        if (_loadedArtUrl !== "") {
                            unloadImage(_loadedArtUrl)
                            _loadedArtUrl = ""
                        }
                    }

                    Component.onCompleted: syncCover()
                    onImageLoaded: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onVisibleChanged: if (visible) requestPaint()

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        if (!root.hasArt || width <= 0 || height <= 0 || !isImageLoaded(root.media.artUrl)) {
                            artDrawn = false
                            return
                        }

                        const r = 12
                        ctx.save()
                        ctx.beginPath()
                        ctx.moveTo(r, 0)
                        ctx.lineTo(width - r, 0)
                        ctx.arcTo(width, 0, width, r, r)
                        ctx.lineTo(width, height - r)
                        ctx.arcTo(width, height, width - r, height, r)
                        ctx.lineTo(r, height)
                        ctx.arcTo(0, height, 0, height - r, r)
                        ctx.lineTo(0, r)
                        ctx.arcTo(0, 0, r, 0, r)
                        ctx.closePath()
                        ctx.clip()

                        if (coverSource.status === Image.Ready && coverSource.implicitWidth > 0 && coverSource.implicitHeight > 0) {
                            const iw = coverSource.implicitWidth
                            const ih = coverSource.implicitHeight
                            const side = Math.min(iw, ih)
                            const sx = (iw - side) / 2
                            const sy = (ih - side) / 2
                            ctx.drawImage(root.media.artUrl, sx, sy, side, side, 0, 0, width, height)
                        } else {
                            ctx.drawImage(root.media.artUrl, 0, 0, width, height)
                        }
                        ctx.restore()
                        artDrawn = true
                    }
                }
            }

            // Right column: metadata + progress + transport controls
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6

                // Metadata block
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: root.media.title
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        font.family: Theme.fonts.ui
                        font.italic: false
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.media.artist
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        font.family: Theme.fonts.ui
                        font.italic: false
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.84)
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.media.album
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        font.family: Theme.fonts.ui
                        font.italic: false
                        font.pixelSize: 11
                        color: Theme.fgMuted
                    }

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: sourceTxt.implicitHeight

                        Text {
                            id: sourceTxt
                            anchors.left: parent.left
                            anchors.right: parent.right
                            text: root.media.playersCount > 1
                                ? (root.media.sourceLabel + " · " + (root.media.activePlayerIndex + 1) + "/" + root.media.playersCount)
                                : root.media.sourceLabel
                            maximumLineCount: 1
                            elide: Text.ElideRight
                            font.family: Theme.fonts.ui
                            font.italic: false
                            font.pixelSize: 11
                            color: sourceMouse.containsMouse && root.media.playersCount > 1 ? Theme.fg : Theme.fgMuted
                        }

                        MouseArea {
                            id: sourceMouse
                            anchors.fill: parent
                            anchors.margins: -3
                            hoverEnabled: true
                            enabled: root.media.playersCount > 1
                            acceptedButtons: Qt.LeftButton
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.media.cyclePlayer()
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                // Progress bar + timestamps (or "En vivo" for streams with length <= 0)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Rectangle {
                        id: progressTrack
                        Layout.fillWidth: true
                        visible: root.media.length > 0
                        implicitHeight: 4
                        radius: 2
                        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.18)

                        readonly property real shownRatio: root.draggingSeek
                            ? root.dragRatio
                            : root.media.progress

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.max(0, Math.min(parent.width, parent.width * progressTrack.shownRatio))
                            radius: 2
                            color: Theme.accent
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            enabled: root.media.canSeek
                            acceptedButtons: Qt.LeftButton
                            cursorShape: root.media.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

                            onPressed: (m) => {
                                root.draggingSeek = true
                                root.dragRatio = Math.max(0.0, Math.min(1.0, m.x / Math.max(1, progressTrack.width)))
                            }
                            onPositionChanged: (m) => {
                                if (pressed) {
                                    root.dragRatio = Math.max(0.0, Math.min(1.0, m.x / Math.max(1, progressTrack.width)))
                                }
                            }
                            onReleased: {
                                root.draggingSeek = false
                                root.media.seekToRatio(root.dragRatio)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.media.length > 0

                        Text {
                            text: root.media.formatTime(
                                root.draggingSeek
                                    ? root.dragRatio * root.media.length
                                    : root.media.position
                            )
                            font.family: Theme.fonts.ui
                            font.italic: false
                            font.pixelSize: 11
                            color: Theme.fgMuted
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.media.formatTime(root.media.length)
                            font.family: Theme.fonts.ui
                            font.italic: false
                            font.pixelSize: 11
                            color: Theme.fgMuted
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.media.length <= 0
                        spacing: 6

                        Rectangle {
                            Layout.preferredWidth: 6
                            Layout.preferredHeight: 6
                            radius: 3
                            color: Theme.accent
                        }

                        Text {
                            text: Core.I18n.tr("En vivo", "Live")
                            font.family: Theme.fonts.ui
                            font.italic: false
                            font.pixelSize: 11
                            color: Theme.fgMuted
                        }
                    }
                }

                // Transport controls centered horizontally under right column
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 18

                    Item { Layout.fillWidth: true }

                    Item {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        opacity: root.media.canGoPrevious ? 1.0 : 0.4
                        scale: prevMouse.containsMouse && root.media.canGoPrevious ? 1.1 : 1.0

                        Behavior on scale {
                            enabled: !Config.reducedMotion
                            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰒮"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 16
                            color: Theme.fg
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: root.media.canGoPrevious
                            acceptedButtons: Qt.LeftButton
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.media.previous()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 19
                        color: playMouse.containsMouse
                            ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.22)
                            : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
                        opacity: (root.media.canTogglePlaying || root.media.canPlay || root.media.canPause) ? 1.0 : 0.45

                        Behavior on color {
                            enabled: !Config.reducedMotion
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: root.media.isPlaying ? "󰏤" : "󰐊"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 18
                            color: Theme.fg
                        }

                        MouseArea {
                            id: playMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: root.media.canTogglePlaying || root.media.canPlay || root.media.canPause
                            acceptedButtons: Qt.LeftButton
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.media.togglePlayPause()
                        }
                    }

                    Item {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        opacity: root.media.canGoNext ? 1.0 : 0.4
                        scale: nextMouse.containsMouse && root.media.canGoNext ? 1.1 : 1.0

                        Behavior on scale {
                            enabled: !Config.reducedMotion
                            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰒭"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 16
                            color: Theme.fg
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: root.media.canGoNext
                            acceptedButtons: Qt.LeftButton
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.media.next()
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}
