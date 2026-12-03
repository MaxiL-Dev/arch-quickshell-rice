import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services

Scope {
    id: root

    property string query: ""
    property int selectedIndex: 0

    // Retain model reference so DesktopEntries populates immediately
    readonly property var _appsModel: DesktopEntries.applications

    readonly property var filteredApps: {
        const q = query.trim().toLowerCase()
        const all = DesktopEntries.applications.values
        const visibleApps = []
        for (let i = 0; i < all.length; i++) {
            const app = all[i]
            if (!app || app.noDisplay) continue
            if (q === "") {
                visibleApps.push(app)
                continue
            }
            const name = (app.name || "").toLowerCase()
            const generic = (app.genericName || "").toLowerCase()
            const comment = (app.comment || "").toLowerCase()
            const id = (app.id || "").toLowerCase()
            if (name.includes(q) || generic.includes(q) || comment.includes(q) || id.includes(q)) {
                visibleApps.push(app)
            }
        }
        visibleApps.sort((a, b) => {
            const an = (a.name || "").toLowerCase()
            const bn = (b.name || "").toLowerCase()
            if (q !== "") {
                const aStarts = an.startsWith(q)
                const bStarts = bn.startsWith(q)
                if (aStarts !== bStarts) return aStarts ? -1 : 1
            }
            return an.localeCompare(bn)
        })
        return visibleApps
    }

    onQueryChanged: selectedIndex = 0
    onFilteredAppsChanged: {
        if (selectedIndex >= filteredApps.length) {
            selectedIndex = Math.max(0, filteredApps.length - 1)
        }
    }

    function launchSelected() {
        if (filteredApps.length === 0) return
        const idx = Math.max(0, Math.min(selectedIndex, filteredApps.length - 1))
        const app = filteredApps[idx]
        Services.ShellState.closeLauncher()
        if (app) {
            app.execute()
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { Services.ShellState.toggleLauncher() }
        function open(): void { Services.ShellState.openLauncher() }
        function close(): void { Services.ShellState.closeLauncher() }
    }

    PanelWindow {
        id: win
        visible: Services.ShellState.launcherOpen
        screen: {
            const mon = Hyprland.focusedMonitor
            if (mon) {
                const match = Quickshell.screens.find(s => s.name === mon.name)
                if (match) return match
            }
            return Quickshell.screens[0] || null
        }

        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: Qt.rgba(0, 0, 0, 0.35)

        onVisibleChanged: {
            if (visible) {
                root.query = ""
                root.selectedIndex = 0
                searchInput.text = ""
                searchInput.forceActiveFocus()
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Services.ShellState.closeLauncher()
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.max(240, Math.min(540, parent.width - 32))
            height: Math.max(220, Math.min(440, parent.height - 64))
            radius: Theme.radius + 4
            color: Theme.colors.background
            border.color: Theme.colors.border
            border.width: 1

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Theme.radius
                    color: Theme.colors.surface
                    border.color: Theme.colors.accent
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: Theme.colors.accent
                            text: ""
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: Theme.colors.foreground
                            selectionColor: Theme.colors.accent
                            selectedTextColor: Theme.colors.background
                            clip: true

                            onTextChanged: root.query = text

                            Keys.onEscapePressed: Services.ShellState.closeLauncher()
                            Keys.onUpPressed: {
                                if (root.filteredApps.length > 0) {
                                    root.selectedIndex = (root.selectedIndex - 1 + root.filteredApps.length) % root.filteredApps.length
                                    appList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                }
                            }
                            Keys.onDownPressed: {
                                if (root.filteredApps.length > 0) {
                                    root.selectedIndex = (root.selectedIndex + 1) % root.filteredApps.length
                                    appList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                }
                            }
                            Keys.onReturnPressed: root.launchSelected()
                            Keys.onEnterPressed: root.launchSelected()

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text === ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: Theme.colors.subtext
                                text: "Buscar aplicación..."
                            }
                        }

                        Text {
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.colors.subtext
                            text: root.filteredApps.length + " apps"
                        }
                    }
                }

                ListView {
                    id: appList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: root.filteredApps

                    delegate: Rectangle {
                        id: appRow
                        required property var modelData
                        required property int index

                        width: appList.width
                        implicitHeight: 42
                        radius: Theme.radius
                        color: index === root.selectedIndex
                               ? Theme.colors.surfaceAlt
                               : (rowMouse.containsMouse ? Theme.colors.surface : "transparent")
                        border.color: index === root.selectedIndex ? Theme.colors.accent : "transparent"
                        border.width: index === root.selectedIndex ? 1 : 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            IconImage {
                                implicitSize: 22
                                source: Quickshell.iconPath(appRow.modelData.icon, "application-x-executable")
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.bold: appRow.index === root.selectedIndex
                                    color: Theme.colors.foreground
                                    text: appRow.modelData.name || appRow.modelData.id
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    visible: text !== ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.colors.subtext
                                    text: appRow.modelData.genericName || appRow.modelData.comment || ""
                                }
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = appRow.index
                            onClicked: {
                                root.selectedIndex = appRow.index
                                root.launchSelected()
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.filteredApps.length === 0
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: Theme.colors.subtext
                    text: "No se encontraron aplicaciones"
                }
            }
        }
    }
}
