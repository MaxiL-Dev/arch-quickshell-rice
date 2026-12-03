import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    readonly property var media: Services.MediaService
    property bool draggingSeek: false
    property real dragRatio: 0.0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Config.innerPadding + 4
        spacing: 10

        // Empty state when no MPRIS player is active
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.media.hasPlayer

            Column {
                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰎈"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 28
                    color: Theme.fgMuted
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Sin reproducción activa"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMd
                    font.bold: true
                    color: Theme.fg
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Abrí un reproductor compatible con MPRIS"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.fgMuted
                }
            }
        }

        // Active player card
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.media.hasPlayer
            spacing: 14

            // Square rounded album art
            ClippingRectangle {
                Layout.preferredWidth: 108
                Layout.preferredHeight: 108
                Layout.alignment: Qt.AlignVCenter
                radius: Theme.radiusMd
                color: Theme.surface

                Image {
                    anchors.fill: parent
                    visible: root.media.artUrl !== ""
                    source: root.media.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.media.artUrl === ""
                    text: "󰝚"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 34
                    color: Theme.accent
                }
            }

            // Metadata + seek + transport controls
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: root.media.identity
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        font.bold: true
                        color: Theme.accent
                    }

                    // Player switcher when multiple players exist
                    Row {
                        visible: root.media.players.length > 1
                        spacing: 4

                        Repeater {
                            model: root.media.players

                            Rectangle {
                                required property var modelData
                                readonly property bool selected: modelData === root.media.activePlayer
                                width: 8
                                height: 8
                                radius: 4
                                color: selected ? Theme.accent : Theme.surfaceHover

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -3
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.media.selectPlayer(modelData)
                                }
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.media.title
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMd
                    font.bold: true
                    color: Theme.fg
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.media.artist !== "" || root.media.album !== ""
                    text: {
                        if (root.media.artist !== "" && root.media.album !== "") {
                            return root.media.artist + " • " + root.media.album
                        }
                        return root.media.artist !== "" ? root.media.artist : root.media.album
                    }
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.fgMuted
                }

                Item { Layout.fillHeight: true }

                // Progress bar + timestamps
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Rectangle {
                        id: progressTrack
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Theme.surface

                        readonly property real shownRatio: root.draggingSeek
                            ? root.dragRatio
                            : root.media.progress

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.max(0, Math.min(parent.width, parent.width * progressTrack.shownRatio))
                            radius: 3
                            color: Theme.accent
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            enabled: root.media.canSeek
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
                                root.media.seekRatio(root.dragRatio)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: root.media.formatTime(
                                root.draggingSeek
                                    ? root.dragRatio * root.media.length
                                    : root.media.position
                            )
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.media.formatTime(root.media.length)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }
                    }
                }

                // Transport buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item { Layout.fillWidth: true }

                    IconButton {
                        size: 32
                        icon: "󰒮"
                        iconSize: Theme.fontSizeMd
                        interactive: root.media.canGoPrevious
                        opacity: interactive ? 1.0 : 0.4
                        onClicked: root.media.previous()
                    }

                    IconButton {
                        size: 38
                        icon: root.media.isPlaying ? "󰏤" : "󰐊"
                        iconSize: Theme.fontSizeLg
                        active: true
                        interactive: root.media.canTogglePlaying || root.media.canPlay || root.media.canPause
                        onClicked: root.media.playPause()
                    }

                    IconButton {
                        size: 32
                        icon: "󰒭"
                        iconSize: Theme.fontSizeMd
                        interactive: root.media.canGoNext
                        opacity: interactive ? 1.0 : 0.4
                        onClicked: root.media.next()
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}
