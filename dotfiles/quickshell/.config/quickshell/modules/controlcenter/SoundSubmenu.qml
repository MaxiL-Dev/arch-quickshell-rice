import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

Item {
    id: root

    signal backRequested()

    readonly property var audio: Services.AudioService

    readonly property int desiredContentHeight: {
        let h = 28 + 12 // Header + top spacing
        // Section 1: Salida
        h += 18 + 8
        const sinkRows = audio.sinks.length
        h += sinkRows > 0 ? (sinkRows * 46 + Math.max(0, sinkRows - 1) * 6) : 34
        h += 8 + 26 // slider row
        h += 14
        // Section 2: Entrada
        h += 18 + 8
        const srcRows = audio.sources.length
        h += srcRows > 0 ? (srcRows * 46 + Math.max(0, srcRows - 1) * 6) : 34
        if (audio.sourceReady) {
            h += 8 + 26
        }
        h += 14
        // Section 3: Aplicaciones
        h += 18 + 8
        const appRows = audio.appStreams.length
        h += appRows > 0 ? (appRows * 74 + Math.max(0, appRows - 1) * 8) : 38
        return h
    }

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
                color: backBtnMouse.containsMouse ? "#2A2926" : "#1E1D1B"

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅁"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 15
                    color: "#EAE3D2"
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
                color: "#EAE3D2"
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
                        color: "#9C968B"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            visible: root.audio.sinks.length === 0
                            text: "Sin dispositivos de salida"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: "#7A766F"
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
                                color: sinkMouse.containsMouse ? "#1F1E1C" : "#161514"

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
                                        color: sinkCard.isSelected ? "#4FD1A5" : "#262523"

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.audio.sinkGlyph(sinkCard.modelData)
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 14
                                            color: sinkCard.isSelected ? "#000000" : "#EAE3D2"
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.audio.nodeLabel(sinkCard.modelData)
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#EAE3D2"
                                    }

                                    Text {
                                        visible: sinkCard.isSelected
                                        text: "✓"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: "#4FD1A5"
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
                            trackColor: "#0A0A0A"
                            trackBorderWidth: 0
                            fillColor: "#4FD1A5"
                            fillOpacity: root.audio.muted ? 0.55 : 1.0
                            minFillWidth: 28
                            iconColor: "#000000"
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
                            color: "#9C968B"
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
                        color: "#9C968B"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            visible: root.audio.sources.length === 0
                            text: "Sin dispositivos de entrada"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: "#7A766F"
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
                                color: srcMouse.containsMouse ? "#1F1E1C" : "#161514"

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
                                        color: srcCard.isSelected ? "#4FD1A5" : "#262523"

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰍬"
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 14
                                            color: srcCard.isSelected ? "#000000" : "#EAE3D2"
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.audio.nodeLabel(srcCard.modelData)
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#EAE3D2"
                                    }

                                    Text {
                                        visible: srcCard.isSelected
                                        text: "✓"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: "#4FD1A5"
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
                            trackColor: "#0A0A0A"
                            trackBorderWidth: 0
                            fillColor: "#4FD1A5"
                            fillOpacity: root.audio.sourceMuted ? 0.55 : 1.0
                            minFillWidth: 28
                            iconColor: "#000000"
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
                            color: "#9C968B"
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
                        color: "#9C968B"
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: root.audio.appStreams.length === 0
                        implicitHeight: 38
                        radius: 14
                        color: "#161514"

                        Text {
                            anchors.centerIn: parent
                            text: "Sin aplicaciones reproduciendo audio"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: "#7A766F"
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
                            color: "#161514"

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
                                    color: "#EAE3D2"
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    PillSlider {
                                        Layout.fillWidth: true
                                        pillHeight: 26
                                        trackColor: "#0A0A0A"
                                        trackBorderWidth: 0
                                        fillColor: "#4FD1A5"
                                        fillOpacity: appCard.appMuted ? 0.55 : 1.0
                                        minFillWidth: 28
                                        iconColor: "#000000"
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
                                        color: "#9C968B"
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
