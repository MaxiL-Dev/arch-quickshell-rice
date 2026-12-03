import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

Flickable {
    id: root

    readonly property var disp: Services.DisplayService
    readonly property var scalePresets: [1.0, 1.25, 1.5, 1.75, 2.0]

    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: col
        width: parent.width
        spacing: 10

        // Monitor cards
        Repeater {
            model: root.disp.monitors

            Rectangle {
                id: monitorCard
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: monCol.implicitHeight + 20
                radius: Theme.radiusMd
                color: Theme.surface
                border.width: 1
                border.color: modelData.focused ? Theme.accent : Theme.border

                ColumnLayout {
                    id: monCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: "󰍹"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSizeSm
                            color: Theme.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: Theme.fg
                        }

                        Text {
                            text: modelData.width + "x" + modelData.height + " @ " + Math.round(modelData.refreshRate) + "Hz"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }
                    }

                    // Brightness slider if supported
                    PillSlider {
                        Layout.fillWidth: true
                        visible: root.disp.brightnessAvailable
                        pillHeight: 32
                        icon: root.disp.brightnessIcon
                        label: "Brillo"
                        value: root.disp.brightnessPercent / 100.0
                        fillColor: Theme.warning
                        onMoved: (v) => root.disp.setBrightness(v * 100)
                    }

                    // Scale pills (1.0x .. 2.0x)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: root.scalePresets

                            Rectangle {
                                required property real modelData
                                readonly property real monScale: monitorCard.modelData ? monitorCard.modelData.scale : 1.0
                                readonly property string monName: monitorCard.modelData ? monitorCard.modelData.name : ""
                                readonly property bool isActive: Math.abs(monScale - modelData) < 0.05

                                Layout.fillWidth: true
                                implicitHeight: 28
                                radius: 14
                                color: isActive ? Theme.accent : (scaleMouse.containsMouse ? Theme.surfaceHover : Theme.bg)
                                border.width: 1
                                border.color: isActive ? Theme.accent : Theme.border

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.toFixed(modelData % 1 === 0 ? 1 : 2) + "x"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    font.bold: isActive
                                    color: isActive ? Theme.accentFg : Theme.fg
                                }

                                MouseArea {
                                    id: scaleMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.disp.setMonitorScale(monName, modelData)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Night Light card (hyprsunset)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: nlCol.implicitHeight + 20
            radius: Theme.radiusMd
            color: Theme.surface
            border.width: 1
            border.color: root.disp.nightLightEnabled ? Theme.warning : Theme.border

            ColumnLayout {
                id: nlCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                ToggleTile {
                    Layout.fillWidth: true
                    implicitHeight: 44
                    icon: "󰖔"
                    title: "Night Light"
                    subtitle: root.disp.nightLightSupported
                        ? (root.disp.nightLightEnabled ? (root.disp.nightLightTemp + " K") : "Apagado")
                        : "hyprsunset no instalado"
                    active: root.disp.nightLightEnabled
                    interactive: root.disp.nightLightSupported
                    onToggled: root.disp.toggleNightLight()
                }

                PillSlider {
                    Layout.fillWidth: true
                    visible: root.disp.nightLightSupported
                    pillHeight: 32
                    icon: "󰔄"
                    label: root.disp.nightLightTemp + " K"
                    showPercent: false
                    value: (root.disp.nightLightTemp - 2500) / 4000.0
                    fillColor: Theme.warning
                    onMoved: (v) => root.disp.setNightLightTemp(2500 + v * 4000)
                }
            }
        }
    }
}
