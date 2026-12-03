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

    function launchYoutube() {
        Quickshell.execDetached(["xdg-open", "https://www.youtube.com"])
        Core.ShellState.close()
    }

    onHasArtChanged: coverCanvas.syncCover()
    Connections {
        target: Services.MediaService
        function onArtUrlChanged() { coverCanvas.syncCover() }
    }

    // Outer OLED black frame margin (10px) around inner card
    Item {
        id: innerCard
        anchors.fill: parent
        anchors.margins: 10
        clip: true

        // Solid rounded card surface (used in empty state and as fallback when art is absent)
        Rectangle {
            anchors.fill: parent
            radius: 18
            color: root.media.hasActivePlayer ? "#151514" : "#161514"
            visible: !root.media.hasActivePlayer || !root.hasArt || ambientImg.status !== Image.Ready
        }

        // Software-safe zero-cost blurred ambient background (tiny 24x24 scaled with smooth filtering)
        Image {
            id: ambientImg
            anchors.fill: parent
            visible: root.media.hasActivePlayer && root.hasArt && status === Image.Ready
            source: root.hasArt ? root.media.artUrl : ""
            sourceSize.width: 24
            sourceSize.height: 24
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            cache: true
        }

        // Dark contrast veil over blurred art
        Rectangle {
            anchors.fill: parent
            visible: ambientImg.visible
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0.043, 0.055, 0.055, 0.58) }
                GradientStop { position: 1.0; color: Qt.rgba(0.043, 0.055, 0.055, 0.72) }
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

        // Empty state when no MPRIS player is active
        Item {
            id: emptyState
            anchors.fill: parent
            visible: !root.media.hasActivePlayer

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.max(0, parent.width - 28)
                spacing: 14

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 18
                        color: "#242321"

                        Text {
                            anchors.centerIn: parent
                            text: "󰎈"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 16
                            color: Theme.colors.accent !== "" ? Theme.colors.accent : "#9C968B"
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: "Sin reproducción activa"
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: "#EAE3D2"
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        text: "Abrí Spotify o YouTube para controlar tu media"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: "#8E887E"
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: spotifyRow.implicitWidth + 32
                        Layout.preferredHeight: 36
                        radius: 18
                        color: spotifyMouse.containsMouse ? "#302F2C" : "#242321"

                        Behavior on color {
                            enabled: !Config.reducedMotion
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        Row {
                            id: spotifyRow
                            anchors.centerIn: parent
                            spacing: 7

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰓇"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 15
                                color: "#1DB954"
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Spotify"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: "#EAE3D2"
                            }
                        }

                        MouseArea {
                            id: spotifyMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.launchSpotify()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: youtubeRow.implicitWidth + 32
                        Layout.preferredHeight: 36
                        radius: 18
                        color: youtubeMouse.containsMouse ? "#302F2C" : "#242321"

                        Behavior on color {
                            enabled: !Config.reducedMotion
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        Row {
                            id: youtubeRow
                            anchors.centerIn: parent
                            spacing: 7

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰗃"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 15
                                color: "#E05A5A"
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "YouTube"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: "#EAE3D2"
                            }
                        }

                        MouseArea {
                            id: youtubeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.launchYoutube()
                        }
                    }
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
            anchors.margins: 12
            visible: root.media.hasActivePlayer
            spacing: 14

            // Left column: 108x108 rounded cover / thumbnail (radius: 12, software-safe Canvas)
            Item {
                Layout.preferredWidth: 108
                Layout.preferredHeight: 108
                Layout.alignment: Qt.AlignTop | Qt.AlignLeft

                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: "#1E1D1B"
                    visible: !coverCanvas.visible

                    Text {
                        anchors.centerIn: parent
                        text: "󰎈"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 28
                        color: "#7A766F"
                    }
                }

                Image {
                    id: coverProbe
                    visible: false
                    source: root.hasArt ? root.media.artUrl : ""
                    sourceSize: Qt.size(220, 220)
                    asynchronous: true
                    cache: true
                    onStatusChanged: {
                        if (status === Image.Ready) {
                            coverCanvas.requestPaint()
                        }
                    }
                }

                Canvas {
                    id: coverCanvas
                    anchors.fill: parent
                    antialiasing: true
                    readonly property bool artLoaded: root.hasArt && isImageLoaded(root.media.artUrl)
                    visible: artLoaded

                    function syncCover() {
                        if (!root.hasArt) {
                            requestPaint()
                            return
                        }
                        if (isImageLoaded(root.media.artUrl)) {
                            requestPaint()
                        } else {
                            loadImage(root.media.artUrl)
                        }
                    }

                    Component.onCompleted: syncCover()
                    onImageLoaded: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        if (!root.hasArt || !isImageLoaded(root.media.artUrl)) return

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

                        if (coverProbe.status === Image.Ready && coverProbe.implicitWidth > 0 && coverProbe.implicitHeight > 0) {
                            const iw = coverProbe.implicitWidth
                            const ih = coverProbe.implicitHeight
                            const side = Math.min(iw, ih)
                            const sx = (iw - side) / 2
                            const sy = (ih - side) / 2
                            ctx.drawImage(root.media.artUrl, sx, sy, side, side, 0, 0, width, height)
                        } else {
                            ctx.drawImage(root.media.artUrl, 0, 0, width, height)
                        }
                        ctx.restore()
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
                        font.family: Theme.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        color: "#EAE3D2"
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.media.artist
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: "#C8C2B6"
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.media.album
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: "#8E887E"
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
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: sourceMouse.containsMouse && root.media.playersCount > 1 ? "#EAE3D2" : "#8E887E"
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
                        color: Qt.rgba(1, 1, 1, 0.18)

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
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: "#8E887E"
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.media.formatTime(root.media.length)
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: "#8E887E"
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
                            text: "En vivo"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: "#8E887E"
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
                            color: "#EAE3D2"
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
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        radius: 20
                        color: playMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.14)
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
                            color: "#EAE3D2"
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
                            color: "#EAE3D2"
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
