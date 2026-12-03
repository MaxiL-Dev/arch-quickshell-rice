import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

Flickable {
    id: root

    readonly property var audio: Services.AudioService

    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: col
        width: parent.width
        spacing: 10

        // Master output slider
        PillSlider {
            Layout.fillWidth: true
            icon: root.audio.icon
            label: "Master Output"
            value: root.audio.volume
            muted: root.audio.muted
            onMoved: (v) => root.audio.setVolume(v)
            onIconClicked: root.audio.toggleMute()
        }

        // Outputs radio list
        Text {
            text: "Outputs"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeXs
            font.bold: true
            color: Theme.fgMuted
        }

        Repeater {
            model: root.audio.sinks

            Rectangle {
                required property var modelData
                readonly property bool isSelected: modelData === root.audio.sink
                Layout.fillWidth: true
                implicitHeight: 38
                radius: Theme.radiusMd
                color: isSelected ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: isSelected ? Theme.accent : Theme.border

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        color: "transparent"
                        border.width: 2
                        border.color: isSelected ? Theme.accent : Theme.fgMuted

                        Rectangle {
                            anchors.centerIn: parent
                            width: 6
                            height: 6
                            radius: 3
                            visible: isSelected
                            color: Theme.accent
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.audio.nodeLabel(modelData)
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: isSelected
                        color: Theme.fg
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.audio.setDefaultSink(modelData)
                }
            }
        }

        // Inputs (Microphones)
        Text {
            visible: root.audio.sources.length > 0
            text: "Inputs"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeXs
            font.bold: true
            color: Theme.fgMuted
        }

        PillSlider {
            visible: root.audio.sourceReady
            Layout.fillWidth: true
            pillHeight: 32
            icon: root.audio.sourceIcon
            label: "Micrófono"
            value: root.audio.sourceVolume
            muted: root.audio.sourceMuted
            onMoved: (v) => root.audio.setSourceVolume(v)
            onIconClicked: root.audio.toggleSourceMute()
        }

        Repeater {
            model: root.audio.sources

            Rectangle {
                required property var modelData
                readonly property bool isSelected: modelData === root.audio.source
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.radiusMd
                color: isSelected ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: isSelected ? Theme.accent : Theme.border

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        color: "transparent"
                        border.width: 2
                        border.color: isSelected ? Theme.accent : Theme.fgMuted

                        Rectangle {
                            anchors.centerIn: parent
                            width: 6
                            height: 6
                            radius: 3
                            visible: isSelected
                            color: Theme.accent
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.audio.nodeLabel(modelData)
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: isSelected
                        color: Theme.fg
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.audio.setDefaultSource(modelData)
                }
            }
        }

        // Per-application PipeWire streams
        Text {
            text: "Aplicaciones (" + root.audio.appStreams.length + ")"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeXs
            font.bold: true
            color: Theme.fgMuted
        }

        Text {
            visible: root.audio.appStreams.length === 0
            text: "No hay streams de audio activos"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeXs
            color: Theme.fgMuted
        }

        Repeater {
            model: root.audio.appStreams

            PillSlider {
                required property var modelData
                Layout.fillWidth: true
                pillHeight: 32
                icon: modelData.audio && modelData.audio.muted ? "󰖁" : "󰎈"
                label: root.audio.nodeLabel(modelData)
                value: modelData.ready && modelData.audio ? modelData.audio.volume : 0.0
                muted: modelData.ready && modelData.audio ? modelData.audio.muted : false
                onMoved: (v) => root.audio.setAppVolume(modelData, v)
                onIconClicked: root.audio.toggleAppMute(modelData)
            }
        }
    }
}
