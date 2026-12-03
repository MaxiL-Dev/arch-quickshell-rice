import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.modules.media
import qs.modules.calendar
import qs.modules.controlcenter

Scope {
    id: root

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property var modelData

            readonly property bool isActiveScreen: {
                const mon = Hyprland.focusedMonitor
                if (!mon) return true
                if (Quickshell.screens.length <= 1) return true
                return mon.name === modelData.name
            }

            readonly property string modeHere: isActiveScreen && Core.ShellState.isExpanded
                ? Core.ShellState.activeMode
                : "idle"

            readonly property bool isExpandedHere: modeHere !== "idle"

            function targetWidthFor(mode) {
                switch (mode) {
                case "launcher":
                    return Config.launcherWidth
                case "controlCenter":
                    return 440
                case "calendar":
                    return 340
                case "media":
                    return 400
                case "powerMenu":
                    return 480
                case "themePicker":
                case "wallpaperPicker":
                    return 560
                case "polkit":
                    return 400
                case "osd":
                    return 280
                case "toast":
                    return 380
                default:
                    return idlePill.implicitWidth
                }
            }

            function targetHeightFor(mode) {
                switch (mode) {
                case "launcher":
                    return Math.min(Config.expandedHeight, 76 + Config.launcherRowHeight * Config.launcherVisibleRows)
                case "controlCenter":
                    return Math.min((screenScope.modelData.height || 900) - 48, Math.max(460, Config.expandedHeight + 80))
                case "calendar":
                    return 306
                case "media":
                    return 192
                case "powerMenu":
                    return 130
                case "themePicker":
                case "wallpaperPicker":
                    return 210
                case "polkit":
                    return 220
                case "osd":
                    return 56
                case "toast":
                    return 92
                default:
                    return Config.collapsedHeight
                }
            }

            // Transparent click-outside scrim for open interactive popups
            PanelWindow {
                id: scrimWin
                screen: screenScope.modelData
                visible: screenScope.isActiveScreen && Core.ShellState.showScrim

                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: Qt.rgba(0, 0, 0, 0.22)

                MouseArea {
                    anchors.fill: parent
                    onClicked: Core.ShellState.close()
                }
            }

            // Primary Dynamic Island window anchored to top edge
            PanelWindow {
                id: islandWin
                screen: screenScope.modelData

                anchors { top: true; left: true; right: true }
                exclusionMode: ExclusionMode.Normal
                exclusiveZone: Config.gameMode
                    ? 0
                    : (Config.collapsedHeight + (Config.notchMode ? 0 : Config.edgeGap))

                implicitHeight: screenScope.isExpandedHere
                    ? Math.min((screenScope.modelData.height || 900) - 24, 580)
                    : (Config.collapsedHeight + (Config.notchMode ? 0 : Config.edgeGap) + 12)

                color: "transparent"
                WlrLayershell.layer: Core.ShellState.needsKeyboardFocus ? WlrLayer.Overlay : WlrLayer.Top
                WlrLayershell.keyboardFocus: screenScope.isActiveScreen && Core.ShellState.needsKeyboardFocus
                    ? WlrKeyboardFocus.Exclusive
                    : WlrKeyboardFocus.None
                focusable: screenScope.isActiveScreen && Core.ShellState.needsKeyboardFocus

                mask: Region {
                    item: islandCluster
                }

                Item {
                    id: focusScope
                    anchors.fill: parent
                    focus: screenScope.isActiveScreen && Core.ShellState.needsKeyboardFocus

                    Keys.onEscapePressed: Core.ShellState.close()

                    Row {
                        id: islandCluster
                        anchors.top: parent.top
                        anchors.topMargin: Config.notchMode ? 0 : Config.edgeGap
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8

                        LeftSatellite {
                            id: leftSat
                            anchors.verticalCenter: stageContainer.verticalCenter
                            visible: !screenScope.isExpandedHere && leftSat.shouldShow
                        }

                        IslandSurface {
                            id: stageContainer

                            readonly property int targetW: screenScope.targetWidthFor(screenScope.modeHere)
                            readonly property int targetH: screenScope.targetHeightFor(screenScope.modeHere)

                            implicitWidth: Math.min(targetW, Math.max(200, (screenScope.modelData.width || 1280) - 120))
                            implicitHeight: targetH
                            topFlat: Config.notchMode
                            cornerRadius: screenScope.isExpandedHere ? Config.expandedRadius : Config.cornerRadius
                            elevated: screenScope.isExpandedHere || (Config.stageLiftOnHover && idlePill.hovered)
                            clip: true

                            Behavior on implicitWidth {
                                enabled: !Config.reducedMotion
                                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                            }

                            Behavior on implicitHeight {
                                enabled: !Config.reducedMotion
                                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                            }

                            IdlePill {
                                id: idlePill
                                anchors.fill: parent
                                visible: !screenScope.isExpandedHere
                            }

                            MediaPopup {
                                anchors.fill: parent
                                visible: screenScope.modeHere === "media"
                            }

                            CalendarPopup {
                                anchors.fill: parent
                                visible: screenScope.modeHere === "calendar"
                            }

                            ControlCenterPopup {
                                anchors.fill: parent
                                visible: screenScope.modeHere === "controlCenter"
                            }

                            // Placeholder stage for remaining expanded modes until Modules 5-7 are plugged in
                            Item {
                                id: expandedPlaceholder
                                anchors.fill: parent
                                anchors.margins: Config.innerPadding + 4
                                visible: screenScope.isExpandedHere
                                    && screenScope.modeHere !== "media"
                                    && screenScope.modeHere !== "calendar"
                                    && screenScope.modeHere !== "controlCenter"

                                ColumnLayout {
                                    anchors.fill: parent
                                    spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Text {
                                            text: "󰀻"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeLg
                                            color: Theme.accent
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: screenScope.modeHere
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeLg
                                            font.bold: true
                                            color: Theme.fg
                                        }

                                        IconButton {
                                            size: 28
                                            icon: "󰅖"
                                            iconSize: Theme.fontSizeSm
                                            onClicked: Core.ShellState.close()
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 1
                                        color: Theme.border
                                        opacity: 0.5
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 6

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: "Dynamic Island — vista \"" + screenScope.modeHere + "\" lista"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeMd
                                                color: Theme.fg
                                            }

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: "Clic afuera o Esc para volver a idle"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeSm
                                                color: Theme.fgMuted
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        RightSatellite {
                            id: rightSat
                            anchors.verticalCenter: stageContainer.verticalCenter
                            visible: !screenScope.isExpandedHere && rightSat.shouldShow
                        }
                    }
                }
            }
        }
    }
}
