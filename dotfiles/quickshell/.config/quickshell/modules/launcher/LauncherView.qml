import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services

FocusScope {
    id: root

    property string query: ""

    readonly property var filteredApps: Services.LauncherService.filterAndSortApps(query)

    readonly property int effectiveRowHeight: Config.launcherShowDescriptions
        ? Math.max(48, (Config.launcherShowIcons ? Config.launcherIconSize : 24) + 24)
        : Math.max(38, (Config.launcherShowIcons ? Config.launcherIconSize : 20) + 14)

    readonly property int desiredHeight: {
        const headerH = 50 // 16 top + 22 input + 12 bottom
        const dividerH = 1 + 8
        const bottomPad = 10
        if (filteredApps.length === 0) {
            return headerH + dividerH + 88 + bottomPad
        }
        const rows = Math.min(Config.launcherMaxVisible, filteredApps.length)
        const listH = rows * effectiveRowHeight + Math.max(0, rows - 1) * 4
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
        if (Config.launcherClearOnClose) {
            searchInput.text = ""
            query = ""
        }
        appList.currentIndex = filteredApps.length > 0 ? 0 : -1
        appList.positionViewAtBeginning()
        focusInput()
    }

    onEnabledChanged: {
        if (enabled) {
            activateLauncher()
        } else if (Config.launcherClearOnClose) {
            searchInput.text = ""
            query = ""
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
        if (app) {
            Services.LauncherService.launchApp(app)
        }
        Core.ShellState.close()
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
                    font.italic: false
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
                        text: Core.I18n.tr("Buscar...", "Search...")
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.italic: false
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
                        font.italic: false
                        color: Theme.colors.fg
                        selectionColor: Theme.colors.accent
                        selectedTextColor: Theme.colors.accentFg
                        clip: true

                        cursorDelegate: Rectangle {
                            width: 2
                            color: Theme.colors.accent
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
            color: Theme.colors.border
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
                readonly property int badgeSize: Config.launcherIconSize + (Config.launcherShowDescriptions ? 8 : 6)
                readonly property string resolvedIcon: (Config.launcherShowIcons && modelData.icon && modelData.icon !== "")
                    ? Quickshell.iconPath(modelData.icon, true)
                    : ""

                width: appList.width
                height: root.effectiveRowHeight
                radius: 14
                color: isSelected
                    ? Theme.colors.surfaceHover
                    : (rowMouse.containsMouse ? Theme.colors.surface : "transparent")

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
                    height: Math.min(26, Math.max(16, root.effectiveRowHeight - 18))
                    radius: 1.5
                    color: Theme.colors.accent
                    visible: appRow.isSelected
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12

                    // Rounded app icon badge
                    Rectangle {
                        visible: Config.launcherShowIcons
                        Layout.preferredWidth: appRow.badgeSize
                        Layout.preferredHeight: appRow.badgeSize
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.max(7, Math.round(appRow.badgeSize * 0.26))
                        color: appRow.isSelected ? Theme.colors.border : Theme.colors.surface

                        IconImage {
                            id: appIconImg
                            anchors.centerIn: parent
                            implicitSize: Config.launcherIconSize
                            width: Config.launcherIconSize
                            height: Config.launcherIconSize
                            asynchronous: true
                            mipmap: true
                            backer.cache: false
                            visible: Config.launcherShowIcons && appRow.resolvedIcon !== "" && status === Image.Ready
                            source: Config.launcherShowIcons ? appRow.resolvedIcon : ""
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: Config.launcherShowIcons && !appIconImg.visible
                            text: "󰣆"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Math.max(12, Math.round(Config.launcherIconSize * 0.62))
                            font.italic: false
                            color: Theme.colors.fgMuted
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
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: Config.launcherShowDescriptions && text.length > 0
                            text: appRow.descText
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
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
                text: Core.I18n.tr("Sin aplicaciones encontradas", "No applications found")
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.italic: false
                color: Theme.weekdayMuted
            }
        }
    }
}
