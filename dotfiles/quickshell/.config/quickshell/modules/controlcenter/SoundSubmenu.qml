import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    signal backRequested()

    property real uiScale: 1.0
    function s(px) { return Math.round(px * uiScale) }
    function sf(px) { return Math.max(9, Math.round(px * uiScale)) }

    clip: true
    readonly property var audio: Services.AudioService

    ColumnLayout {
        anchors.fill: parent
        spacing: root.s(12)

        // Top header: < button + "Sonido" title (no right toggle)
        RowLayout {
            Layout.fillWidth: true
            spacing: root.s(10)

            Rectangle {
                readonly property int btnSz: root.s(28)
                implicitWidth: btnSz
                implicitHeight: btnSz
                radius: Math.round(btnSz / 2)
                antialiasing: true
                color: backBtnMouse.containsMouse ? Theme.border : Theme.surfaceHover

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅁"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: root.sf(15)
                    font.italic: false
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
                text: Core.I18n.tr("Sonido", "Sound")
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(15)
                font.weight: Font.DemiBold
                font.italic: false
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
                spacing: root.s(14)

                // Section 1: Salida
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.s(8)

                    Text {
                        Layout.fillWidth: true
                        text: Core.I18n.tr("Salida", "Output")
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(12)
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.fgMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: root.s(6)

                        Text {
                            visible: root.audio.sinks.length === 0
                            text: Core.I18n.tr("Sin dispositivos de salida", "No output devices")
                            font.family: Theme.fontFamily
                            font.pixelSize: root.sf(12)
                            font.italic: false
                            color: Theme.weekdayMuted
                        }

                        Repeater {
                            model: root.audio.sinks

                            Rectangle {
                                id: sinkCard
                                required property var modelData
                                readonly property bool isSelected: modelData === root.audio.defaultSink

                                Layout.fillWidth: true
                                implicitHeight: sinkRow.implicitHeight + root.s(16)
                                radius: root.s(14)
                                antialiasing: true
                                color: sinkMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                RowLayout {
                                    id: sinkRow
                                    anchors.fill: parent
                                    anchors.topMargin: root.s(8)
                                    anchors.bottomMargin: root.s(8)
                                    anchors.leftMargin: root.s(12)
                                    anchors.rightMargin: root.s(12)
                                    spacing: root.s(10)

                                    Rectangle {
                                        readonly property int iconSz: root.s(30)
                                        Layout.preferredWidth: iconSz
                                        Layout.preferredHeight: iconSz
                                        radius: Math.round(iconSz / 2)
                                        antialiasing: true
                                        color: sinkCard.isSelected ? Theme.accent : Theme.border

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.audio.sinkGlyph(sinkCard.modelData)
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: root.sf(14)
                                            font.italic: false
                                            color: sinkCard.isSelected ? Theme.accentFg : Theme.fg
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.audio.nodeLabel(sinkCard.modelData)
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(12)
                                        font.weight: Font.Medium
                                        font.italic: false
                                        color: Theme.fg
                                    }

                                    Text {
                                        visible: sinkCard.isSelected
                                        text: "✓"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(13)
                                        font.bold: true
                                        font.italic: false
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
                        spacing: root.s(10)

                        PillSlider {
                            Layout.fillWidth: true
                            pillHeight: root.s(26)
                            trackColor: Theme.trackBg
                            trackBorderWidth: 0
                            fillColor: Theme.accent
                            fillOpacity: root.audio.muted ? 0.55 : 1.0
                            minFillWidth: root.s(28)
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
                            Layout.preferredWidth: root.s(38)
                            horizontalAlignment: Text.AlignRight
                            text: root.audio.volumePercent + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: root.sf(12)
                            font.italic: false
                            color: Theme.fgMuted
                        }
                    }
                }

                // Section 2: Entrada
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.s(8)

                    Text {
                        Layout.fillWidth: true
                        text: Core.I18n.tr("Entrada", "Input")
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(12)
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.fgMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: root.s(6)

                        Text {
                            visible: root.audio.sources.length === 0
                            text: Core.I18n.tr("Sin dispositivos de entrada", "No input devices")
                            font.family: Theme.fontFamily
                            font.pixelSize: root.sf(12)
                            font.italic: false
                            color: Theme.weekdayMuted
                        }

                        Repeater {
                            model: root.audio.sources

                            Rectangle {
                                id: srcCard
                                required property var modelData
                                readonly property bool isSelected: modelData === root.audio.defaultSource

                                Layout.fillWidth: true
                                implicitHeight: srcRow.implicitHeight + root.s(16)
                                radius: root.s(14)
                                antialiasing: true
                                color: srcMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                RowLayout {
                                    id: srcRow
                                    anchors.fill: parent
                                    anchors.topMargin: root.s(8)
                                    anchors.bottomMargin: root.s(8)
                                    anchors.leftMargin: root.s(12)
                                    anchors.rightMargin: root.s(12)
                                    spacing: root.s(10)

                                    Rectangle {
                                        readonly property int iconSz: root.s(30)
                                        Layout.preferredWidth: iconSz
                                        Layout.preferredHeight: iconSz
                                        radius: Math.round(iconSz / 2)
                                        antialiasing: true
                                        color: srcCard.isSelected ? Theme.accent : Theme.border

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰍬"
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: root.sf(14)
                                            font.italic: false
                                            color: srcCard.isSelected ? Theme.accentFg : Theme.fg
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.audio.nodeLabel(srcCard.modelData)
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(12)
                                        font.weight: Font.Medium
                                        font.italic: false
                                        color: Theme.fg
                                    }

                                    Text {
                                        visible: srcCard.isSelected
                                        text: "✓"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(13)
                                        font.bold: true
                                        font.italic: false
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
                        spacing: root.s(10)

                        PillSlider {
                            Layout.fillWidth: true
                            pillHeight: root.s(26)
                            trackColor: Theme.trackBg
                            trackBorderWidth: 0
                            fillColor: Theme.accent
                            fillOpacity: root.audio.sourceMuted ? 0.55 : 1.0
                            minFillWidth: root.s(28)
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
                            Layout.preferredWidth: root.s(38)
                            horizontalAlignment: Text.AlignRight
                            text: root.audio.sourceVolumePercent + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: root.sf(12)
                            font.italic: false
                            color: Theme.fgMuted
                        }
                    }
                }

                // Section 3: Aplicaciones
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.s(8)

                    Text {
                        Layout.fillWidth: true
                        text: Core.I18n.tr("Aplicaciones", "Applications")
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(12)
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.fgMuted
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: root.audio.appStreams.length === 0
                        implicitHeight: root.s(38)
                        radius: root.s(14)
                        antialiasing: true
                        color: Theme.surface

                        Text {
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Sin aplicaciones reproduciendo audio", "No applications playing audio")
                            font.family: Theme.fontFamily
                            font.pixelSize: root.sf(12)
                            font.italic: false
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
                            implicitHeight: appCol.implicitHeight + root.s(20)
                            radius: root.s(16)
                            antialiasing: true
                            color: Theme.surface

                            ColumnLayout {
                                id: appCol
                                anchors.fill: parent
                                anchors.topMargin: root.s(10)
                                anchors.bottomMargin: root.s(10)
                                anchors.leftMargin: root.s(12)
                                anchors.rightMargin: root.s(12)
                                spacing: root.s(8)

                                Text {
                                    Layout.fillWidth: true
                                    text: root.audio.appLabel(appCard.modelData)
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(13)
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: Theme.fg
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: root.s(10)

                                    PillSlider {
                                        Layout.fillWidth: true
                                        pillHeight: root.s(26)
                                        trackColor: Theme.trackBg
                                        trackBorderWidth: 0
                                        fillColor: Theme.accent
                                        fillOpacity: appCard.appMuted ? 0.55 : 1.0
                                        minFillWidth: root.s(28)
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
                                        Layout.preferredWidth: root.s(38)
                                        horizontalAlignment: Text.AlignRight
                                        text: Math.round(appCard.appVol * 100) + "%"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(12)
                                        font.italic: false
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
