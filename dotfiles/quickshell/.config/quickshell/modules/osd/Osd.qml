import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services

Scope {
    id: root

    property bool shown: false
    property string label: ""
    property string glyph: ""
    property int percent: 0
    property bool muted: false

    function showOsd(newLabel, newGlyph, newPercent, isMuted) {
        label = newLabel
        glyph = newGlyph
        percent = Math.max(0, Math.min(100, newPercent))
        muted = !!isMuted
        shown = true
        hideTimer.restart()
    }

    Connections {
        target: Services.Audio
        function onOsdTriggered(lbl, g, pct, isMuted) {
            root.showOsd(lbl, g, pct, isMuted)
        }
    }

    Connections {
        target: Services.Brightness
        function onOsdTriggered(lbl, g, pct) {
            root.showOsd(lbl, g, pct, false)
        }
    }

    Timer {
        id: hideTimer
        interval: 1800
        onTriggered: root.shown = false
    }

    PanelWindow {
        visible: root.shown
        screen: {
            const mon = Hyprland.focusedMonitor
            if (mon) {
                const match = Quickshell.screens.find(s => s.name === mon.name)
                if (match) return match
            }
            return Quickshell.screens[0] || null
        }

        anchors { bottom: true }
        margins.bottom: 48
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        WlrLayershell.layer: WlrLayer.Overlay

        implicitWidth: 240
        implicitHeight: 58
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius + 4
            color: Theme.colors.background
            border.color: Theme.colors.border
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        color: root.muted ? Theme.colors.urgent : Theme.colors.accent
                        text: root.glyph
                    }

                    Text {
                        Layout.fillWidth: true
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.colors.foreground
                        text: root.label
                    }

                    Text {
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.colors.subtext
                        text: root.percent + "%"
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.colors.surface

                    Rectangle {
                        width: parent.width * (root.percent / 100.0)
                        height: parent.height
                        radius: 3
                        color: root.muted ? Theme.colors.urgent : Theme.colors.accent

                        Behavior on width {
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }
}
