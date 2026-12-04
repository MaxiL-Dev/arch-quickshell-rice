import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

Item {
    id: root

    signal backRequested()

    clip: true
    readonly property var audio: Services.AudioService

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // Top header: < button + "Sonido" title (no right toggle)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: backBtnMouse.containsMouse ? Theme.border : Theme.surfaceHover

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅁"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 15
                    color: Theme.fg
                }

                MouseArea {
                    id: backBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.backRequested()
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Sonido"
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: Theme.fg
            }
        }

        // Scrollable body
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: bodyCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: bodyCol
                width: parent.width
                spacing: 14

                // Section 1: Salida
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "Salida"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.fgMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            visible: root.audio.sinks.length === 0
                            text: "Sin dispositivos de salida"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.weekdayMuted
                        }

                        Repeater {
                            model: root.audio.sinks

                            Rectangle {
                                id: sinkCard
                                required property var modelData
                                readonly property bool isSelected: modelData === root.audio.defaultSink

                                Layout.fillWidth: true
                                implicitHeight: sinkRow.implicitHeight + 16
                                radius: 14
                                color: sinkMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                RowLayout {
                                    id: sinkRow
                                    anchors.fill: parent
                                    anchors.topMargin: 8
                                    anchors.bottomMargin: 8
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 10

                                    Rectangle {
                                        Layout.preferredWidth: 30
                                        Layout.preferredHeight: 30
                                        radius: 15
                                        color: sinkCard.isSelected ? Theme.accent : Theme.border

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.audio.sinkGlyph(sinkCard.modelData)
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 14
                                            color: sinkCard.isSelected ? Theme.accentFg : Theme.fg
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.audio.nodeLabel(sinkCard.modelData)
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: Theme.fg
                                    }

                                    Text {
                                        visible: sinkCard.isSelected
                                        text: "✓"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: Theme.accent
                                    }
                                }

                                MouseArea {
                                    id: sinkMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.audio.setDefaultSink(sinkCard.modelData)
                                }
                            }
                        }
                    }

                    // Output volume slider + percentage
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        PillSlider {
                            Layout.fillWidth: true
                            pillHeight: 26
                            trackColor: Theme.trackBg
                            trackBorderWidth: 0
                            fillColor: Theme.accent
                            fillOpacity: root.audio.muted ? 0.55 : 1.0
                            minFillWidth: 28
                            iconColor: Theme.accentFg
                            icon: root.audio.icon
                            label: ""
                            showPercent: false
                            hasSubmenu: false
                            value: root.audio.volume
                            muted: root.audio.muted
                            onMoved: (v) => root.audio.setVolume(v)
                            onIconClicked: root.audio.toggleMute()
                        }

                        Text {
                            Layout.preferredWidth: 38
                            horizontalAlignment: Text.AlignRight
                            text: root.audio.volumePercent + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.fgMuted
                        }
                    }
                }

                // Section 2: Entrada
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "Entrada"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.fgMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            visible: root.audio.sources.length === 0
                            text: "Sin dispositivos de entrada"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.weekdayMuted
                        }

                        Repeater {
                            model: root.audio.sources

                            Rectangle {
                                id: srcCard
                                required property var modelData
                                readonly property bool isSelected: modelData === root.audio.defaultSource

                                Layout.fillWidth: true
                                implicitHeight: srcRow.implicitHeight + 16
                                radius: 14
                                color: srcMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                RowLayout {
                                    id: srcRow
                                    anchors.fill: parent
                                    anchors.topMargin: 8
                                    anchors.bottomMargin: 8
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 10

                                    Rectangle {
                                        Layout.preferredWidth: 30
                                        Layout.preferredHeight: 30
                                        radius: 15
                                        color: srcCard.isSelected ? Theme.accent : Theme.border

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰍬"
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 14
                                            color: srcCard.isSelected ? Theme.accentFg : Theme.fg
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.audio.nodeLabel(srcCard.modelData)
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: Theme.fg
                                    }

                                    Text {
                                        visible: srcCard.isSelected
                                        text: "✓"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: Theme.accent
                                    }
                                }

                                MouseArea {
                                    id: srcMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.audio.setDefaultSource(srcCard.modelData)
                                }
                            }
                        }
                    }

                    // Input volume slider + percentage
                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.audio.sourceReady
                        spacing: 10

                        PillSlider {
                            Layout.fillWidth: true
                            pillHeight: 26
                            trackColor: Theme.trackBg
                            trackBorderWidth: 0
                            fillColor: Theme.accent
                            fillOpacity: root.audio.sourceMuted ? 0.55 : 1.0
                            minFillWidth: 28
                            iconColor: Theme.accentFg
                            icon: root.audio.sourceIcon
                            label: ""
                            showPercent: false
                            hasSubmenu: false
                            value: root.audio.sourceVolume
                            muted: root.audio.sourceMuted
                            onMoved: (v) => root.audio.setSourceVolume(v)
                            onIconClicked: root.audio.toggleSourceMute()
                        }

                        Text {
                            Layout.preferredWidth: 38
                            horizontalAlignment: Text.AlignRight
                            text: root.audio.sourceVolumePercent + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.fgMuted
                        }
                    }
                }

                // Section 3: Aplicaciones
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "Aplicaciones"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.fgMuted
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: root.audio.appStreams.length === 0
                        implicitHeight: 38
                        radius: 14
                        color: Theme.surface

                        Text {
                            anchors.centerIn: parent
                            text: "Sin aplicaciones reproduciendo audio"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.weekdayMuted
                        }
                    }

                    Repeater {
                        model: root.audio.appStreams

                        Rectangle {
                            id: appCard
                            required property var modelData
                            readonly property real appVol: modelData.ready && modelData.audio ? Math.max(0.0, Math.min(1.0, modelData.audio.volume)) : 0.0
                            readonly property bool appMuted: modelData.ready && modelData.audio ? modelData.audio.muted : false

                            Layout.fillWidth: true
                            implicitHeight: appCol.implicitHeight + 20
                            radius: 16
                            color: Theme.surface

                            ColumnLayout {
                                id: appCol
                                anchors.fill: parent
                                anchors.topMargin: 10
                                anchors.bottomMargin: 10
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: root.audio.appLabel(appCard.modelData)
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: Theme.fg
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    PillSlider {
                                        Layout.fillWidth: true
                                        pillHeight: 26
                                        trackColor: Theme.trackBg
                                        trackBorderWidth: 0
                                        fillColor: Theme.accent
                                        fillOpacity: appCard.appMuted ? 0.55 : 1.0
                                        minFillWidth: 28
                                        iconColor: Theme.accentFg
                                        icon: appCard.appMuted ? "󰖁" : "󰕾"
                                        label: ""
                                        showPercent: false
                                        hasSubmenu: false
                                        value: appCard.appVol
                                        muted: appCard.appMuted
                                        onMoved: (v) => root.audio.setStreamVolume(appCard.modelData, v)
                                        onIconClicked: root.audio.toggleStreamMute(appCard.modelData)
                                    }

                                    Text {
                                        Layout.preferredWidth: 38
                                        horizontalAlignment: Text.AlignRight
                                        text: Math.round(appCard.appVol * 100) + "%"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        color: Theme.fgMuted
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
