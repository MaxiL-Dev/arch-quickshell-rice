import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components

Item {
    id: root

    property string query: ""
    property int selectedIndex: 0

    // Retain DesktopEntries model so applications populate immediately
    readonly property var _appsModel: DesktopEntries.applications

    readonly property var filteredApps: {
        const q = query.trim().toLowerCase()
        const all = DesktopEntries.applications ? DesktopEntries.applications.values : []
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

    readonly property int desiredHeight: {
        const rows = Math.max(1, Math.min(Config.launcherVisibleRows, filteredApps.length))
        return Math.min(Config.expandedHeight + 40, 76 + rows * (Config.launcherRowHeight + 4))
    }

    onQueryChanged: selectedIndex = 0
    onFilteredAppsChanged: {
        if (selectedIndex >= filteredApps.length) {
            selectedIndex = Math.max(0, filteredApps.length - 1)
        }
    }

    onVisibleChanged: {
        if (visible) {
            query = ""
            selectedIndex = 0
            searchBox.clear()
            Qt.callLater(() => searchBox.focusInput())
        }
    }

    function launchSelected() {
        if (filteredApps.length === 0) return
        const idx = Math.max(0, Math.min(selectedIndex, filteredApps.length - 1))
        const app = filteredApps[idx]
        Core.ShellState.close()
        if (app) app.execute()
    }

    function moveSelection(delta) {
        if (filteredApps.length === 0) return
        selectedIndex = (selectedIndex + delta + filteredApps.length) % filteredApps.length
        appList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Config.innerPadding + 4
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            SearchInput {
                id: searchBox
                Layout.fillWidth: true
                placeholder: "Search..."
                onTextChanged: root.query = text
                onEscapePressed: Core.ShellState.close()
                onUpPressed: root.moveSelection(-1)
                onDownPressed: root.moveSelection(1)
                onAccepted: root.launchSelected()
            }

            Text {
                text: root.filteredApps.length + ""
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
            }
        }

        ListView {
            id: appList
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredApps.length > 0
            clip: true
            spacing: 4
            model: root.filteredApps

            delegate: Rectangle {
                id: appRow
                required property var modelData
                required property int index

                width: appList.width
                height: Config.launcherRowHeight
                radius: Theme.radiusMd
                color: index === root.selectedIndex
                    ? Theme.surfaceHover
                    : (rowMouse.containsMouse ? Theme.surface : "transparent")
                border.width: index === root.selectedIndex ? 1 : 0
                border.color: Theme.accent

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 10

                    IconImage {
                        implicitSize: 24
                        source: Quickshell.iconPath(appRow.modelData.icon, "application-x-executable")
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: appRow.modelData.name || appRow.modelData.id
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMd
                            font.bold: appRow.index === root.selectedIndex
                            color: Theme.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: appRow.modelData.genericName || appRow.modelData.comment || ""
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }
                    }

                    Text {
                        visible: appRow.index === root.selectedIndex
                        text: "󰌑"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.accent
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

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredApps.length === 0

            Text {
                anchors.centerIn: parent
                text: "No se encontraron aplicaciones"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: Theme.fgMuted
            }
        }
    }
}
