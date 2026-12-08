import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services

FocusScope {
    id: root

    property string query: ""
    readonly property color accentColor: Theme.accent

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
            if (id.indexOf(q) !== -1 || name.indexOf(q) !== -1) {
                out.push(t)
            }
        }
        return out
    }

    function selectActiveTheme() {
        if (filteredThemes.length === 0) {
            carousel.currentIndex = -1
            return
        }
        let targetIdx = 0
        for (let i = 0; i < filteredThemes.length; i++) {
            if (filteredThemes[i].id === Config.activeTheme) {
                targetIdx = i
                break
            }
        }
        carousel.currentIndex = targetIdx
        Qt.callLater(() => {
            if (carousel.count > 0 && targetIdx < carousel.count) {
                carousel.positionViewAtIndex(targetIdx, ListView.Center)
            }
        })
    }

    onQueryChanged: {
        carousel.currentIndex = filteredThemes.length > 0 ? 0 : -1
        if (carousel.count > 0) {
            Qt.callLater(() => {
                if (carousel.count > 0 && carousel.currentIndex === 0) {
                    carousel.positionViewAtIndex(0, ListView.Center)
                }
            })
        }
    }

    onFilteredThemesChanged: {
        if (filteredThemes.length === 0) {
            carousel.currentIndex = -1
        } else if (carousel.currentIndex < 0 || carousel.currentIndex >= filteredThemes.length) {
            selectActiveTheme()
        }
    }

    function focusInput() {
        Qt.callLater(() => {
            if (root.enabled && root.visible) {
                searchInput.forceActiveFocus()
            }
        })
    }

    onEnabledChanged: {
        if (enabled) {
            Services.ThemeWallpaperService.refreshAll()
            searchInput.text = ""
            query = ""
            selectActiveTheme()
            focusInput()
        }
    }

    onVisibleChanged: {
        if (visible && enabled) {
            focusInput()
        }
    }

    function moveSelection(delta) {
        if (filteredThemes.length === 0) return
        const base = carousel.currentIndex < 0 ? 0 : carousel.currentIndex
        const next = Math.max(0, Math.min(filteredThemes.length - 1, base + delta))
        carousel.currentIndex = next
    }

    function applySelected() {
        if (filteredThemes.length === 0) return
        const idx = Math.max(0, Math.min(carousel.currentIndex, filteredThemes.length - 1))
        const t = filteredThemes[idx]
        if (t && t.id) {
            Services.ThemeWallpaperService.applyTheme(t.id)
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
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 10

        // Top header: clean search input + counter
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: "󰍉"
                font.family: Theme.iconFontFamily
                font.pixelSize: 14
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
                    text: Core.I18n.tr("Buscar temas...", "Search themes...")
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
                    selectionColor: root.accentColor
                    selectedTextColor: Theme.accentFg
                    clip: true

                    cursorDelegate: Rectangle {
                        width: 2
                        color: root.accentColor
                        visible: searchInput.activeFocus && searchInput.cursorVisible
                    }

                    onTextChanged: root.query = text

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            Core.ShellState.close()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
                            root.moveSelection(-1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                            root.moveSelection(1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.applySelected()
                            event.accepted = true
                        }
                    }
                }
            }

            Text {
                text: root.filteredThemes.length > 0 && carousel.currentIndex >= 0
                    ? ((carousel.currentIndex + 1) + "/" + root.filteredThemes.length)
                    : "0/0"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.weekdayMuted
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredThemes.length === 0

            Text {
                anchors.centerIn: parent
                text: Core.I18n.tr("Sin temas encontrados", "No themes found")
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.weekdayMuted
            }
        }

        // Centered horizontal theme carousel with lateral soft fades
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredThemes.length > 0
            clip: true

            ListView {
                id: carousel
                anchors.fill: parent
                orientation: ListView.Horizontal
                spacing: 14
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: Math.max(0, (width - 166) / 2)
                preferredHighlightEnd: Math.min(width, (width + 166) / 2)
                highlightMoveDuration: Config.reducedMotion ? 80 : 320
                currentIndex: 0
                model: root.filteredThemes

                delegate: Item {
                    id: cardSlot
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: ListView.isCurrentItem
                    readonly property bool isActiveTheme: modelData.id === Config.activeTheme

                    width: 166
                    height: carousel.height

                    Rectangle {
                        id: themeCard
                        anchors.centerIn: parent
                        width: 166
                        height: 102
                        radius: 14
                        color: cardSlot.modelData.cardBg || Theme.surface
                        scale: cardSlot.isSelected ? 1.06 : 0.94
                        opacity: cardSlot.isSelected ? 1.0 : 0.72
                        border.width: cardSlot.isSelected ? 2 : 1
                        border.color: cardSlot.isSelected ? root.accentColor : Theme.border

                        Behavior on scale {
                            enabled: !Config.reducedMotion
                            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                        }

                        Behavior on opacity {
                            enabled: !Config.reducedMotion
                            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                        }

                        // Active theme dot indicator (top-right inner corner)
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 10
                            anchors.rightMargin: 10
                            width: 6
                            height: 6
                            radius: 3
                            color: root.accentColor
                            opacity: 0.85
                            visible: cardSlot.isActiveTheme
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: parent.width - 20
                            spacing: 14

                            // 6 palette preview circles (13x13, radius: 6.5, spacing: 5)
                            Row {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 5

                                Repeater {
                                    model: cardSlot.modelData.preview || cardSlot.modelData.colors || []

                                    Rectangle {
                                        required property string modelData
                                        width: 13
                                        height: 13
                                        radius: 6.5
                                        color: modelData
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: cardSlot.modelData.id || cardSlot.modelData.name || ""
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: cardSlot.isSelected ? Font.DemiBold : Font.Medium
                                color: cardSlot.modelData.fg || Theme.fg
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (cardSlot.isSelected) {
                                    root.applySelected()
                                } else {
                                    carousel.currentIndex = cardSlot.index
                                }
                            }
                            onDoubleClicked: {
                                carousel.currentIndex = cardSlot.index
                                root.applySelected()
                            }
                        }
                    }
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (event) => {
                    if (event.angleDelta.y > 0 || event.angleDelta.x > 0) {
                        root.moveSelection(-1)
                    } else if (event.angleDelta.y < 0 || event.angleDelta.x < 0) {
                        root.moveSelection(1)
                    }
                }
            }

            // Left soft fade
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 56
                z: 5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#FF000000" }
                    GradientStop { position: 1.0; color: "#00000000" }
                }
            }

            // Right soft fade
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 56
                z: 5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#00000000" }
                    GradientStop { position: 1.0; color: "#FF000000" }
                }
            }
        }

        // Bottom footer
        RowLayout {
            Layout.fillWidth: true

            Item { Layout.fillWidth: true }

            Text {
                text: "Enter para aplicar"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.weekdayMuted
            }
        }
    }
}
