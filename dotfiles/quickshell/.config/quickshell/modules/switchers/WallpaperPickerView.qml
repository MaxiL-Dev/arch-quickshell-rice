import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    property int selectedIndex: 0
    readonly property var wallpapers: Services.ThemeWallpaperService.wallpapers || []

    function fileNameOf(path) {
        if (!path) return ""
        const parts = path.split("/")
        return parts[parts.length - 1]
    }

    onWallpapersChanged: {
        if (selectedIndex >= wallpapers.length) {
            selectedIndex = Math.max(0, wallpapers.length - 1)
        }
    }

    onVisibleChanged: {
        if (visible) {
            Services.ThemeWallpaperService.refreshAll()
            const curIdx = wallpapers.indexOf(Services.ThemeWallpaperService.currentWallpaper)
            selectedIndex = curIdx >= 0 ? curIdx : 0
            keyCatcher.forceActiveFocus()
            Qt.callLater(() => carousel.positionViewAtIndex(selectedIndex, ListView.Center))
        }
    }

    function moveSelection(delta) {
        if (wallpapers.length === 0) return
        selectedIndex = (selectedIndex + delta + wallpapers.length) % wallpapers.length
        carousel.positionViewAtIndex(selectedIndex, ListView.Center)
    }

    function applySelected() {
        if (wallpapers.length === 0) return
        const idx = Math.max(0, Math.min(selectedIndex, wallpapers.length - 1))
        const path = wallpapers[idx]
        if (path) {
            Services.ThemeWallpaperService.applyWallpaper(path)
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: root.visible

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                Core.ShellState.close()
                event.accepted = true
            } else if (event.key === Qt.Key_Left) {
                root.moveSelection(-1)
                event.accepted = true
            } else if (event.key === Qt.Key_Right) {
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
        anchors.margins: Config.innerPadding + 4
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "󰸉"
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSizeMd
                color: Theme.accent
            }

            Text {
                Layout.fillWidth: true
                text: root.wallpapers.length > 0
                    ? root.fileNameOf(root.wallpapers[root.selectedIndex])
                    : "Wallpapers"
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                font.bold: true
                color: Theme.fg
            }

            Text {
                text: root.wallpapers.length > 0
                    ? ((root.selectedIndex + 1) + "/" + root.wallpapers.length)
                    : "0/0"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
            }

            IconButton {
                size: 26
                icon: "󰑐"
                iconSize: Theme.fontSizeXs
                onClicked: Services.ThemeWallpaperService.refreshAll()
            }
        }

        // Empty state when ~/Pictures/Wallpapers has no images
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.wallpapers.length === 0
            radius: Theme.radiusMd
            color: Theme.surface
            border.width: 1
            border.color: Theme.border

            Column {
                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰋩"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 26
                    color: Theme.fgMuted
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No hay imágenes en ~/Pictures/Wallpapers"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.fg
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Copiá archivos .png, .jpg o .webp y presioná recargar"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    color: Theme.fgMuted
                }
            }
        }

        // Horizontal thumbnail carousel
        ListView {
            id: carousel
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.wallpapers.length > 0
            orientation: ListView.Horizontal
            spacing: 10
            clip: true
            model: root.wallpapers

            delegate: Rectangle {
                id: thumbCard
                required property string modelData
                required property int index

                readonly property bool isSelected: index === root.selectedIndex
                readonly property bool isCurrent: modelData === Services.ThemeWallpaperService.currentWallpaper

                width: 186
                height: carousel.height
                radius: Theme.radiusMd
                color: Theme.surface
                border.width: isSelected || isCurrent ? 2 : 1
                border.color: isSelected ? Theme.accent : (isCurrent ? Theme.success : Theme.border)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    ClippingRectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radiusSm
                        color: Theme.bg

                        Image {
                            anchors.fill: parent
                            source: "file://" + thumbCard.modelData
                            sourceSize.width: 240
                            sourceSize.height: 150
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.fileNameOf(thumbCard.modelData)
                        elide: Text.ElideMiddle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        color: thumbCard.isCurrent ? Theme.success : Theme.fgMuted
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = thumbCard.index
                    onClicked: {
                        root.selectedIndex = thumbCard.index
                        root.applySelected()
                    }
                }
            }
        }
    }
}
