import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    property string query: ""
    property int selectedIndex: 0

    readonly property var filteredThemes: {
        const q = query.trim().toLowerCase()
        const all = Services.ThemeWallpaperService.themes || []
        if (q === "") return all
        const out = []
        for (let i = 0; i < all.length; i++) {
            const t = all[i]
            if (!t) continue
            const name = (t.name || "").toLowerCase()
            const id = (t.id || "").toLowerCase()
            if (name.includes(q) || id.includes(q)) {
                out.push(t)
            }
        }
        return out
    }

    onQueryChanged: selectedIndex = 0

    onFilteredThemesChanged: {
        if (selectedIndex >= filteredThemes.length) {
            selectedIndex = Math.max(0, filteredThemes.length - 1)
        }
    }

    onVisibleChanged: {
        if (visible) {
            Services.ThemeWallpaperService.refreshAll()
            query = ""
            searchBox.clear()
            const idx = filteredThemes.findIndex(t => t.id === Config.activeTheme)
            selectedIndex = idx >= 0 ? idx : 0
            Qt.callLater(() => {
                carousel.positionViewAtIndex(selectedIndex, ListView.Center)
                searchBox.focusInput()
            })
        }
    }

    function moveSelection(delta) {
        if (filteredThemes.length === 0) return
        selectedIndex = (selectedIndex + delta + filteredThemes.length) % filteredThemes.length
        carousel.positionViewAtIndex(selectedIndex, ListView.Center)
    }

    function applySelected() {
        if (filteredThemes.length === 0) return
        const idx = Math.max(0, Math.min(selectedIndex, filteredThemes.length - 1))
        const t = filteredThemes[idx]
        if (t && t.id) {
            Services.ThemeWallpaperService.applyTheme(t.id)
        }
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
                implicitHeight: 36
                icon: "󰏘"
                placeholder: "Search themes..."
                onTextChanged: root.query = text
                onEscapePressed: Core.ShellState.close()
                onLeftPressed: root.moveSelection(-1)
                onRightPressed: root.moveSelection(1)
                onUpPressed: root.moveSelection(-1)
                onDownPressed: root.moveSelection(1)
                onAccepted: root.applySelected()
            }

            Text {
                text: root.filteredThemes.length > 0
                    ? ((root.selectedIndex + 1) + "/" + root.filteredThemes.length)
                    : "0/0"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
            }
        }

        ListView {
            id: carousel
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredThemes.length > 0
            orientation: ListView.Horizontal
            spacing: 10
            clip: true
            model: root.filteredThemes

            delegate: Rectangle {
                id: card
                required property var modelData
                required property int index

                readonly property bool isSelected: index === root.selectedIndex
                readonly property bool isActiveTheme: modelData.id === Config.activeTheme

                width: 156
                height: carousel.height
                radius: Theme.radiusMd
                color: isSelected ? Theme.surfaceHover : Theme.surface
                border.width: isSelected || isActiveTheme ? 2 : 1
                border.color: isSelected ? Theme.accent : (isActiveTheme ? Theme.success : Theme.border)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: card.modelData.name || card.modelData.id
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: Theme.fg
                        }

                        Text {
                            visible: card.isActiveTheme
                            text: "󰄬"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSizeSm
                            color: Theme.success
                        }
                    }

                    // 6 color preview circles
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 6

                        Repeater {
                            model: card.modelData.colors || []

                            Rectangle {
                                required property string modelData
                                width: 16
                                height: 16
                                radius: 8
                                color: modelData
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.16)
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: card.isActiveTheme ? "Activo" : "Enter / Clic"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        color: card.isActiveTheme ? Theme.success : Theme.fgMuted
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = card.index
                    onClicked: {
                        root.selectedIndex = card.index
                        root.applySelected()
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredThemes.length === 0

            Text {
                anchors.centerIn: parent
                text: "Sin temas coincidentes"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: Theme.fgMuted
            }
        }
    }
}
