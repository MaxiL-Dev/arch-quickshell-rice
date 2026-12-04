import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

FocusScope {
    id: root

    property string query: ""

    // Retain DesktopEntries model so applications stay populated immediately
    readonly property var _appsModel: DesktopEntries.applications

    readonly property var filteredApps: {
        const q = query.trim().toLowerCase()
        const all = DesktopEntries.applications ? DesktopEntries.applications.values : []
        const matches = []

        for (let i = 0; i < all.length; i++) {
            const app = all[i]
            if (!app || app.noDisplay) continue

            const name = app.name || app.id || ""
            const nameLower = name.toLowerCase()

            if (q === "") {
                matches.push({ entry: app, rank: 0, sortName: nameLower })
                continue
            }

            if (nameLower.startsWith(q)) {
                matches.push({ entry: app, rank: 0, sortName: nameLower })
                continue
            }

            if (nameLower.indexOf(q) !== -1) {
                matches.push({ entry: app, rank: 1, sortName: nameLower })
                continue
            }

            const generic = (app.genericName || "").toLowerCase()
            const comment = (app.comment || "").toLowerCase()
            const kwList = app.keywords || []
            let kwJoined = ""
            for (let k = 0; k < kwList.length; k++) {
                kwJoined += " " + String(kwList[k]).toLowerCase()
            }

            if (generic.indexOf(q) !== -1 || comment.indexOf(q) !== -1 || kwJoined.indexOf(q) !== -1) {
                matches.push({ entry: app, rank: 2, sortName: nameLower })
            }
        }

        matches.sort((a, b) => {
            if (a.rank !== b.rank) return a.rank - b.rank
            return a.sortName.localeCompare(b.sortName)
        })

        const out = []
        for (let i = 0; i < matches.length; i++) {
            out.push(matches[i].entry)
        }
        return out
    }

    readonly property int desiredHeight: {
        const headerH = 50 // 16 top + 22 input + 12 bottom
        const dividerH = 1 + 8
        const bottomPad = 10
        if (filteredApps.length === 0) {
            return headerH + dividerH + 88 + bottomPad
        }
        const rows = Math.min(Config.launcherVisibleRows, filteredApps.length)
        const listH = rows * Config.launcherRowHeight + Math.max(0, rows - 1) * 4
        return headerH + dividerH + listH + bottomPad
    }

    function focusInput() {
        Qt.callLater(() => {
            if (root.enabled && root.visible) {
                searchInput.forceActiveFocus()
            }
        })
    }

    function activateLauncher() {
        searchInput.text = ""
        query = ""
        appList.currentIndex = 0
        appList.positionViewAtBeginning()
        focusInput()
    }

    onEnabledChanged: {
        if (enabled) {
            activateLauncher()
        }
    }

    onVisibleChanged: {
        if (visible && enabled) {
            focusInput()
        }
    }

    onQueryChanged: {
        appList.currentIndex = filteredApps.length > 0 ? 0 : -1
        appList.positionViewAtBeginning()
    }

    onFilteredAppsChanged: {
        if (filteredApps.length === 0) {
            appList.currentIndex = -1
        } else if (appList.currentIndex < 0 || appList.currentIndex >= filteredApps.length) {
            appList.currentIndex = 0
        }
    }

    function moveSelection(delta) {
        if (filteredApps.length === 0) return
        const base = appList.currentIndex < 0 ? 0 : appList.currentIndex
        const next = (base + delta + filteredApps.length) % filteredApps.length
        appList.currentIndex = next
        appList.positionViewAtIndex(next, ListView.Contain)
    }

    function launchSelected() {
        if (filteredApps.length === 0) return
        const idx = Math.max(0, Math.min(appList.currentIndex, filteredApps.length - 1))
        const app = filteredApps[idx]
        Core.ShellState.close()
        if (!app) return

        if (app.runInTerminal && app.command && app.command.length > 0) {
            Quickshell.execDetached(["foot"].concat(app.command))
            return
        }

        try {
            app.execute()
        } catch (e) {
            if (app.execString && app.execString !== "") {
                const cleaned = app.execString.replace(/%[fFuUdDnNickvm]/g, "").trim()
                if (cleaned !== "") {
                    Hyprland.dispatch(
                        Hyprland.usingLua
                            ? `hl.dsp.exec_cmd(${JSON.stringify(cleaned)})`
                            : `exec ${cleaned}`
                    )
                }
            }
        }
    }

    // Absorb left-clicks on empty card background; right-clicks pass to TapHandler
    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
        onClicked: searchInput.forceActiveFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Top search bar (padding: 16px top, 18px sides, 12px bottom)
        Item {
            Layout.fillWidth: true
            implicitHeight: 50

            RowLayout {
                anchors.fill: parent
                anchors.topMargin: 16
                anchors.bottomMargin: 12
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 12

                Text {
                    text: "󰍉"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 15
                    color: Theme.weekdayMuted
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 22

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        visible: searchInput.text.length === 0
                        text: "Buscar..."
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        color: Theme.weekdayMuted
                    }

                    TextInput {
                        id: searchInput
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        focus: root.enabled
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        color: Theme.fg
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.accentFg
                        clip: true

                        cursorDelegate: Rectangle {
                            width: 2
                            color: Theme.accent
                            visible: searchInput.activeFocus && searchInput.cursorVisible
                        }

                        onTextChanged: root.query = text

                        Keys.onPressed: (event) => {
                            const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
                            if (event.key === Qt.Key_Escape) {
                                Core.ShellState.close()
                                event.accepted = true
                            } else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_P)) {
                                root.moveSelection(-1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_N)) {
                                root.moveSelection(1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.launchSelected()
                                event.accepted = true
                            }
                        }
                    }
                }
            }
        }

        // Thin horizontal divider
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.bottomMargin: 8
            implicitHeight: 1
            color: Theme.border
        }

        // Applications list
        ListView {
            id: appList
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.bottomMargin: 10
            visible: root.filteredApps.length > 0
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            highlightFollowsCurrentItem: false
            currentIndex: 0
            model: root.filteredApps

            delegate: Rectangle {
                id: appRow
                required property var modelData
                required property int index

                readonly property bool isSelected: ListView.isCurrentItem
                readonly property string descText: modelData.comment || modelData.genericName || ""
                readonly property string resolvedIcon: (modelData.icon && modelData.icon !== "")
                    ? Quickshell.iconPath(modelData.icon, true)
                    : ""

                width: appList.width
                height: Config.launcherRowHeight
                radius: 14
                color: isSelected
                    ? Theme.surfaceHover
                    : (rowMouse.containsMouse ? Theme.surface : "transparent")

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
                }

                // Inner left accent bar on selected row
                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: 26
                    radius: 1.5
                    color: Theme.accent
                    visible: appRow.isSelected
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12

                    // Rounded app icon badge (34x34, radius: 9)
                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        Layout.alignment: Qt.AlignVCenter
                        radius: 9
                        color: appRow.isSelected ? Theme.border : Theme.surface

                        IconImage {
                            id: appIconImg
                            anchors.centerIn: parent
                            implicitSize: 22
                            visible: appRow.resolvedIcon !== "" && status === Image.Ready
                            source: appRow.resolvedIcon
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !appIconImg.visible
                            text: "󰣆"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 16
                            color: Theme.fgMuted
                        }
                    }

                    // Vertically centered title + optional description
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: appRow.modelData.name || appRow.modelData.id
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: appRow.descText
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.fgMuted
                        }
                    }
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: appList.currentIndex = appRow.index
                    onClicked: {
                        appList.currentIndex = appRow.index
                        root.launchSelected()
                    }
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.bottomMargin: 10
            visible: root.filteredApps.length === 0

            Text {
                anchors.centerIn: parent
                text: "Sin aplicaciones encontradas"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.weekdayMuted
            }
        }
    }
}
