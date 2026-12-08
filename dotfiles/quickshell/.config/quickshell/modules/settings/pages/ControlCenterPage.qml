import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import "../components"
import "../../controlcenter/ControlCenterCatalog.js" as Catalog

Item {
    id: root

    property string activeProfile: "normal" // "normal" | "game"
    property bool dragActive: false
    property string dragSource: "" // "catalog" | "canvas"
    property string dragModuleId: ""
    property int dragFromIndex: -1
    property real ghostX: 0
    property real ghostY: 0
    property bool dragInsideCanvas: false
    property int dropInsertIndex: -1
    property rect dropIndicatorRect: Qt.rect(0, 0, 0, 0)

    readonly property var activeModuleIds: (activeProfile === "game" && Config.ccSeparateGameMode)
        ? Config.ccGameModeModules
        : Config.ccNormalModules
    readonly property var packedRows: Catalog.packRows(activeModuleIds)

    width: parent ? parent.width : 640
    implicitHeight: pageCol.implicitHeight

    Connections {
        target: Config
        function onCcSeparateGameModeChanged() {
            if (!Config.ccSeparateGameMode && root.activeProfile === "game") {
                root.activeProfile = "normal"
            }
        }
    }

    function setActiveModules(jsArr) {
        if (activeProfile === "game" && Config.ccSeparateGameMode) {
            Config.ccGameModeModules = jsArr
        } else {
            Config.ccNormalModules = jsArr
        }
        Config.save()
    }

    function addModule(id, insertIdx) {
        if (!Catalog.isValidId(id)) return
        const arr = Catalog.toJsArray(activeModuleIds)
        if (arr.indexOf(id) !== -1) return
        const idx = insertIdx !== undefined && insertIdx >= 0
            ? Math.min(arr.length, insertIdx)
            : arr.length
        arr.splice(idx, 0, id)
        setActiveModules(arr)
    }

    function moveModule(fromIdx, toIdx) {
        const arr = Catalog.toJsArray(activeModuleIds)
        if (fromIdx < 0 || fromIdx >= arr.length) return
        const clampedTo = Math.max(0, Math.min(arr.length, toIdx))
        const item = arr.splice(fromIdx, 1)[0]
        const adjusted = clampedTo > fromIdx ? clampedTo - 1 : clampedTo
        arr.splice(adjusted, 0, item)
        setActiveModules(arr)
    }

    function removeModuleAt(idx) {
        const arr = Catalog.toJsArray(activeModuleIds)
        if (idx < 0 || idx >= arr.length) return
        arr.splice(idx, 1)
        setActiveModules(arr)
    }

    function copyFromNormal() {
        Config.ccGameModeModules = Catalog.toJsArray(Config.ccNormalModules)
        Config.save()
    }

    function beginDrag(source, moduleId, fromIndex, overlayX, overlayY) {
        dragSource = source
        dragModuleId = moduleId
        dragFromIndex = fromIndex
        ghostX = overlayX
        ghostY = overlayY
        dragActive = true
        updateDropTarget(overlayX, overlayY)
    }

    function updateDrag(overlayX, overlayY) {
        if (!dragActive) return
        ghostX = overlayX
        ghostY = overlayY
        updateDropTarget(overlayX, overlayY)
    }

    function finishDrag() {
        if (!dragActive) return
        const src = dragSource
        const modId = dragModuleId
        const fromIdx = dragFromIndex
        const inside = dragInsideCanvas
        const targetIdx = dropInsertIndex

        dragActive = false
        dragSource = ""
        dragModuleId = ""
        dragFromIndex = -1
        dragInsideCanvas = false
        dropInsertIndex = -1

        if (src === "catalog") {
            if (inside) {
                addModule(modId, targetIdx >= 0 ? targetIdx : activeModuleIds.length)
            }
        } else if (src === "canvas") {
            if (!inside) {
                removeModuleAt(fromIdx)
            } else if (targetIdx >= 0) {
                moveModule(fromIdx, targetIdx)
            }
        }
    }

    function cancelDrag() {
        dragActive = false
        dragSource = ""
        dragModuleId = ""
        dragFromIndex = -1
        dragInsideCanvas = false
        dropInsertIndex = -1
    }

    function updateDropTarget(overlayX, overlayY) {
        const p = dragOverlay.mapToItem(canvasSurface, overlayX, overlayY)
        const inside = p.x >= -14 && p.x <= canvasSurface.width + 14 && p.y >= -14 && p.y <= canvasSurface.height + 14
        dragInsideCanvas = inside
        if (!inside) {
            dropInsertIndex = -1
            return
        }

        const totalMods = activeModuleIds.length
        if (totalMods === 0) {
            dropInsertIndex = 0
            dropIndicatorRect = Qt.rect(0, 12, Math.max(40, canvasItemsCol.width), 3)
            return
        }

        const cp = dragOverlay.mapToItem(canvasItemsCol, overlayX, overlayY)
        const rowCount = canvasRowRepeater.count
        if (rowCount === 0) {
            dropInsertIndex = totalMods
            dropIndicatorRect = Qt.rect(0, 0, Math.max(40, canvasItemsCol.width), 3)
            return
        }

        // Find closest row vertically
        let chosenRowItem = null
        let bestRowDist = 1e9
        for (let r = 0; r < rowCount; r++) {
            const rowItem = canvasRowRepeater.itemAt(r)
            if (!rowItem) continue
            const rowTop = rowItem.y
            const rowBottom = rowItem.y + rowItem.height
            let dist = 0
            if (cp.y < rowTop) dist = rowTop - cp.y
            else if (cp.y > rowBottom) dist = cp.y - rowBottom
            if (dist < bestRowDist) {
                bestRowDist = dist
                chosenRowItem = rowItem
            }
        }

        if (!chosenRowItem) {
            dropInsertIndex = totalMods
            dropIndicatorRect = Qt.rect(0, canvasItemsCol.height, canvasItemsCol.width, 3)
            return
        }

        const rowTop = chosenRowItem.y
        const rowH = chosenRowItem.height
        const rowData = chosenRowItem.rowModel
        const items = rowData ? rowData.items : []
        if (!items || items.length === 0) {
            dropInsertIndex = totalMods
            dropIndicatorRect = Qt.rect(0, rowTop, canvasItemsCol.width, 3)
            return
        }

        // Block row: insert above or below
        if (rowData.hasBlocks) {
            const firstIdx = items[0].moduleIndex
            const lastIdx = items[items.length - 1].moduleIndex
            if (cp.y < rowTop + rowH * 0.5) {
                dropInsertIndex = firstIdx
                dropIndicatorRect = Qt.rect(0, Math.max(0, rowTop - 4), canvasItemsCol.width, 3)
            } else {
                dropInsertIndex = lastIdx + 1
                dropIndicatorRect = Qt.rect(0, rowTop + rowH + 2, canvasItemsCol.width, 3)
            }
            return
        }

        // If cursor is clearly in vertical gap above first or below last row
        if (cp.y < rowTop - 2) {
            dropInsertIndex = items[0].moduleIndex
            dropIndicatorRect = Qt.rect(0, Math.max(0, rowTop - 4), canvasItemsCol.width, 3)
            return
        }
        if (cp.y > rowTop + rowH + 2) {
            dropInsertIndex = items[items.length - 1].moduleIndex + 1
            dropIndicatorRect = Qt.rect(0, rowTop + rowH + 2, canvasItemsCol.width, 3)
            return
        }

        // Mixed / pill / button row: find closest slot horizontally
        const slotRepeater = chosenRowItem.slotRepeaterRef
        let bestIdx = items[items.length - 1].moduleIndex + 1
        let barX = canvasItemsCol.width - 3
        let bestXDist = 1e9

        for (let c = 0; c < items.length; c++) {
            const slotObj = slotRepeater ? slotRepeater.itemAt(c) : null
            if (!slotObj) continue
            const slotPos = slotObj.mapToItem(canvasItemsCol, 0, 0)
            const leftDist = Math.abs(cp.x - slotPos.x)
            const rightDist = Math.abs(cp.x - (slotPos.x + slotObj.width))
            if (leftDist < bestXDist) {
                bestXDist = leftDist
                bestIdx = items[c].moduleIndex
                barX = Math.max(0, slotPos.x - 4)
            }
            if (rightDist < bestXDist) {
                bestXDist = rightDist
                bestIdx = items[c].moduleIndex + 1
                barX = Math.min(canvasItemsCol.width - 3, slotPos.x + slotObj.width + 2)
            }
        }

        dropInsertIndex = bestIdx
        dropIndicatorRect = Qt.rect(barX, rowTop + 2, 3, Math.max(24, rowH - 4))
    }

    ColumnLayout {
        id: pageCol
        width: parent.width
        spacing: 14

        SettingsHeroCard {
            icon: "󰕍"
            title: Core.I18n.tr("Centro de Control", "Control Center")
            subtitle: Core.I18n.tr("Personalizá los módulos para Modo Normal y Modo Juego arrastrando y soltando.",
                                   "Customize modules for Normal Mode and Game Mode via drag and drop.")
        }

        // Profile selector & quick layout actions
        SettingsGroup {
            title: Core.I18n.tr("Perfiles de diseño", "Layout profiles")

            SettingsToggleRow {
                label: Core.I18n.tr("Usar diseño independiente en Modo Juego", "Use separate layout in Game Mode")
                description: Core.I18n.tr("Si está desactivado, el Modo Juego usará el mismo diseño que el Modo Normal.",
                                          "When disabled, Game Mode uses the same layout as Normal Mode.")
                checked: Config.ccSeparateGameMode
                onToggled: (next) => {
                    Config.ccSeparateGameMode = next
                    Config.save()
                }
            }

            // Segmented profile tabs + Copy / Reset layout buttons
            Item {
                Layout.fillWidth: true
                implicitHeight: 54

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    height: 1
                    color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
                }

                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 10

                    // Segmented profile tabs
                    Rectangle {
                        implicitWidth: tabsRow.implicitWidth + 6
                        implicitHeight: 30
                        radius: 10
                        color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)

                        RowLayout {
                            id: tabsRow
                            anchors.centerIn: parent
                            spacing: 3

                            Repeater {
                                model: [
                                    { id: "normal", label: Core.I18n.tr("Modo Normal", "Normal Mode"), enabled: true },
                                    { id: "game", label: Core.I18n.tr("Modo Juego", "Game Mode"), enabled: Config.ccSeparateGameMode }
                                ]

                                Rectangle {
                                    id: profTab
                                    required property var modelData
                                    readonly property bool selected: root.activeProfile === modelData.id

                                    implicitWidth: profTabTxt.implicitWidth + 18
                                    implicitHeight: 24
                                    radius: 8
                                    opacity: modelData.enabled ? 1.0 : 0.42
                                    color: profTab.selected
                                        ? Theme.colors.accent
                                        : (profTabMouse.containsMouse && modelData.enabled
                                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)
                                            : "transparent")

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: profTabTxt
                                        anchors.centerIn: parent
                                        text: profTab.modelData.label
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: profTab.selected ? Font.DemiBold : Font.Medium
                                        font.italic: false
                                        color: profTab.selected ? Theme.colors.accentFg : Theme.colors.fg
                                    }

                                    MouseArea {
                                        id: profTabMouse
                                        anchors.fill: parent
                                        enabled: profTab.modelData.enabled
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.activeProfile = profTab.modelData.id
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Copy from Normal (visible in Game Mode tab)
                    Rectangle {
                        visible: root.activeProfile === "game" && Config.ccSeparateGameMode
                        implicitWidth: copyTxt.implicitWidth + 18
                        implicitHeight: 28
                        radius: 8
                        color: copyMouse.containsMouse
                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)

                        Text {
                            id: copyTxt
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Copiar desde Normal", "Copy from Normal")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        MouseArea {
                            id: copyMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.copyFromNormal()
                        }
                    }

                    // Reset layout button
                    Rectangle {
                        implicitWidth: resetLayTxt.implicitWidth + 18
                        implicitHeight: 28
                        radius: 8
                        color: resetLayMouse.containsMouse
                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)

                        Text {
                            id: resetLayTxt
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Restablecer diseño", "Reset layout")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        MouseArea {
                            id: resetLayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Config.resetControlCenterLayout(root.activeProfile === "game" && Config.ccSeparateGameMode)
                        }
                    }
                }
            }
        }

        // 2-Column Visual Drag-and-Drop Builder
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            // Left Column (~230px): Catalog of 15 submodules
            Rectangle {
                Layout.preferredWidth: 230
                Layout.minimumWidth: 220
                Layout.maximumWidth: 236
                Layout.alignment: Qt.AlignTop
                implicitHeight: catalogCol.implicitHeight + 24
                radius: 14
                color: Theme.colors.surface

                ColumnLayout {
                    id: catalogCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: Core.I18n.tr("Submódulos (15)", "Submodules (15)")
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: Theme.colors.fg
                    }

                    Repeater {
                        model: Catalog.CATEGORIES

                        ColumnLayout {
                            id: catSection
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                Layout.fillWidth: true
                                text: Catalog.catTitle(catSection.modelData, Core.I18n.isEn)
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            Repeater {
                                model: Catalog.modulesForCategory(catSection.modelData.id)

                                Rectangle {
                                    id: catItem
                                    required property var modelData
                                    readonly property bool isUsed: Catalog.containsModule(root.activeModuleIds, modelData.id)

                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: 9
                                    opacity: isUsed ? 0.45 : 1.0
                                    color: (!isUsed && catDragMouse.containsMouse)
                                        ? Theme.colors.surfaceHover
                                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.04)
                                    border.width: 1
                                    border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 6
                                        spacing: 7

                                        Text {
                                            text: catItem.modelData.icon
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 13
                                            font.italic: false
                                            color: catItem.isUsed ? Theme.colors.fgMuted : Theme.colors.accent
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: Catalog.modTitle(catItem.modelData, Core.I18n.isEn)
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            font.italic: false
                                            color: Theme.colors.fg
                                        }

                                        Text {
                                            visible: catItem.isUsed
                                            text: Core.I18n.tr("Activo", "Active")
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                            font.italic: false
                                            color: Theme.colors.fgMuted
                                        }

                                        Rectangle {
                                            visible: !catItem.isUsed
                                            Layout.preferredWidth: 22
                                            Layout.preferredHeight: 22
                                            radius: 6
                                            z: 3
                                            color: addBtnMouse.containsMouse
                                                ? Theme.colors.accent
                                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                                            Text {
                                                anchors.centerIn: parent
                                                text: "+"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 13
                                                font.weight: Font.DemiBold
                                                font.italic: false
                                                color: addBtnMouse.containsMouse ? Theme.colors.accentFg : Theme.colors.fg
                                            }

                                            MouseArea {
                                                id: addBtnMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                acceptedButtons: Qt.LeftButton
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.addModule(catItem.modelData.id)
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: catDragMouse
                                        anchors.fill: parent
                                        anchors.rightMargin: catItem.isUsed ? 0 : 28
                                        enabled: !catItem.isUsed
                                        hoverEnabled: true
                                        preventStealing: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: enabled ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor

                                        property point pressPos: Qt.point(0, 0)
                                        property bool startedDrag: false

                                        onPressed: (mouse) => {
                                            pressPos = Qt.point(mouse.x, mouse.y)
                                            startedDrag = false
                                        }
                                        onPositionChanged: (mouse) => {
                                            if (!pressed) return
                                            if (!startedDrag) {
                                                const dx = mouse.x - pressPos.x
                                                const dy = mouse.y - pressPos.y
                                                if (dx * dx + dy * dy >= 36) {
                                                    startedDrag = true
                                                    const ov = catDragMouse.mapToItem(dragOverlay, mouse.x, mouse.y)
                                                    root.beginDrag("catalog", catItem.modelData.id, -1, ov.x, ov.y)
                                                }
                                            } else {
                                                const ov = catDragMouse.mapToItem(dragOverlay, mouse.x, mouse.y)
                                                root.updateDrag(ov.x, ov.y)
                                            }
                                        }
                                        onReleased: {
                                            if (startedDrag) {
                                                root.finishDrag()
                                                startedDrag = false
                                            }
                                        }
                                        onCanceled: {
                                            if (startedDrag) {
                                                root.cancelDrag()
                                                startedDrag = false
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Right Column (~410px): Interactive OLED Canvas
            Rectangle {
                id: canvasSurface
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                implicitHeight: Math.max(360, canvasInnerCol.implicitHeight + 28)
                radius: 22
                color: "#000000"
                border.width: 1
                border.color: (root.dragActive && root.dragInsideCanvas)
                    ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.55)
                    : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                Behavior on border.color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                ColumnLayout {
                    id: canvasInnerCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: (root.activeProfile === "game" && Config.ccSeparateGameMode)
                                ? Core.I18n.tr("Vista previa · Modo Juego", "Preview · Game Mode")
                                : Core.I18n.tr("Vista previa · Modo Normal", "Preview · Normal Mode")
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        Text {
                            text: root.activeModuleIds.length + Core.I18n.tr(" módulos", " modules")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }
                    }

                    // Empty canvas prompt
                    Item {
                        visible: root.packedRows.length === 0
                        Layout.fillWidth: true
                        implicitHeight: 280

                        Text {
                            anchors.centerIn: parent
                            width: Math.min(280, parent.width - 24)
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: Core.I18n.tr("Arrastrá submódulos desde la izquierda para armar tu Centro de Control", "Drag submodules from the left to build your Control Center")
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }
                    }

                    // Packed live preview rows container
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: canvasItemsCol.implicitHeight
                        visible: root.packedRows.length > 0

                        ColumnLayout {
                            id: canvasItemsCol
                            width: parent.width
                            spacing: 8

                            Repeater {
                                id: canvasRowRepeater
                                model: root.packedRows

                                RowLayout {
                                    id: previewRow
                                    required property var modelData
                                    readonly property var rowModel: modelData
                                    readonly property alias slotRepeaterRef: previewSlotRepeater

                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        id: previewSlotRepeater
                                        model: previewRow.modelData.items

                                        Rectangle {
                                            id: previewMod
                                            required property var modelData
                                            readonly property var def: modelData.def
                                            readonly property int modIdx: modelData.moduleIndex
                                            readonly property bool isDraggingThis: root.dragActive && root.dragSource === "canvas" && root.dragFromIndex === modIdx

                                            Layout.fillWidth: def.kind === "pill" || def.kind === "block"
                                            Layout.preferredWidth: def.kind === "button" ? 48 : -1
                                            implicitHeight: {
                                                if (def.kind === "button") return 48
                                                if (def.kind === "pill") return 48
                                                if (def.id === "notifications") return 88
                                                if (def.id === "sysmon") return 66
                                                if (def.id === "media") return 58
                                                return 62
                                            }
                                            radius: def.kind === "block" ? 16 : 24
                                            opacity: isDraggingThis ? 0.32 : 1.0
                                            color: previewMouse.containsMouse ? Theme.colors.surfaceHover : Theme.colors.surface
                                            border.width: 1
                                            border.color: previewMouse.containsMouse
                                                ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.45)
                                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.05)

                                            // Pill preview
                                            RowLayout {
                                                visible: previewMod.def.kind === "pill"
                                                anchors.fill: parent
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 24
                                                spacing: 8

                                                Rectangle {
                                                    Layout.preferredWidth: 32
                                                    Layout.preferredHeight: 32
                                                    radius: 16
                                                    color: (previewMod.def.id === "wifi" || previewMod.def.id === "gameMode")
                                                        ? Theme.colors.accent
                                                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: previewMod.def.icon
                                                        font.family: Theme.iconFontFamily
                                                        font.pixelSize: 14
                                                        font.italic: false
                                                        color: (previewMod.def.id === "wifi" || previewMod.def.id === "gameMode")
                                                            ? Theme.colors.accentFg
                                                            : Theme.colors.fg
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 1

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: Catalog.modTitle(previewMod.def, Core.I18n.isEn)
                                                        elide: Text.ElideRight
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 12
                                                        font.weight: Font.DemiBold
                                                        font.italic: false
                                                        color: Theme.colors.fg
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: Catalog.modDesc(previewMod.def, Core.I18n.isEn)
                                                        elide: Text.ElideRight
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 10
                                                        font.italic: false
                                                        color: Theme.colors.fgMuted
                                                    }
                                                }
                                            }

                                            // Button preview
                                            Text {
                                                visible: previewMod.def.kind === "button"
                                                anchors.centerIn: parent
                                                text: previewMod.def.icon
                                                font.family: Theme.iconFontFamily
                                                font.pixelSize: 16
                                                font.italic: false
                                                color: previewMod.def.id === "nightLight" ? Theme.colors.accent : Theme.colors.fg
                                            }

                                            // Block preview
                                            ColumnLayout {
                                                visible: previewMod.def.kind === "block"
                                                anchors.fill: parent
                                                anchors.margins: 10
                                                spacing: 6

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 6

                                                    Text {
                                                        text: previewMod.def.icon
                                                        font.family: Theme.iconFontFamily
                                                        font.pixelSize: 13
                                                        font.italic: false
                                                        color: Theme.colors.accent
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: Catalog.modTitle(previewMod.def, Core.I18n.isEn)
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 11
                                                        font.weight: Font.DemiBold
                                                        font.italic: false
                                                        color: Theme.colors.fg
                                                    }
                                                }

                                                // Mock slider / bars / preview body
                                                Rectangle {
                                                    visible: previewMod.def.id === "audio" || previewMod.def.id === "display"
                                                    Layout.fillWidth: true
                                                    height: 16
                                                    radius: 8
                                                    color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)

                                                    Rectangle {
                                                        anchors.left: parent.left
                                                        anchors.top: parent.top
                                                        anchors.bottom: parent.bottom
                                                        width: previewMod.def.id === "audio" ? parent.width * 0.65 : parent.width * 0.8
                                                        radius: 8
                                                        color: Theme.colors.accent
                                                    }
                                                }

                                                ColumnLayout {
                                                    visible: previewMod.def.id === "sysmon"
                                                    Layout.fillWidth: true
                                                    spacing: 4

                                                    Rectangle {
                                                        Layout.fillWidth: true
                                                        height: 5
                                                        radius: 2.5
                                                        color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)
                                                        Rectangle { width: parent.width * 0.34; height: parent.height; radius: 2.5; color: Theme.colors.accent }
                                                    }
                                                    Rectangle {
                                                        Layout.fillWidth: true
                                                        height: 5
                                                        radius: 2.5
                                                        color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)
                                                        Rectangle { width: parent.width * 0.52; height: parent.height; radius: 2.5; color: Theme.colors.accent }
                                                    }
                                                }

                                                Text {
                                                    visible: previewMod.def.id === "media" || previewMod.def.id === "notifications"
                                                    Layout.fillWidth: true
                                                    text: Catalog.modDesc(previewMod.def, Core.I18n.isEn)
                                                    elide: Text.ElideRight
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 10
                                                    font.italic: false
                                                    color: Theme.colors.fgMuted
                                                }
                                            }

                                            // Drag MouseArea for reordering / dragging out
                                            MouseArea {
                                                id: previewMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                preventStealing: true
                                                acceptedButtons: Qt.LeftButton
                                                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                                                property point pressPos: Qt.point(0, 0)
                                                property bool startedDrag: false

                                                onPressed: (mouse) => {
                                                    pressPos = Qt.point(mouse.x, mouse.y)
                                                    startedDrag = false
                                                }
                                                onPositionChanged: (mouse) => {
                                                    if (!pressed) return
                                                    if (!startedDrag) {
                                                        const dx = mouse.x - pressPos.x
                                                        const dy = mouse.y - pressPos.y
                                                        if (dx * dx + dy * dy >= 36) {
                                                            startedDrag = true
                                                            const ov = previewMouse.mapToItem(dragOverlay, mouse.x, mouse.y)
                                                            root.beginDrag("canvas", previewMod.def.id, previewMod.modIdx, ov.x, ov.y)
                                                        }
                                                    } else {
                                                        const ov = previewMouse.mapToItem(dragOverlay, mouse.x, mouse.y)
                                                        root.updateDrag(ov.x, ov.y)
                                                    }
                                                }
                                                onReleased: {
                                                    if (startedDrag) {
                                                        root.finishDrag()
                                                        startedDrag = false
                                                    }
                                                }
                                                onCanceled: {
                                                    if (startedDrag) {
                                                        root.cancelDrag()
                                                        startedDrag = false
                                                    }
                                                }
                                            }

                                            // Hover remove button (x)
                                            Rectangle {
                                                anchors.top: parent.top
                                                anchors.right: parent.right
                                                anchors.margins: 4
                                                width: 18
                                                height: 18
                                                radius: 9
                                                z: 5
                                                visible: (previewMouse.containsMouse || removeBtnMouse.containsMouse) && !root.dragActive
                                                color: removeBtnMouse.containsMouse
                                                    ? Theme.colors.urgent
                                                    : Qt.rgba(Theme.colors.bg.r, Theme.colors.bg.g, Theme.colors.bg.b, 0.78)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "×"
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 12
                                                    font.weight: Font.Bold
                                                    font.italic: false
                                                    color: removeBtnMouse.containsMouse ? Theme.colors.accentFg : Theme.colors.fg
                                                }

                                                MouseArea {
                                                    id: removeBtnMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    acceptedButtons: Qt.LeftButton
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.removeModuleAt(previewMod.modIdx)
                                                }
                                            }
                                        }
                                    }

                                    Item {
                                        visible: !previewRow.modelData.hasPills && !previewRow.modelData.hasBlocks
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                        }

                        // Accent insertion indicator inside canvas
                        Rectangle {
                            visible: root.dragActive && root.dragInsideCanvas && root.dropInsertIndex >= 0
                            x: root.dropIndicatorRect.x
                            y: root.dropIndicatorRect.y
                            width: root.dropIndicatorRect.width
                            height: root.dropIndicatorRect.height
                            radius: 1.5
                            color: Theme.colors.accent
                            z: 20
                        }
                    }
                }
            }
        }

        // General Control Center Settings
        SettingsGroup {
            title: Core.I18n.tr("Ajustes generales", "General settings")

            SettingsSliderRow {
                label: Core.I18n.tr("Ancho del Centro de Control", "Control Center width")
                description: Core.I18n.tr("Ancho del panel desplegable del satélite derecho.", "Width of the right satellite dropdown panel.")
                value: Config.ccWidth
                minVal: 350
                maxVal: 460
                stepSize: 5
                unit: "px"
                onMoved: (v) => {
                    const next = Math.round(v)
                    if (Config.ccWidth !== next) {
                        Config.ccWidth = next
                        Config.save()
                    }
                }
            }

            SettingsSliderRow {
                label: Core.I18n.tr("Espaciado entre módulos", "Module spacing")
                description: Core.I18n.tr("Separación vertical y horizontal entre tarjetas y píldoras.", "Vertical and horizontal spacing between cards and pills.")
                value: Config.ccModuleSpacing
                minVal: 6
                maxVal: 16
                stepSize: 1
                unit: "px"
                onMoved: (v) => {
                    const next = Math.round(v)
                    if (Config.ccModuleSpacing !== next) {
                        Config.ccModuleSpacing = next
                        Config.save()
                    }
                }
            }

            SettingsToggleRow {
                label: Core.I18n.tr("Diseño compacto en Modo Juego", "Compact layout in Game Mode")
                description: Core.I18n.tr("Reduce la altura y márgenes internos de los módulos cuando el Modo Juego está activo.", "Reduces module height and padding while Game Mode is active.")
                checked: Config.ccCompactInGameMode
                onToggled: (next) => {
                    Config.ccCompactInGameMode = next
                    Config.save()
                }
            }

            SettingsToggleRow {
                label: Core.I18n.tr("Mostrar porcentaje en sliders", "Show slider percentages")
                description: Core.I18n.tr("Muestra el porcentaje actual en la cabecera de Sonido y Pantalla.", "Displays the current percentage on Sound and Display headers.")
                checked: Config.ccShowSliderPercent
                onToggled: (next) => {
                    Config.ccShowSliderPercent = next
                    Config.save()
                }
            }

            SettingsToggleRow {
                label: Core.I18n.tr("Cerrar al ejecutar acción rápida", "Auto-close on quick action")
                description: Core.I18n.tr("Cierra el Centro de Control automáticamente al tocar píldoras o botones rápidos.", "Automatically closes Control Center after triggering quick buttons.")
                checked: Config.ccAutoCloseOnAction
                onToggled: (next) => {
                    Config.ccAutoCloseOnAction = next
                    Config.save()
                }
            }

            SettingsToggleRow {
                label: Core.I18n.tr("Volver a la vista principal al cerrar", "Reset submenu on close")
                description: Core.I18n.tr("Restablece el submenú abierto para volver siempre al inicio la próxima vez.", "Resets open submenu so Control Center opens on the main view.")
                checked: Config.ccResetSubmenuOnClose
                onToggled: (next) => {
                    Config.ccResetSubmenuOnClose = next
                    Config.save()
                }
            }

            SettingsChoiceRow {
                label: Core.I18n.tr("Posición de submenús", "Submenu placement")
                description: Core.I18n.tr("Dirección de la card paralela (Wi-Fi, Bluetooth, Sonido y Pantalla), con ajuste automático si no entra en pantalla.",
                                          "Direction of the parallel submenu card (Wi-Fi, Bluetooth, Sound, Display), with automatic fallback.")
                currentValue: Config.ccSubmenuPlacement
                options: [
                    { id: "right", label: Core.I18n.tr("Derecha", "Right") },
                    { id: "bottom", label: Core.I18n.tr("Abajo", "Bottom") }
                ]
                onSelected: (optId) => {
                    if (Config.ccSubmenuPlacement !== optId) {
                        Config.ccSubmenuPlacement = optId
                        Config.save()
                    }
                }
            }

            SettingsActionRow {
                label: Core.I18n.tr("Restablecer valores de Centro de Control", "Reset Control Center defaults")
                description: Core.I18n.tr("Devuelve ambos diseños, dimensiones y comportamiento a sus valores por defecto.",
                                          "Restores both layouts, dimensions, and behavior to defaults.")
                actionLabel: Core.I18n.tr("Restablecer", "Reset")
                onTriggered: Config.resetControlCenterDefaults()
            }
        }
    }

    // Floating software-safe drag ghost overlay (z: 999)
    Item {
        id: dragOverlay
        anchors.fill: parent
        z: 999

        Rectangle {
            id: ghostCard
            readonly property var def: Catalog.getModule(root.dragModuleId)
            readonly property bool willRemove: root.dragSource === "canvas" && !root.dragInsideCanvas

            visible: root.dragActive && !!def
            x: Math.round(root.ghostX - width / 2)
            y: Math.round(root.ghostY - height / 2)
            width: ghostRow.implicitWidth + 24
            height: 36
            radius: 12
            color: Theme.colors.surface
            border.width: 1.5
            border.color: willRemove ? Theme.colors.urgent : Theme.colors.accent

            RowLayout {
                id: ghostRow
                anchors.centerIn: parent
                spacing: 8

                Text {
                    text: ghostCard.def ? ghostCard.def.icon : ""
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 14
                    font.italic: false
                    color: ghostCard.willRemove ? Theme.colors.urgent : Theme.colors.accent
                }

                Text {
                    text: ghostCard.def
                        ? (ghostCard.willRemove
                            ? (Core.I18n.tr("Quitar ", "Remove ") + Catalog.modTitle(ghostCard.def, Core.I18n.isEn))
                            : Catalog.modTitle(ghostCard.def, Core.I18n.isEn))
                        : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    font.italic: false
                    color: ghostCard.willRemove ? Theme.colors.urgent : Theme.colors.fg
                }
            }
        }
    }
}
