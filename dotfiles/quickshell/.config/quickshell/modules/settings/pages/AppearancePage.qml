import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services
import "../components"

ColumnLayout {
    id: root
    width: parent ? parent.width : 640
    spacing: 14

    readonly property var svc: Services.AppearanceService
    readonly property string activeThemeId: Config.appearanceActiveTheme !== "" ? Config.appearanceActiveTheme : Config.activeTheme
    readonly property int themeCols: width >= 540 ? 3 : 2

    // Theme creator / editor state
    property bool creatorOpen: false
    property string editingThemeId: ""
    property string draftName: ""
    property string draftAccent: "#4FD1A5"
    property string draftSurface: "#141416"
    property string draftFg: "#EAE3D2"
    property string draftUrgent: "#D96B6B"
    property string draftWallpaper: ""

    readonly property var accentSwatches: [
        "#4FD1A5", "#6BA4D9", "#89B4FA", "#B48EAD",
        "#CBA6F7", "#F38BA8", "#D96B6B", "#FAB387",
        "#F9E2AF", "#A6E3A1", "#94E2D5", "#E5E7EB"
    ]

    readonly property var surfacePresets: [
        { label: Core.I18n.tr("Puro", "Pure"),     hex: "#0D0D10" },
        { label: Core.I18n.tr("Suave", "Soft"),    hex: "#141416" },
        { label: Core.I18n.tr("Grafito", "Slate"), hex: "#1B1D24" },
        { label: Core.I18n.tr("Cálido", "Warm"),   hex: "#1A1715" }
    ]

    readonly property var fgPresets: [
        { label: Core.I18n.tr("Crema", "Warm"),   hex: "#EAE3D2" },
        { label: Core.I18n.tr("Blanco", "Pure"),  hex: "#F2F4F8" },
        { label: Core.I18n.tr("Suave", "Soft"),   hex: "#CDD6F4" }
    ]

    readonly property var urgentPresets: [
        { label: Core.I18n.tr("Coral", "Coral"),  hex: "#D96B6B" },
        { label: Core.I18n.tr("Rosa", "Rose"),    hex: "#F38BA8" },
        { label: Core.I18n.tr("Ámbar", "Amber"),  hex: "#E68A5C" }
    ]

    function openNewThemeCreator() {
        editingThemeId = ""
        draftName = ""
        draftAccent = svc.normalizeHex(Theme.colors.accent, "#4FD1A5")
        draftSurface = "#141416"
        draftFg = "#EAE3D2"
        draftUrgent = "#D96B6B"
        draftWallpaper = ""
        nameInput.text = ""
        draftAccentInput.text = draftAccent
        creatorOpen = true
    }

    function openEditThemeCreator(themeObj) {
        if (!themeObj || !themeObj.custom) return
        editingThemeId = themeObj.id
        draftName = themeObj.name || ""
        draftAccent = svc.normalizeHex(themeObj.accent, "#4FD1A5")
        draftSurface = svc.normalizeHex(themeObj.surface, "#141416")
        draftFg = svc.normalizeHex(themeObj.fg, "#EAE3D2")
        draftUrgent = svc.normalizeHex(themeObj.urgent, "#D96B6B")
        draftWallpaper = themeObj.wallpaper || ""
        nameInput.text = draftName
        draftAccentInput.text = draftAccent
        creatorOpen = true
    }

    function saveDraftTheme() {
        const ok = svc.saveCustomTheme({
            name: draftName,
            accent: draftAccent,
            surface: draftSurface,
            fg: draftFg,
            urgent: draftUrgent,
            wallpaper: draftWallpaper
        }, editingThemeId)
        if (ok) {
            creatorOpen = false
            editingThemeId = ""
        }
    }

    function fileBaseName(p) {
        if (!p) return ""
        const parts = String(p).split("/")
        return parts[parts.length - 1]
    }

    Component.onCompleted: {
        svc.refreshThemes()
        if (Config.appearanceAccentOverride !== "") {
            overrideInput.text = Config.appearanceAccentOverride
        }
    }

    // Hero Card
    SettingsHeroCard {
        icon: "󰏘"
        title: Core.I18n.tr("Apariencia", "Appearance")
        subtitle: Core.I18n.tr(
            "Temas personalizados, wallpapers por arrastrar y soltar, estilo del shell y ventanas de Hyprland.",
            "Custom themes, drag-and-drop wallpapers, shell styling, and Hyprland window decoration."
        )
    }

    // Group 1: Themes
    SettingsGroup {
        title: Core.I18n.tr("Temas", "Themes")

        // Header action row (+ Create new theme & feedback)
        Item {
            Layout.fillWidth: true
            implicitHeight: 50

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 10

                Text {
                    Layout.fillWidth: true
                    text: root.svc.themeFeedback !== ""
                        ? root.svc.themeFeedback
                        : Core.I18n.tr("Elegí un tema o creá uno personalizado (disponible también en Super + T).",
                                       "Choose a theme or create a custom one (also available in Super + T).")
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.italic: false
                    color: root.svc.themeFeedback !== ""
                        ? (root.svc.themeFeedbackError ? Theme.colors.urgent : Theme.colors.success)
                        : Theme.colors.fgMuted
                }

                Rectangle {
                    implicitWidth: newThemeRow.implicitWidth + 20
                    implicitHeight: 30
                    radius: 9
                    antialiasing: true
                    color: newThemeMouse.containsMouse
                        ? Qt.darker(Theme.colors.accent, 1.08)
                        : Theme.colors.accent

                    Behavior on color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    RowLayout {
                        id: newThemeRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: root.creatorOpen ? "󰅖" : "+"
                            font.family: root.creatorOpen ? Theme.iconFontFamily : Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            font.italic: false
                            color: Theme.colors.accentFg
                        }

                        Text {
                            text: root.creatorOpen
                                ? Core.I18n.tr("Cerrar editor", "Close editor")
                                : Core.I18n.tr("Crear tema nuevo", "Create new theme")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: Theme.colors.accentFg
                        }
                    }

                    MouseArea {
                        id: newThemeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.creatorOpen) root.creatorOpen = false
                            else root.openNewThemeCreator()
                        }
                    }
                }
            }
        }

        // Inline Theme Creator / Editor panel
        Item {
            visible: root.creatorOpen
            Layout.fillWidth: true
            implicitHeight: creatorCard.implicitHeight + 16

            Rectangle {
                visible: parent.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            Rectangle {
                id: creatorCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                implicitHeight: creatorCol.implicitHeight + 28
                radius: 14
                antialiasing: true
                color: "#000000"
                border.width: 1
                border.color: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.35)

                ColumnLayout {
                    id: creatorCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14
                    spacing: 12

                    Text {
                        text: root.editingThemeId !== ""
                            ? Core.I18n.tr("Editar tema personalizado", "Edit custom theme")
                            : Core.I18n.tr("Nuevo tema personalizado", "New custom theme")
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: Theme.colors.fg
                    }

                    // Theme name field
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: Core.I18n.tr("Nombre del tema", "Theme name")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 9
                            antialiasing: true
                            color: Theme.colors.surface
                            border.width: 1
                            border.color: nameInput.activeFocus
                                ? Theme.colors.accent
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                visible: nameInput.text.length === 0
                                text: Core.I18n.tr("Ej. Neon Mint, Tokyo OLED...", "e.g. Neon Mint, Tokyo OLED...")
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            TextInput {
                                id: nameInput
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.italic: false
                                color: Theme.colors.fg
                                selectionColor: Theme.colors.accent
                                selectedTextColor: Theme.colors.accentFg
                                clip: true
                                onTextChanged: root.draftName = text
                            }
                        }
                    }

                    // Accent color picker + swatches + extract from wallpaper
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: Core.I18n.tr("Color de acento", "Accent color")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            Rectangle {
                                implicitWidth: extractTxt.implicitWidth + 18
                                implicitHeight: 24
                                radius: 7
                                antialiasing: true
                                color: extractMouse.containsMouse
                                    ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.22)
                                    : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                                Text {
                                    id: extractTxt
                                    anchors.centerIn: parent
                                    text: root.svc.extractingPalette
                                        ? Core.I18n.tr("Extrayendo...", "Extracting...")
                                        : Core.I18n.tr("Extraer del wallpaper", "Extract from wallpaper")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: Theme.colors.fg
                                }

                                MouseArea {
                                    id: extractMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.svc.extractingPalette
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.svc.extractPaletteFromImage(root.draftWallpaper || root.svc.currentWallpaper, (colors) => {
                                            if (colors && colors.length > 0) {
                                                root.draftAccent = colors[0]
                                                draftAccentInput.text = colors[0]
                                            }
                                        })
                                    }
                                }
                            }
                        }

                        // Extracted palette chips (when available)
                        Flow {
                            visible: root.svc.extractedPalette.length > 0
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: root.svc.extractedPalette

                                Rectangle {
                                    id: extChip
                                    required property string modelData
                                    readonly property bool sel: root.draftAccent.toUpperCase() === modelData.toUpperCase()
                                    implicitWidth: extChipRow.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: 12
                                    antialiasing: true
                                    color: sel
                                        ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.22)
                                        : Theme.colors.surface
                                    border.width: 1
                                    border.color: sel ? modelData : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)

                                    RowLayout {
                                        id: extChipRow
                                        anchors.centerIn: parent
                                        spacing: 5

                                        Rectangle {
                                            width: 11
                                            height: 11
                                            radius: 6
                                            antialiasing: true
                                            color: extChip.modelData
                                        }

                                        Text {
                                            text: extChip.modelData
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            font.italic: false
                                            color: Theme.colors.fg
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.draftAccent = extChip.modelData
                                            draftAccentInput.text = extChip.modelData
                                        }
                                    }
                                }
                            }
                        }

                        // 12 vibrant swatches + hex input + circular preview
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Flow {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: root.accentSwatches

                                    Rectangle {
                                        id: swDot
                                        required property string modelData
                                        readonly property bool sel: root.draftAccent.toUpperCase() === modelData.toUpperCase()
                                        width: 22
                                        height: 22
                                        radius: 11
                                        antialiasing: true
                                        color: modelData
                                        border.width: sel ? 2 : 0
                                        border.color: "#FFFFFF"

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.draftAccent = swDot.modelData
                                                draftAccentInput.text = swDot.modelData
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: 24
                                height: 24
                                radius: 12
                                antialiasing: true
                                color: root.svc.normalizeHex(root.draftAccent, "#4FD1A5")
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.25)
                            }

                            Rectangle {
                                implicitWidth: 92
                                implicitHeight: 30
                                radius: 8
                                antialiasing: true
                                color: Theme.colors.surface
                                border.width: 1
                                border.color: draftAccentInput.activeFocus
                                    ? Theme.colors.accent
                                    : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)

                                TextInput {
                                    id: draftAccentInput
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    text: root.draftAccent
                                    maximumLength: 7
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.italic: false
                                    color: Theme.colors.fg
                                    selectionColor: Theme.colors.accent
                                    selectedTextColor: Theme.colors.accentFg
                                    clip: true
                                    onTextChanged: {
                                        const t = text.trim()
                                        if (/^#[0-9A-Fa-f]{6}$/.test(t)) {
                                            root.draftAccent = t.toUpperCase()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Quick selectors for Surface, Text, Urgent
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        // Surface tone
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                text: Core.I18n.tr("Superficie", "Surface")
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            RowLayout {
                                spacing: 4
                                Repeater {
                                    model: root.surfacePresets
                                    Rectangle {
                                        id: sPre
                                        required property var modelData
                                        readonly property bool sel: root.draftSurface.toUpperCase() === modelData.hex.toUpperCase()
                                        implicitWidth: sPreTxt.implicitWidth + 12
                                        implicitHeight: 24
                                        radius: 7
                                        antialiasing: true
                                        color: sel ? Theme.colors.accent : Theme.colors.surface

                                        Text {
                                            id: sPreTxt
                                            anchors.centerIn: parent
                                            text: sPre.modelData.label
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            font.weight: sel ? Font.DemiBold : Font.Normal
                                            font.italic: false
                                            color: sel ? Theme.colors.accentFg : Theme.colors.fg
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.draftSurface = sPre.modelData.hex
                                        }
                                    }
                                }
                            }
                        }

                        // Text tone
                        ColumnLayout {
                            spacing: 4

                            Text {
                                text: Core.I18n.tr("Texto", "Text")
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            RowLayout {
                                spacing: 4
                                Repeater {
                                    model: root.fgPresets
                                    Rectangle {
                                        id: fPre
                                        required property var modelData
                                        readonly property bool sel: root.draftFg.toUpperCase() === modelData.hex.toUpperCase()
                                        width: 24
                                        height: 24
                                        radius: 12
                                        antialiasing: true
                                        color: modelData.hex
                                        border.width: sel ? 2 : 1
                                        border.color: sel ? Theme.colors.accent : Qt.rgba(0, 0, 0, 0.4)

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.draftFg = fPre.modelData.hex
                                        }
                                    }
                                }
                            }
                        }

                        // Urgent tone
                        ColumnLayout {
                            spacing: 4

                            Text {
                                text: Core.I18n.tr("Urgente", "Urgent")
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            RowLayout {
                                spacing: 4
                                Repeater {
                                    model: root.urgentPresets
                                    Rectangle {
                                        id: uPre
                                        required property var modelData
                                        readonly property bool sel: root.draftUrgent.toUpperCase() === modelData.hex.toUpperCase()
                                        width: 24
                                        height: 24
                                        radius: 12
                                        antialiasing: true
                                        color: modelData.hex
                                        border.width: sel ? 2 : 0
                                        border.color: "#FFFFFF"

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.draftUrgent = uPre.modelData.hex
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Theme wallpaper association (quick toggle + mini DropArea)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: 9
                        antialiasing: true
                        color: themeWallDrop.containsDrag
                            ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.16)
                            : Theme.colors.surface
                        border.width: 1
                        border.color: themeWallDrop.containsDrag
                            ? Theme.colors.accent
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                        DropArea {
                            id: themeWallDrop
                            anchors.fill: parent
                            onEntered: (drag) => {
                                drag.accepted = drag.hasUrls || drag.hasText
                            }
                            onDropped: (drop) => {
                                const urls = drop.hasUrls ? drop.urls : (drop.hasText ? [drop.text] : [])
                                if (urls.length > 0) {
                                    const p = root.svc._decodeFileUrl(urls[0])
                                    if (root.svc._isSupportedImagePath(p)) {
                                        root.draftWallpaper = p
                                        drop.acceptProposedAction()
                                    }
                                }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 8

                            Text {
                                text: "󰋩"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 13
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideMiddle
                                text: root.draftWallpaper !== ""
                                    ? (Core.I18n.tr("Wallpaper: ", "Wallpaper: ") + root.fileBaseName(root.draftWallpaper))
                                    : Core.I18n.tr("Wallpaper asociado (opcional · arrastrá una imagen o usá el actual)",
                                                   "Linked wallpaper (optional · drop an image or use current)")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.italic: false
                                color: root.draftWallpaper !== "" ? Theme.colors.fg : Theme.colors.fgMuted
                            }

                            Rectangle {
                                visible: root.draftWallpaper === "" && root.svc.currentWallpaper !== ""
                                implicitWidth: useCurWallTxt.implicitWidth + 14
                                implicitHeight: 22
                                radius: 6
                                antialiasing: true
                                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                                Text {
                                    id: useCurWallTxt
                                    anchors.centerIn: parent
                                    text: Core.I18n.tr("Usar actual", "Use current")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.italic: false
                                    color: Theme.colors.fg
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.draftWallpaper = root.svc.currentWallpaper
                                }
                            }

                            Rectangle {
                                visible: root.draftWallpaper !== ""
                                implicitWidth: clearWallTxt.implicitWidth + 12
                                implicitHeight: 22
                                radius: 6
                                antialiasing: true
                                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                                Text {
                                    id: clearWallTxt
                                    anchors.centerIn: parent
                                    text: Core.I18n.tr("Quitar", "Clear")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.italic: false
                                    color: Theme.colors.fgMuted
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.draftWallpaper = ""
                                }
                            }
                        }
                    }

                    // Live compact OLED preview
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 54
                        radius: 12
                        antialiasing: true
                        color: root.draftSurface

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                implicitWidth: prevPillTxt.implicitWidth + 20
                                implicitHeight: 26
                                radius: 13
                                antialiasing: true
                                color: root.draftAccent

                                Text {
                                    id: prevPillTxt
                                    anchors.centerIn: parent
                                    text: root.draftName.trim() !== "" ? root.draftName.trim() : Core.I18n.tr("Vista previa", "Preview")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: root.svc.computeAccentFg(root.draftAccent)
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: Core.I18n.tr("Texto principal OLED", "OLED primary text")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: root.draftFg
                                }

                                Text {
                                    text: Core.I18n.tr("Texto secundario y alerta", "Secondary text & alert")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.italic: false
                                    color: Qt.rgba(Qt.color(root.draftFg).r, Qt.color(root.draftFg).g, Qt.color(root.draftFg).b, 0.62)
                                }
                            }

                            Rectangle {
                                width: 10
                                height: 10
                                radius: 5
                                antialiasing: true
                                color: root.draftUrgent
                            }
                        }
                    }

                    // Cancel / Save & Apply buttons
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            implicitWidth: cancelTxt.implicitWidth + 22
                            implicitHeight: 32
                            radius: 9
                            antialiasing: true
                            color: cancelMouse.containsMouse ? Theme.colors.surfaceHover : Theme.colors.surface

                            Text {
                                id: cancelTxt
                                anchors.centerIn: parent
                                text: Core.I18n.tr("Cancelar", "Cancel")
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                font.italic: false
                                color: Theme.colors.fg
                            }

                            MouseArea {
                                id: cancelMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.creatorOpen = false
                            }
                        }

                        Rectangle {
                            implicitWidth: saveThemeTxt.implicitWidth + 24
                            implicitHeight: 32
                            radius: 9
                            antialiasing: true
                            color: saveThemeMouse.containsMouse
                                ? Qt.darker(Theme.colors.accent, 1.08)
                                : Theme.colors.accent

                            Text {
                                id: saveThemeTxt
                                anchors.centerIn: parent
                                text: Core.I18n.tr("Guardar y aplicar", "Save & apply")
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                font.italic: false
                                color: Theme.colors.accentFg
                            }

                            MouseArea {
                                id: saveThemeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.saveDraftTheme()
                            }
                        }
                    }
                }
            }
        }

        // Theme grid (2 or 3 columns)
        Item {
            Layout.fillWidth: true
            implicitHeight: themeGrid.implicitHeight + 24

            Rectangle {
                visible: parent.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            GridLayout {
                id: themeGrid
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                anchors.topMargin: 12
                columns: root.themeCols
                columnSpacing: 10
                rowSpacing: 10

                Repeater {
                    model: root.visible ? root.svc.themes : []

                    Rectangle {
                        id: themeCard
                        required property var modelData
                        readonly property bool isActive: root.activeThemeId === modelData.id
                        readonly property bool isCustom: !!modelData.custom
                        readonly property bool hovered: cardMouse.containsMouse || editMouse.containsMouse || delMouse.containsMouse

                        Layout.fillWidth: true
                        implicitHeight: 74
                        radius: 12
                        antialiasing: true
                        color: "#000000"
                        border.width: isActive ? 1.5 : 1
                        border.color: isActive
                            ? Theme.colors.accent
                            : (hovered
                                ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.22)
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08))

                        Behavior on border.color {
                            enabled: !Config.reducedMotion
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.svc.applyTheme(themeCard.modelData.id)
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            // Color dots strip (surface, accent, fg, urgent)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 5

                                Repeater {
                                    model: [
                                        themeCard.modelData.surface || "#141416",
                                        themeCard.modelData.accent || "#4FD1A5",
                                        themeCard.modelData.fg || "#EAE3D2",
                                        themeCard.modelData.urgent || "#D96B6B"
                                    ]

                                    Rectangle {
                                        required property string modelData
                                        width: 14
                                        height: 14
                                        radius: 7
                                        antialiasing: true
                                        color: modelData
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, 0.14)
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // Subtle active badge
                                Rectangle {
                                    visible: themeCard.isActive && !(themeCard.isCustom && themeCard.hovered)
                                    implicitWidth: actBadgeTxt.implicitWidth + 10
                                    implicitHeight: 18
                                    radius: 9
                                    antialiasing: true
                                    color: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.20)

                                    Text {
                                        id: actBadgeTxt
                                        anchors.centerIn: parent
                                        text: Core.I18n.tr("Activo", "Active")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 9
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: Theme.colors.accent
                                    }
                                }

                                // Discrete hover edit & delete buttons for custom themes
                                RowLayout {
                                    visible: themeCard.isCustom && themeCard.hovered
                                    spacing: 4

                                    Rectangle {
                                        width: 20
                                        height: 20
                                        radius: 6
                                        antialiasing: true
                                        color: editMouse.containsMouse ? Theme.colors.accent : Theme.colors.surface

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰏫"
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 10
                                            font.italic: false
                                            color: editMouse.containsMouse ? Theme.colors.accentFg : Theme.colors.fg
                                        }

                                        MouseArea {
                                            id: editMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.openEditThemeCreator(themeCard.modelData)
                                        }
                                    }

                                    Rectangle {
                                        width: 20
                                        height: 20
                                        radius: 6
                                        antialiasing: true
                                        color: delMouse.containsMouse ? Theme.colors.urgent : Theme.colors.surface

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰆴"
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 10
                                            font.italic: false
                                            color: delMouse.containsMouse ? "#FFFFFF" : Theme.colors.fgMuted
                                        }

                                        MouseArea {
                                            id: delMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.svc.deleteCustomTheme(themeCard.modelData.id)
                                        }
                                    }
                                }
                            }

                            // Theme name
                            Text {
                                Layout.fillWidth: true
                                text: themeCard.modelData.name || themeCard.modelData.id
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: themeCard.isActive ? Font.DemiBold : Font.Medium
                                font.italic: false
                                color: Theme.colors.fg
                            }
                        }
                    }
                }
            }
        }

        // Custom Accent Override row
        Item {
            Layout.fillWidth: true
            implicitHeight: overrideCol.implicitHeight + 24

            Rectangle {
                visible: parent.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            ColumnLayout {
                id: overrideCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            text: Core.I18n.tr("Acento personalizado", "Custom accent override")
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        Text {
                            text: Config.appearanceAccentOverride !== ""
                                ? (Core.I18n.tr("Override activo: ", "Active override: ") + Config.appearanceAccentOverride)
                                : Core.I18n.tr("Probá otro color de acento al vuelo sin modificar el tema.",
                                               "Try another accent color on the fly without modifying the theme.")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }
                    }

                    Rectangle {
                        visible: Config.appearanceAccentOverride !== ""
                        implicitWidth: resetAccTxt.implicitWidth + 18
                        implicitHeight: 26
                        radius: 8
                        antialiasing: true
                        color: resetAccMouse.containsMouse
                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                        Text {
                            id: resetAccTxt
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Usar del tema", "Use theme accent")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        MouseArea {
                            id: resetAccMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Config.appearanceAccentOverride = ""
                                overrideInput.text = ""
                                Config.save()
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: root.accentSwatches

                            Rectangle {
                                id: ovDot
                                required property string modelData
                                readonly property bool sel: Config.appearanceAccentOverride.toUpperCase() === modelData.toUpperCase()
                                width: 20
                                height: 20
                                radius: 10
                                antialiasing: true
                                color: modelData
                                border.width: sel ? 2 : 0
                                border.color: "#FFFFFF"

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Config.appearanceAccentOverride = ovDot.modelData
                                        overrideInput.text = ovDot.modelData
                                        Config.save()
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: 92
                        implicitHeight: 30
                        radius: 8
                        antialiasing: true
                        color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.05)
                        border.width: 1
                        border.color: overrideInput.activeFocus
                            ? Theme.colors.accent
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            visible: overrideInput.text.length === 0
                            text: "#HEX"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        TextInput {
                            id: overrideInput
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            maximumLength: 7
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fg
                            selectionColor: Theme.colors.accent
                            selectedTextColor: Theme.colors.accentFg
                            clip: true
                            onTextChanged: {
                                const t = text.trim()
                                if (t === "") {
                                    if (Config.appearanceAccentOverride !== "") {
                                        Config.appearanceAccentOverride = ""
                                        Config.save()
                                    }
                                } else if (/^#[0-9A-Fa-f]{6}$/.test(t)) {
                                    Config.appearanceAccentOverride = t.toUpperCase()
                                    Config.save()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Group 2: Wallpapers (Drag & Drop + Gallery)
    SettingsGroup {
        title: Core.I18n.tr("Fondos de pantalla", "Wallpapers")

        // External Drag & Drop Zone + Action Bar
        Item {
            Layout.fillWidth: true
            implicitHeight: dropSectionCol.implicitHeight + 28

            ColumnLayout {
                id: dropSectionCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 10

                // DropArea card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 82
                    radius: 12
                    antialiasing: true
                    color: wallDropArea.containsDrag
                        ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.14)
                        : "#000000"
                    border.width: wallDropArea.containsDrag ? 2 : 1
                    border.color: wallDropArea.containsDrag
                        ? Theme.colors.accent
                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.16)

                    Behavior on color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                    Behavior on border.color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    DropArea {
                        id: wallDropArea
                        anchors.fill: parent
                        onEntered: (drag) => {
                            drag.accepted = drag.hasUrls || drag.hasText
                        }
                        onDropped: (drop) => {
                            const urls = drop.hasUrls
                                ? drop.urls
                                : (drop.hasText ? drop.text.split(/\r?\n/) : [])
                            root.svc.importWallpaperUrls(urls, true)
                            drop.acceptProposedAction()
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: wallDropArea.containsDrag ? "󰜮" : "󰋩"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 20
                            font.italic: false
                            color: wallDropArea.containsDrag ? Theme.colors.accent : Theme.colors.fgMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: wallDropArea.containsDrag
                                ? Core.I18n.tr("Soltá para agregar y aplicar", "Drop to add and apply")
                                : Core.I18n.tr("Arrastrá una imagen desde tu explorador de archivos (PNG, JPG, WebP)",
                                               "Drag an image from your file manager (PNG, JPG, WebP)")
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: wallDropArea.containsDrag ? Font.DemiBold : Font.Normal
                            font.italic: false
                            color: wallDropArea.containsDrag ? Theme.colors.accent : Theme.colors.fg
                        }
                    }
                }

                // Inline feedback message
                Text {
                    visible: root.svc.wallpaperFeedback !== ""
                    Layout.fillWidth: true
                    text: root.svc.wallpaperFeedback
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    font.italic: false
                    color: root.svc.wallpaperFeedbackError ? Theme.colors.urgent : Theme.colors.success
                }

                // Compact action bar below drop zone
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        implicitWidth: openFolderRow.implicitWidth + 18
                        implicitHeight: 28
                        radius: 8
                        antialiasing: true
                        color: openFolderMouse.containsMouse
                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.07)

                        RowLayout {
                            id: openFolderRow
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: "󰉋"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 12
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            Text {
                                text: Core.I18n.tr("Abrir carpeta", "Open folder")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                font.italic: false
                                color: Theme.colors.fg
                            }
                        }

                        MouseArea {
                            id: openFolderMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.svc.openWallpapersFolder()
                        }
                    }

                    Rectangle {
                        implicitWidth: clipRow.implicitWidth + 18
                        implicitHeight: 28
                        radius: 8
                        antialiasing: true
                        color: clipMouse.containsMouse
                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.07)

                        RowLayout {
                            id: clipRow
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: "󰅌"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 12
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            Text {
                                text: Core.I18n.tr("Importar desde portapapeles", "Import from clipboard")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                font.italic: false
                                color: Theme.colors.fg
                            }
                        }

                        MouseArea {
                            id: clipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.svc.importFromClipboard()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: root.svc.wallpaperItems.length + Core.I18n.tr(" imágenes", " images")
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }
                }
            }
        }

        // 3-column 16:9 Wallpaper Gallery (unloaded when hidden for zero RAM retention)
        Item {
            Layout.fillWidth: true
            implicitHeight: wallGrid.implicitHeight + 24

            Rectangle {
                visible: parent.y > 1
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
            }

            GridLayout {
                id: wallGrid
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                anchors.topMargin: 12
                columns: 3
                columnSpacing: 10
                rowSpacing: 10

                Repeater {
                    model: root.visible ? root.svc.wallpaperItems : []

                    Rectangle {
                        id: wallTile
                        required property var modelData
                        readonly property bool isCurrent: root.svc.currentWallpaper === modelData.path
                        readonly property bool isUser: !!modelData.userImported
                        readonly property bool hovered: wallMouse.containsMouse || wallDelMouse.containsMouse

                        Layout.fillWidth: true
                        implicitHeight: Math.max(76, Math.round(width * 9 / 16))
                        radius: 10
                        clip: true
                        antialiasing: true
                        color: "#000000"
                        border.width: isCurrent ? 2 : 1
                        border.color: isCurrent
                            ? Theme.colors.accent
                            : (hovered
                                ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.25)
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08))

                        Image {
                            anchors.fill: parent
                            anchors.margins: wallTile.isCurrent ? 2 : 1
                            source: root.visible ? ("file://" + wallTile.modelData.path) : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                            sourceSize: Qt.size(220, 124)
                            smooth: true
                        }

                        MouseArea {
                            id: wallMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.svc.applyWallpaper(wallTile.modelData.path)
                        }

                        // Active checkmark pill
                        Rectangle {
                            visible: wallTile.isCurrent
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.margins: 6
                            width: 18
                            height: 18
                            radius: 9
                            antialiasing: true
                            color: Theme.colors.accent

                            Text {
                                anchors.centerIn: parent
                                text: "󰄬"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 11
                                font.italic: false
                                color: Theme.colors.accentFg
                            }
                        }

                        // Discrete hover delete button (user-imported wallpapers ONLY)
                        Rectangle {
                            visible: wallTile.isUser && wallTile.hovered
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 6
                            width: 20
                            height: 20
                            radius: 10
                            z: 3
                            antialiasing: true
                            color: wallDelMouse.containsMouse
                                ? Theme.colors.urgent
                                : Qt.rgba(0, 0, 0, 0.78)

                            Text {
                                anchors.centerIn: parent
                                text: "×"
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                font.italic: false
                                color: "#FFFFFF"
                            }

                            MouseArea {
                                id: wallDelMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.svc.deleteUserWallpaper(wallTile.modelData.path)
                            }
                        }
                    }
                }
            }
        }
    }

    // Group 3: Shell Style
    SettingsGroup {
        title: Core.I18n.tr("Estilo del shell", "Shell style")

        SettingsChoiceRow {
            label: Core.I18n.tr("Fuente de interfaz", "Interface font")
            description: Core.I18n.tr("Tipografía principal usada en paneles, menús y ajustes.",
                                      "Primary typeface used across panels, menus, and settings.")
            currentValue: Config.appearanceFontFamily
            options: [
                { id: "system",         label: Core.I18n.tr("Sistema", "System") },
                { id: "Inter",          label: "Inter" },
                { id: "JetBrains Mono", label: "JetBrains" },
                { id: "Noto Sans",      label: "Noto Sans" }
            ]
            onSelected: (val) => {
                Config.appearanceFontFamily = val
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Escala de texto", "Text scale")
            description: Core.I18n.tr("Ajusta proporcionalmente los tamaños tipográficos del shell.",
                                      "Proportionally scales shell typography sizes.")
            value: Math.round(Config.appearanceFontScale * 100)
            minVal: 90
            maxVal: 115
            stepSize: 5
            unit: "%"
            onMoved: (val) => {
                Config.appearanceFontScale = Math.round(val) / 100.0
                Config.save()
            }
        }

        SettingsChoiceRow {
            label: Core.I18n.tr("Contraste de tarjetas OLED", "OLED card contrast")
            description: Core.I18n.tr("Intensidad del tono de las superficies sobre fondo negro puro.",
                                      "Surface elevation contrast over pure black OLED backgrounds.")
            currentValue: Config.appearanceSurfaceTone
            options: [
                { id: "pure",     label: Core.I18n.tr("Puro", "Pure") },
                { id: "soft",     label: Core.I18n.tr("Suave", "Soft") },
                { id: "elevated", label: Core.I18n.tr("Elevado", "Elevated") }
            ]
            onSelected: (val) => {
                Config.appearanceSurfaceTone = val
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Redondeo de paneles", "Panel corner radius")
            description: Core.I18n.tr("Radio de esquinas para paneles y contenedores principales.",
                                      "Corner radius for panels and main containers.")
            value: Config.appearancePanelRadius
            minVal: 10
            maxVal: 26
            stepSize: 1
            unit: "px"
            onMoved: (val) => {
                Config.appearancePanelRadius = Math.round(val)
                Config.save()
            }
        }
    }

    // Group 4: Windows & Decoration (Hyprland)
    SettingsGroup {
        title: Core.I18n.tr("Ventanas y decoración (Hyprland)", "Windows & decoration (Hyprland)")

        SettingsSliderRow {
            label: Core.I18n.tr("Espaciado entre ventanas", "Inner window gaps")
            description: Core.I18n.tr("Separación interna entre ventanas en mosaico (gaps_in).",
                                      "Inner spacing between tiled windows (gaps_in).")
            value: Config.hyprGapsIn
            minVal: 0
            maxVal: 20
            stepSize: 1
            unit: "px"
            onMoved: (val) => {
                Config.hyprGapsIn = Math.round(val)
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Margen de pantalla", "Outer screen gaps")
            description: Core.I18n.tr("Separación externa respecto a los bordes del monitor (gaps_out).",
                                      "Outer margin from monitor edges (gaps_out).")
            value: Config.hyprGapsOut
            minVal: 0
            maxVal: 30
            stepSize: 1
            unit: "px"
            onMoved: (val) => {
                Config.hyprGapsOut = Math.round(val)
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Grosor de borde", "Border size")
            description: Core.I18n.tr("Ancho del borde de ventana en píxeles (border_size).",
                                      "Window border thickness in pixels (border_size).")
            value: Config.hyprBorderSize
            minVal: 0
            maxVal: 4
            stepSize: 1
            unit: "px"
            onMoved: (val) => {
                Config.hyprBorderSize = Math.round(val)
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Redondeo de ventanas", "Window rounding")
            description: Core.I18n.tr("Radio de esquinas de las ventanas del compositor (rounding).",
                                      "Compositor window corner radius (rounding).")
            value: Config.hyprRounding
            minVal: 0
            maxVal: 24
            stepSize: 1
            unit: "px"
            onMoved: (val) => {
                Config.hyprRounding = Math.round(val)
                Config.save()
            }
        }

        SettingsSliderRow {
            label: Core.I18n.tr("Opacidad de ventanas inactivas", "Inactive window opacity")
            description: Core.I18n.tr("Transparencia de ventanas sin foco (inactive_opacity).",
                                      "Opacity applied to unfocused windows (inactive_opacity).")
            value: Math.round(Config.hyprInactiveOpacity * 100)
            minVal: 75
            maxVal: 100
            stepSize: 5
            unit: "%"
            onMoved: (val) => {
                Config.hyprInactiveOpacity = Math.round(val) / 100.0
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Desenfoque en ventanas (Blur)", "Window blur")
            description: Core.I18n.tr("Activa el desenfoque de fondo del compositor en superficies translúcidas.",
                                      "Enables compositor background blur on translucent surfaces.")
            checked: Config.hyprBlurEnabled
            onToggled: (next) => {
                Config.hyprBlurEnabled = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Sombras de ventanas", "Window shadows")
            description: Core.I18n.tr("Activa las sombras proyectadas por el compositor Hyprland.",
                                      "Enables drop shadows rendered by Hyprland.")
            checked: Config.hyprShadowEnabled
            onToggled: (next) => {
                Config.hyprShadowEnabled = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: Core.I18n.tr("Desactivar blur y sombras en Modo Juego", "Disable blur & shadows in Game Mode")
            description: Core.I18n.tr("Apaga automáticamente los efectos del compositor al activar Modo Juego.",
                                      "Automatically turns off compositor effects while Game Mode is active.")
            checked: Config.appearanceDisableEffectsInGameMode
            onToggled: (next) => {
                Config.appearanceDisableEffectsInGameMode = next
                Config.save()
            }
        }
    }

    // Group 5: Maintenance
    SettingsGroup {
        title: Core.I18n.tr("Mantenimiento", "Maintenance")

        SettingsActionRow {
            label: Core.I18n.tr("Restablecer valores de Apariencia", "Reset Appearance defaults")
            description: Core.I18n.tr(
                "Restaura overrides de color, tipografía, redondeo y decoración de Hyprland sin borrar tus temas ni wallpapers.",
                "Restores accent override, typography, radius, and Hyprland decoration without deleting your custom themes or wallpapers."
            )
            actionLabel: Core.I18n.tr("Restablecer", "Reset")
            onTriggered: {
                Config.resetAppearanceDefaults()
                overrideInput.text = ""
                root.svc.applyHyprlandAppearance()
            }
        }
    }
}
