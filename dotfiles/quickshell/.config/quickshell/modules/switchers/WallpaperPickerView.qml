import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services

FocusScope {
    id: root

    readonly property var wallpapers: Services.ThemeWallpaperService.wallpapers || []
    readonly property color accentColor: Theme.accent

    function fileNameOf(path) {
        if (!path) return ""
        const parts = path.split("/")
        return parts[parts.length - 1]
    }

    function fileUrl(path) {
        if (!path) return ""
        if (path.startsWith("file://")) return path
        return Qt.resolvedUrl("file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F"))
    }

    function syncInitialSelection() {
        if (wallpapers.length === 0) {
            carousel.currentIndex = -1
            return
        }
        const curIdx = wallpapers.indexOf(Services.ThemeWallpaperService.currentWallpaper)
        const targetIdx = curIdx >= 0 ? curIdx : 0
        carousel.currentIndex = targetIdx
        Qt.callLater(() => {
            if (carousel.count > 0 && targetIdx < carousel.count) {
                carousel.positionViewAtIndex(targetIdx, ListView.Center)
            }
        })
    }

    onWallpapersChanged: {
        if (wallpapers.length === 0) {
            carousel.currentIndex = -1
        } else if (carousel.currentIndex < 0 || carousel.currentIndex >= wallpapers.length) {
            syncInitialSelection()
        }
    }

    function focusInput() {
        Qt.callLater(() => {
            if (root.enabled && root.visible) {
                keyCatcher.forceActiveFocus()
            }
        })
    }

    Component.onCompleted: {
        if (enabled) {
            Services.ThemeWallpaperService.refreshAll()
            syncInitialSelection()
            focusInput()
        }
    }

    onEnabledChanged: {
        if (enabled) {
            Services.ThemeWallpaperService.refreshAll()
            syncInitialSelection()
            focusInput()
        }
    }

    onVisibleChanged: {
        if (visible && enabled) {
            focusInput()
        }
    }

    function moveSelection(delta) {
        if (wallpapers.length === 0) return
        const base = carousel.currentIndex < 0 ? 0 : carousel.currentIndex
        const next = Math.max(0, Math.min(wallpapers.length - 1, base + delta))
        carousel.currentIndex = next
    }

    function applySelected() {
        if (wallpapers.length === 0) return
        const idx = Math.max(0, Math.min(carousel.currentIndex, wallpapers.length - 1))
        const path = wallpapers[idx]
        if (path) {
            Services.ThemeWallpaperService.applyWallpaper(path)
        }
    }

    // Absorb left-clicks on empty card background; right-clicks pass to TapHandler
    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
        onClicked: keyCatcher.forceActiveFocus()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: root.enabled

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                Core.ShellState.close()
                event.accepted = true
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                root.moveSelection(-1)
                event.accepted = true
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                root.moveSelection(1)
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.applySelected()
                event.accepted = true
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 10

        // Top header
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                Layout.fillWidth: true
                text: Core.I18n.tr("Fondos de pantalla", "Wallpapers")
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: Theme.fg
            }

            Text {
                readonly property string selPath: (root.wallpapers.length > 0 && carousel.currentIndex >= 0)
                    ? root.wallpapers[carousel.currentIndex]
                    : ""
                readonly property var selLinkedTheme: (selPath !== "" && Config.appearanceAutoThemeFromWallpaper)
                    ? Services.ThemeWallpaperService.linkedThemeObjForWallpaper(selPath)
                    : null
                text: selLinkedTheme
                    ? (Core.I18n.tr("Tema: ", "Theme: ") + (selLinkedTheme.name || selLinkedTheme.id))
                    : Config.activeTheme
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: selLinkedTheme ? Font.DemiBold : Font.Normal
                color: selLinkedTheme ? (selLinkedTheme.accent || Theme.accent) : Theme.weekdayMuted
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.wallpapers.length === 0

            Text {
                anchors.centerIn: parent
                text: "No se encontraron fondos en ~/Pictures/Wallpapers"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.weekdayMuted
            }
        }

        // Centered horizontal carousel with soft lateral fades
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.wallpapers.length > 0
            clip: true

            ListView {
                id: carousel
                anchors.fill: parent
                orientation: ListView.Horizontal
                spacing: 14
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: Math.max(0, (width - 156) / 2)
                preferredHighlightEnd: Math.min(width, (width + 156) / 2)
                highlightMoveDuration: Config.reducedMotion ? 80 : 320
                currentIndex: 0
                model: root.wallpapers

                delegate: Item {
                    id: thumbSlot
                    required property string modelData
                    required property int index

                    readonly property bool isSelected: ListView.isCurrentItem
                    readonly property bool isCurrent: modelData === Services.ThemeWallpaperService.currentWallpaper
                    readonly property var linkedThemeObj: Services.ThemeWallpaperService.linkedThemeObjForWallpaper(modelData)

                    width: 156
                    height: carousel.height

                    Item {
                        id: thumbCard
                        anchors.centerIn: parent
                        width: 156
                        height: 96
                        scale: thumbSlot.isSelected ? 1.06 : 0.94
                        opacity: thumbSlot.isSelected ? 1.0 : 0.68

                        Behavior on scale {
                            enabled: !Config.reducedMotion
                            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                        }

                        Behavior on opacity {
                            enabled: !Config.reducedMotion
                            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                        }

                        // Placeholder while thumbnail decodes asynchronously
                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            color: Theme.surface
                        }

                        // Async downscaled thumbnail image
                        Image {
                            id: thumbImg
                            anchors.fill: parent
                            source: root.fileUrl(thumbSlot.modelData)
                            sourceSize: Qt.size(280, 175)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            cache: false
                        }

                        // Software-safe 4-corner Canvas rounding mask (outer #000000 corners outside r=12)
                        Canvas {
                            anchors.fill: parent
                            antialiasing: true

                            Component.onCompleted: requestPaint()
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()

                            onPaint: {
                                const ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                if (width <= 0 || height <= 0) return

                                const r = 12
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

                        // Accent border on selected card
                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            color: "transparent"
                            border.width: thumbSlot.isSelected ? 2 : 0
                            border.color: root.accentColor
                        }

                        // Active wallpaper indicator dot
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 8
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.fg
                            opacity: 0.85
                            visible: thumbSlot.isCurrent
                        }

                        // Linked theme color indicator dot (bottom-left)
                        Rectangle {
                            visible: thumbSlot.linkedThemeObj !== null
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.margins: 8
                            width: 8
                            height: 8
                            radius: 4
                            antialiasing: true
                            color: thumbSlot.linkedThemeObj ? (thumbSlot.linkedThemeObj.accent || Theme.accent) : Theme.accent
                            border.width: 1
                            border.color: "#000000"
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (thumbSlot.isSelected) {
                                    root.applySelected()
                                } else {
                                    carousel.currentIndex = thumbSlot.index
                                }
                            }
                            onDoubleClicked: {
                                carousel.currentIndex = thumbSlot.index
                                root.applySelected()
                            }
                        }
                    }
                }
            }

            // Mouse wheel scrolling across carousel
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (event) => {
                    if (event.angleDelta.y > 0 || event.angleDelta.x > 0) {
                        root.moveSelection(-1)
                    } else if (event.angleDelta.y < 0 || event.angleDelta.x < 0) {
                        root.moveSelection(1)
                    }
                }
            }

            // Left lateral soft fade to #000000 (software-safe Gradient)
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 56
                z: 5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#FF000000" }
                    GradientStop { position: 1.0; color: "#00000000" }
                }
            }

            // Right lateral soft fade to #000000 (software-safe Gradient)
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 56
                z: 5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#00000000" }
                    GradientStop { position: 1.0; color: "#FF000000" }
                }
            }
        }

        // Bottom footer
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                Layout.fillWidth: true
                text: root.wallpapers.length > 0 && carousel.currentIndex >= 0
                    ? root.fileNameOf(root.wallpapers[carousel.currentIndex])
                    : ""
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.fgMuted
            }

            Text {
                text: root.wallpapers.length > 0 && carousel.currentIndex >= 0
                    ? ((carousel.currentIndex + 1) + "/" + root.wallpapers.length + " · Enter para aplicar")
                    : "0/0"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.weekdayMuted
            }
        }
    }
}
