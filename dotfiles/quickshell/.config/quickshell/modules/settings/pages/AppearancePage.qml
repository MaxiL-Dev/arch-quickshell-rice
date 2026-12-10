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

    // Theme creator / editor state (full 10-token palette)
    property bool creatorOpen: false
    property string editingThemeId: ""
    property string draftName: ""
    property string draftAccent: "#4FD1A5"
    property string draftAccentFg: ""
    property bool draftAccentFgAuto: true
    property string draftSurface: "#141416"
    property string draftSurfaceAlt: ""
    property bool draftSurfaceAltAuto: true
    property string draftBorder: ""
    property bool draftBorderAuto: true
    property string draftFg: "#EAE3D2"
    property string draftFgMuted: ""
    property bool draftFgMutedAuto: true
    property string draftSuccess: "#4FD1A5"
    property string draftWarning: "#D8B979"
    property string draftUrgent: "#D96B6B"
    property string draftWallpaper: ""
    property string activeDraftToken: "accent"

    // Quick live color overrides state
    property string activeOverrideToken: "accent"
    property bool overridePickerExpanded: false

    // Wallpaper -> Theme link editor state
    property string linkingWallpaperPath: ""

    readonly property var wallpaperTransitionOptions: [
        { id: "none",       label: Core.I18n.tr("Sin animación", "None") },
        { id: "fade",       label: Core.I18n.tr("Fundido", "Fade") },
        { id: "wipe",       label: Core.I18n.tr("Barrido", "Wipe") },
        { id: "slideLeft",  label: Core.I18n.tr("Deslizar izq.", "Slide left") },
        { id: "slideRight", label: Core.I18n.tr("Deslizar der.", "Slide right") },
        { id: "slideDown",  label: Core.I18n.tr("Deslizar abajo", "Slide down") },
        { id: "zoom",       label: Core.I18n.tr("Zoom suave", "Smooth zoom") }
    ]

    readonly property bool hasAnyColorOverride: Config.appearanceAccentOverride !== ""
        || Config.appearanceSurfaceOverride !== ""
        || Config.appearanceFgOverride !== ""
        || Config.appearanceBorderOverride !== ""
        || Config.appearanceSuccessOverride !== ""
        || Config.appearanceWarningOverride !== ""
        || Config.appearanceUrgentOverride !== ""

    readonly property string effectiveDraftAccentFg: draftAccentFgAuto
        ? svc.computeAccentFg(draftAccent)
        : svc.normalizeHex(draftAccentFg, svc.computeAccentFg(draftAccent))
    readonly property string effectiveDraftSurfaceAlt: draftSurfaceAltAuto
        ? svc.deriveSurfaceAlt(draftSurface)
        : svc.normalizeHex(draftSurfaceAlt, svc.deriveSurfaceAlt(draftSurface))
    readonly property string effectiveDraftBorder: draftBorderAuto
        ? svc.deriveBorder(draftSurface, draftFg)
        : svc.normalizeHex(draftBorder, svc.deriveBorder(draftSurface, draftFg))
    readonly property string effectiveDraftFgMuted: draftFgMutedAuto
        ? svc.deriveFgMuted(draftFg)
        : svc.normalizeHex(draftFgMuted, svc.deriveFgMuted(draftFg))

    readonly property var accentSwatches: [
        "#4FD1A5", "#38BDF8", "#6BA4D9", "#89B4FA",
        "#A78BFA", "#CBA6F7", "#F472B6", "#F38BA8",
        "#D96B6B", "#FB923C", "#FACC15", "#A6E3A1",
        "#2DD4BF", "#E5E7EB"
    ]

    readonly property var surfaceSwatches: [
        "#0A0A0C", "#0F1014", "#141416", "#181825",
        "#1B1D24", "#1A1715", "#161B22", "#1C1917",
        "#1E2028", "#24273A"
    ]

    readonly property var borderSwatches: [
        "#262626", "#2E3038", "#3B3F4C", "#45475A",
        "#4C566A", "#3F3A36", "#2A3F38", "#3B2F4A"
    ]

    readonly property var fgSwatches: [
        "#FFFFFF", "#F2F4F8", "#EAE3D2", "#CDD6F4",
        "#E5E9F0", "#D8DEE9", "#D4BE98", "#C0CAF5"
    ]

    readonly property var fgMutedSwatches: [
        "#9C968B", "#A6ADC8", "#9CA3AF", "#888B99",
        "#7F849C", "#94A3B8", "#A89984", "#6C7086"
    ]

    readonly property var successSwatches: [
        "#4FD1A5", "#A6E3A1", "#34D399", "#22C55E",
        "#9ECE6A", "#A3BE8C", "#8AB89B", "#2DD4BF"
    ]

    readonly property var warningSwatches: [
        "#D8B979", "#F9E2AF", "#FBBF24", "#E0AF68",
        "#EBCB8B", "#FAB387", "#F59E0B", "#E68A5C"
    ]

    readonly property var urgentSwatches: [
        "#D96B6B", "#F38BA8", "#EF4444", "#F7768E",
        "#BF616A", "#E06C75", "#FB7185", "#E68A5C"
    ]

    readonly property var accentFgSwatches: [
        "#000000", "#0A0A0C", "#141416", "#EAE3D2", "#FFFFFF"
    ]

    readonly property var draftTokenDefs: [
        { key: "accent",     label: Core.I18n.tr("Acento", "Accent"),           autoCapable: false },
        { key: "accentFg",   label: Core.I18n.tr("Texto acento", "Accent fg"),  autoCapable: true  },
        { key: "surface",    label: Core.I18n.tr("Superficie", "Surface"),      autoCapable: false },
        { key: "surfaceAlt", label: Core.I18n.tr("Hover", "Hover"),             autoCapable: true  },
        { key: "border",     label: Core.I18n.tr("Borde", "Border"),            autoCapable: true  },
        { key: "fg",         label: Core.I18n.tr("Texto", "Text"),              autoCapable: false },
        { key: "fgMuted",    label: Core.I18n.tr("Subtexto", "Muted"),          autoCapable: true  },
        { key: "success",    label: Core.I18n.tr("Éxito", "Success"),           autoCapable: false },
        { key: "warning",    label: Core.I18n.tr("Aviso", "Warning"),           autoCapable: false },
        { key: "urgent",     label: Core.I18n.tr("Urgente", "Urgent"),          autoCapable: false }
    ]

    readonly property var overrideTokenDefs: [
        { key: "accent",  label: Core.I18n.tr("Acento", "Accent") },
        { key: "surface", label: Core.I18n.tr("Superficie", "Surface") },
        { key: "fg",      label: Core.I18n.tr("Texto", "Text") },
        { key: "border",  label: Core.I18n.tr("Borde", "Border") },
        { key: "success", label: Core.I18n.tr("Éxito", "Success") },
        { key: "warning", label: Core.I18n.tr("Aviso", "Warning") },
        { key: "urgent",  label: Core.I18n.tr("Urgente", "Urgent") }
    ]

    function swatchesForToken(tokenKey) {
        switch (tokenKey) {
        case "accent":     return accentSwatches
        case "accentFg":   return accentFgSwatches
        case "surface":    return surfaceSwatches
        case "surfaceAlt": return surfaceSwatches
        case "border":     return borderSwatches
        case "fg":         return fgSwatches
        case "fgMuted":    return fgMutedSwatches
        case "success":    return successSwatches
        case "warning":    return warningSwatches
        case "urgent":     return urgentSwatches
        default:           return accentSwatches
        }
    }

    function getDraftTokenColor(tokenKey) {
        switch (tokenKey) {
        case "accent":     return draftAccent
        case "accentFg":   return effectiveDraftAccentFg
        case "surface":    return draftSurface
        case "surfaceAlt": return effectiveDraftSurfaceAlt
        case "border":     return effectiveDraftBorder
        case "fg":         return draftFg
        case "fgMuted":    return effectiveDraftFgMuted
        case "success":    return draftSuccess
        case "warning":    return draftWarning
        case "urgent":     return draftUrgent
        default:           return draftAccent
        }
    }

    function isDraftTokenAuto(tokenKey) {
        switch (tokenKey) {
        case "accentFg":   return draftAccentFgAuto
        case "surfaceAlt": return draftSurfaceAltAuto
        case "border":     return draftBorderAuto
        case "fgMuted":    return draftFgMutedAuto
        default:           return false
        }
    }

    function isDraftTokenAutoCapable(tokenKey) {
        return tokenKey === "accentFg" || tokenKey === "surfaceAlt" || tokenKey === "border" || tokenKey === "fgMuted"
    }

    function setDraftTokenColor(tokenKey, hex) {
        const norm = svc.normalizeHex(hex, "")
        if (norm === "") return
        switch (tokenKey) {
        case "accent":
            draftAccent = norm
            break
        case "accentFg":
            draftAccentFgAuto = false
            draftAccentFg = norm
            break
        case "surface":
            draftSurface = norm
            break
        case "surfaceAlt":
            draftSurfaceAltAuto = false
            draftSurfaceAlt = norm
            break
        case "border":
            draftBorderAuto = false
            draftBorder = norm
            break
        case "fg":
            draftFg = norm
            break
        case "fgMuted":
            draftFgMutedAuto = false
            draftFgMuted = norm
            break
        case "success":
            draftSuccess = norm
            break
        case "warning":
            draftWarning = norm
            break
        case "urgent":
            draftUrgent = norm
            break
        }
    }

    function setDraftTokenAuto(tokenKey) {
        switch (tokenKey) {
        case "accentFg":   draftAccentFgAuto = true; draftAccentFg = ""; break
        case "surfaceAlt": draftSurfaceAltAuto = true; draftSurfaceAlt = ""; break
        case "border":     draftBorderAuto = true; draftBorder = ""; break
        case "fgMuted":    draftFgMutedAuto = true; draftFgMuted = ""; break
        }
    }

    function getOverrideValue(tokenKey) {
        switch (tokenKey) {
        case "accent":  return Config.appearanceAccentOverride
        case "surface": return Config.appearanceSurfaceOverride
        case "fg":      return Config.appearanceFgOverride
        case "border":  return Config.appearanceBorderOverride
        case "success": return Config.appearanceSuccessOverride
        case "warning": return Config.appearanceWarningOverride
        case "urgent":  return Config.appearanceUrgentOverride
        default:        return ""
        }
    }

    function getEffectiveThemeColor(tokenKey) {
        const col = (tokenKey === "accent") ? Theme.colors.accent
            : (tokenKey === "surface") ? Theme.colors.surface
            : (tokenKey === "fg") ? Theme.colors.fg
            : (tokenKey === "border") ? Theme.colors.border
            : (tokenKey === "success") ? Theme.colors.success
            : (tokenKey === "warning") ? Theme.colors.warning
            : (tokenKey === "urgent") ? Theme.colors.urgent
            : Theme.colors.accent
        return "#" + svc._colorToHex6(col).toUpperCase()
    }

    function setOverrideValue(tokenKey, hex) {
        const norm = hex === "" ? "" : svc.normalizeHex(hex, "")
        switch (tokenKey) {
        case "accent":  Config.appearanceAccentOverride = norm; break
        case "surface": Config.appearanceSurfaceOverride = norm; break
        case "fg":      Config.appearanceFgOverride = norm; break
        case "border":  Config.appearanceBorderOverride = norm; break
        case "success": Config.appearanceSuccessOverride = norm; break
        case "warning": Config.appearanceWarningOverride = norm; break
        case "urgent":  Config.appearanceUrgentOverride = norm; break
        }
        Config.save()
    }

    function _loadDraftFromColors(opts) {
        draftAccent = svc.normalizeHex(opts.accent, "#4FD1A5")
        draftSurface = svc.normalizeHex(opts.surface, "#141416")
        draftFg = svc.normalizeHex(opts.fg, "#EAE3D2")
        draftSuccess = svc.normalizeHex(opts.success, "#4FD1A5")
        draftWarning = svc.normalizeHex(opts.warning, "#D8B979")
        draftUrgent = svc.normalizeHex(opts.urgent, "#D96B6B")

        if (opts.accentFg && svc._isValidHex(opts.accentFg)) {
            draftAccentFgAuto = false
            draftAccentFg = svc.normalizeHex(opts.accentFg, "#000000")
        } else {
            draftAccentFgAuto = true
            draftAccentFg = ""
        }
        if (opts.surfaceAlt && svc._isValidHex(opts.surfaceAlt)) {
            draftSurfaceAltAuto = false
            draftSurfaceAlt = svc.normalizeHex(opts.surfaceAlt, "#1F1F23")
        } else {
            draftSurfaceAltAuto = true
            draftSurfaceAlt = ""
        }
        if (opts.border && svc._isValidHex(opts.border)) {
            draftBorderAuto = false
            draftBorder = svc.normalizeHex(opts.border, "#262626")
        } else {
            draftBorderAuto = true
            draftBorder = ""
        }
        if (opts.fgMuted && svc._isValidHex(opts.fgMuted)) {
            draftFgMutedAuto = false
            draftFgMuted = svc.normalizeHex(opts.fgMuted, "#9C968B")
        } else {
            draftFgMutedAuto = true
            draftFgMuted = ""
        }
        draftWallpaper = opts.wallpaper || ""
        activeDraftToken = "accent"
    }

    function openNewThemeCreator() {
        editingThemeId = ""
        draftName = ""
        _loadDraftFromColors({
            accent: "#" + svc._colorToHex6(Theme.colors.accent).toUpperCase(),
            surface: "#" + svc._colorToHex6(Theme.colors.surface).toUpperCase(),
            fg: "#" + svc._colorToHex6(Theme.colors.fg).toUpperCase(),
            success: "#" + svc._colorToHex6(Theme.colors.success).toUpperCase(),
            warning: "#" + svc._colorToHex6(Theme.colors.warning).toUpperCase(),
            urgent: "#" + svc._colorToHex6(Theme.colors.urgent).toUpperCase(),
            wallpaper: ""
        })
        nameInput.text = ""
        creatorOpen = true
    }

    function openEditThemeCreator(themeObj) {
        if (!themeObj || !themeObj.custom) return
        editingThemeId = themeObj.id
        draftName = themeObj.name || ""
        _loadDraftFromColors({
            accent: themeObj.accent,
            accentFg: themeObj.accentFg,
            surface: themeObj.surface,
            surfaceAlt: themeObj.surfaceAlt,
            border: themeObj.border,
            fg: themeObj.fg,
            fgMuted: themeObj.fgMuted,
            success: themeObj.success,
            warning: themeObj.warning,
            urgent: themeObj.urgent,
            wallpaper: themeObj.wallpaper || ""
        })
        nameInput.text = draftName
        creatorOpen = true
    }

    function openDuplicateThemeCreator(themeObj) {
        if (!themeObj) return
        editingThemeId = ""
        const baseName = (themeObj.name || themeObj.id || "Theme") + " (Custom)"
        draftName = baseName
        _loadDraftFromColors({
            accent: themeObj.accent,
            accentFg: themeObj.accentFg,
            surface: themeObj.surface,
            surfaceAlt: themeObj.surfaceAlt,
            border: themeObj.border,
            fg: themeObj.fg,
            fgMuted: themeObj.fgMuted,
            success: themeObj.success,
            warning: themeObj.warning,
            urgent: themeObj.urgent,
            wallpaper: themeObj.wallpaper || ""
        })
        nameInput.text = draftName
        creatorOpen = true
    }

    function openCreatorFromCurrentOverrides() {
        const cur = svc.findTheme(activeThemeId)
        editingThemeId = ""
        draftName = (cur ? (cur.name || cur.id) : "OLED") + " (Custom)"
        _loadDraftFromColors({
            accent: getEffectiveThemeColor("accent"),
            surface: getEffectiveThemeColor("surface"),
            fg: getEffectiveThemeColor("fg"),
            border: getEffectiveThemeColor("border"),
            success: getEffectiveThemeColor("success"),
            warning: getEffectiveThemeColor("warning"),
            urgent: getEffectiveThemeColor("urgent"),
            wallpaper: cur ? (cur.wallpaper || "") : ""
        })
        nameInput.text = draftName
        creatorOpen = true
    }

    function harmonizeDraftFromAccent() {
        const pal = svc.harmonizePaletteFromAccent(draftAccent)
        draftSurface = pal.surface
        draftSurfaceAltAuto = true
        draftSurfaceAlt = ""
        draftBorderAuto = false
        draftBorder = pal.border
        draftFg = pal.fg
        draftFgMutedAuto = true
        draftFgMuted = ""
        draftAccentFgAuto = true
        draftAccentFg = ""
    }

    function saveDraftTheme() {
        const ok = svc.saveCustomTheme({
            name: draftName,
            accent: draftAccent,
            accentFg: draftAccentFgAuto ? "" : draftAccentFg,
            surface: draftSurface,
            surfaceAlt: draftSurfaceAltAuto ? "" : draftSurfaceAlt,
            border: draftBorderAuto ? "" : draftBorder,
            fg: draftFg,
            fgMuted: draftFgMutedAuto ? "" : draftFgMuted,
            success: draftSuccess,
            warning: draftWarning,
            urgent: draftUrgent,
            wallpaper: draftWallpaper
        }, editingThemeId)
        if (ok) {
            if (hasAnyColorOverride) {
                svc.clearAllColorOverrides()
            }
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

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: root.editingThemeId !== ""
                                ? Core.I18n.tr("Editar tema personalizado", "Edit custom theme")
                                : Core.I18n.tr("Estudio de tema personalizado", "Custom theme studio")
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        // Auto-harmonize palette from accent
                        Rectangle {
                            implicitWidth: harmTxt.implicitWidth + 16
                            implicitHeight: 24
                            radius: 7
                            antialiasing: true
                            color: harmMouse.containsMouse
                                ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.22)
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                            Text {
                                id: harmTxt
                                anchors.centerIn: parent
                                text: Core.I18n.tr("Armonizar paleta", "Harmonize")
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                font.italic: false
                                color: Theme.colors.fg
                            }

                            MouseArea {
                                id: harmMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.harmonizeDraftFromAccent()
                            }
                        }

                        // Extract palette from wallpaper
                        Rectangle {
                            implicitWidth: extractTxt.implicitWidth + 16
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
                                    : Core.I18n.tr("Extraer del wallpaper", "From wallpaper")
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
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.svc.extractPaletteFromImage(root.draftWallpaper || root.svc.currentWallpaper, (colors) => {
                                        if (colors && colors.length > 0) {
                                            root.setDraftTokenColor(root.activeDraftToken, colors[0])
                                        }
                                    })
                                }
                            }
                        }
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

                    // Full 10-token palette selector + interactive HSV Color Picker
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: Core.I18n.tr("Paleta completa (elegí un elemento para editar su color)",
                                               "Full palette (select any token to customize its color)")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        // 10 token chips
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: root.draftTokenDefs

                                Rectangle {
                                    id: tokChip
                                    required property var modelData
                                    readonly property bool sel: root.activeDraftToken === modelData.key
                                    readonly property string tokColor: root.getDraftTokenColor(modelData.key)
                                    readonly property bool tokAuto: root.isDraftTokenAuto(modelData.key)

                                    implicitWidth: tokChipRow.implicitWidth + 16
                                    implicitHeight: 28
                                    radius: 9
                                    antialiasing: true
                                    color: sel
                                        ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.22)
                                        : Theme.colors.surface
                                    border.width: sel ? 1.5 : 1
                                    border.color: sel
                                        ? Theme.colors.accent
                                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                                    RowLayout {
                                        id: tokChipRow
                                        anchors.centerIn: parent
                                        spacing: 6

                                        Rectangle {
                                            width: 12
                                            height: 12
                                            radius: 6
                                            antialiasing: true
                                            color: tokChip.tokColor
                                            border.width: 1
                                            border.color: Qt.rgba(1, 1, 1, 0.24)
                                        }

                                        Text {
                                            text: tokChip.modelData.label + (tokChip.tokAuto ? " · A" : "")
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            font.weight: tokChip.sel ? Font.DemiBold : Font.Normal
                                            font.italic: false
                                            color: Theme.colors.fg
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.activeDraftToken = tokChip.modelData.key
                                    }
                                }
                            }
                        }

                        // Extracted wallpaper palette chips (applies to active token)
                        Flow {
                            visible: root.svc.extractedPalette.length > 0
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: root.svc.extractedPalette

                                Rectangle {
                                    id: extChip
                                    required property string modelData
                                    readonly property bool sel: root.getDraftTokenColor(root.activeDraftToken).toUpperCase() === modelData.toUpperCase()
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
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.setDraftTokenColor(root.activeDraftToken, extChip.modelData)
                                    }
                                }
                            }
                        }

                        // Interactive HSV + Hue + Hex + Swatches picker for the active token
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: draftPicker.implicitHeight + 20
                            radius: 11
                            antialiasing: true
                            color: Qt.rgba(Theme.colors.surface.r, Theme.colors.surface.g, Theme.colors.surface.b, 0.55)
                            border.width: 1
                            border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                            SettingsColorPicker {
                                id: draftPicker
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 10
                                colorHex: root.getDraftTokenColor(root.activeDraftToken)
                                swatches: root.swatchesForToken(root.activeDraftToken)
                                showAutoButton: root.isDraftTokenAutoCapable(root.activeDraftToken)
                                isAuto: root.isDraftTokenAuto(root.activeDraftToken)
                                autoLabel: Core.I18n.tr("Auto", "Auto")
                                onColorPicked: (hex) => root.setDraftTokenColor(root.activeDraftToken, hex)
                                onAutoRequested: root.setDraftTokenAuto(root.activeDraftToken)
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

                    // Rich live OLED preview (shows all 10 tokens)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 74
                        radius: 12
                        antialiasing: true
                        color: root.draftSurface
                        border.width: 1
                        border.color: root.effectiveDraftBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            anchors.topMargin: 9
                            anchors.bottomMargin: 9
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    implicitWidth: prevPillTxt.implicitWidth + 18
                                    implicitHeight: 24
                                    radius: 12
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
                                        color: root.effectiveDraftAccentFg
                                    }
                                }

                                Rectangle {
                                    implicitWidth: prevHoverTxt.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: 8
                                    antialiasing: true
                                    color: root.effectiveDraftSurfaceAlt

                                    Text {
                                        id: prevHoverTxt
                                        anchors.centerIn: parent
                                        text: Core.I18n.tr("Hover", "Hover")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        font.italic: false
                                        color: root.draftFg
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: Core.I18n.tr("Texto principal", "Primary text")
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        font.italic: false
                                        color: root.draftFg
                                    }

                                    Text {
                                        text: Core.I18n.tr("Subtexto y estados", "Muted text & states")
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        font.italic: false
                                        color: root.effectiveDraftFgMuted
                                    }
                                }
                            }

                            // Semantic status strip (success, warning, urgent)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Repeater {
                                    model: [
                                        { label: Core.I18n.tr("Éxito", "Success"), col: root.draftSuccess },
                                        { label: Core.I18n.tr("Aviso", "Warning"), col: root.draftWarning },
                                        { label: Core.I18n.tr("Urgente", "Urgent"), col: root.draftUrgent }
                                    ]

                                    RowLayout {
                                        required property var modelData
                                        spacing: 4

                                        Rectangle {
                                            width: 8
                                            height: 8
                                            radius: 4
                                            antialiasing: true
                                            color: modelData.col
                                        }

                                        Text {
                                            text: modelData.label
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            font.italic: false
                                            color: modelData.col
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }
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
                        readonly property bool hovered: cardMouse.containsMouse || editMouse.containsMouse || dupMouse.containsMouse || delMouse.containsMouse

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
                                    visible: themeCard.isActive && !themeCard.hovered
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

                                // Discrete hover actions: duplicate/customize for any theme, edit & delete for custom themes
                                RowLayout {
                                    visible: themeCard.hovered && themeCard.modelData.id !== "material-you"
                                    spacing: 4

                                    Rectangle {
                                        width: 20
                                        height: 20
                                        radius: 6
                                        antialiasing: true
                                        color: dupMouse.containsMouse ? Theme.colors.accent : Theme.colors.surface

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰆏"
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 10
                                            font.italic: false
                                            color: dupMouse.containsMouse ? Theme.colors.accentFg : Theme.colors.fg
                                        }

                                        MouseArea {
                                            id: dupMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.openDuplicateThemeCreator(themeCard.modelData)
                                        }
                                    }

                                    Rectangle {
                                        visible: themeCard.isCustom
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
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.openEditThemeCreator(themeCard.modelData)
                                        }
                                    }

                                    Rectangle {
                                        visible: themeCard.isCustom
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
                                            acceptedButtons: Qt.LeftButton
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

        // Quick Live Color Overrides (7 tokens + interactive picker + Save as Theme)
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
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            text: Core.I18n.tr("Personalización rápida de colores", "Quick color overrides")
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        Text {
                            text: root.hasAnyColorOverride
                                ? Core.I18n.tr("Overrides en vivo activos sobre el tema actual.",
                                               "Live color overrides active on top of the current theme.")
                                : Core.I18n.tr("Ajustá acento, superficie, texto o estados al vuelo con selector libre.",
                                               "Tweak accent, surface, text, or status colors on the fly with a free picker.")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }
                    }

                    Rectangle {
                        visible: root.hasAnyColorOverride
                        implicitWidth: saveOvTxt.implicitWidth + 16
                        implicitHeight: 26
                        radius: 8
                        antialiasing: true
                        color: saveOvMouse.containsMouse
                            ? Qt.darker(Theme.colors.accent, 1.08)
                            : Theme.colors.accent

                        Text {
                            id: saveOvTxt
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Guardar como tema", "Save as theme")
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: Theme.colors.accentFg
                        }

                        MouseArea {
                            id: saveOvMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openCreatorFromCurrentOverrides()
                        }
                    }

                    Rectangle {
                        visible: root.hasAnyColorOverride
                        implicitWidth: resetAccTxt.implicitWidth + 16
                        implicitHeight: 26
                        radius: 8
                        antialiasing: true
                        color: resetAccMouse.containsMouse
                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)
                            : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)

                        Text {
                            id: resetAccTxt
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Usar del tema", "Reset colors")
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        MouseArea {
                            id: resetAccMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.svc.clearAllColorOverrides()
                        }
                    }
                }

                // 7 live override token selector chips + toggle picker button
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: root.overrideTokenDefs

                            Rectangle {
                                id: ovChip
                                required property var modelData
                                readonly property bool sel: root.activeOverrideToken === modelData.key
                                readonly property bool overridden: root.getOverrideValue(modelData.key) !== ""
                                readonly property string dispColor: root.getEffectiveThemeColor(modelData.key)

                                implicitWidth: ovChipRow.implicitWidth + 14
                                implicitHeight: 26
                                radius: 8
                                antialiasing: true
                                color: sel
                                    ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.22)
                                    : Theme.colors.surface
                                border.width: sel ? 1.5 : 1
                                border.color: sel
                                    ? Theme.colors.accent
                                    : (overridden
                                        ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.55)
                                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10))

                                RowLayout {
                                    id: ovChipRow
                                    anchors.centerIn: parent
                                    spacing: 5

                                    Rectangle {
                                        width: 11
                                        height: 11
                                        radius: 6
                                        antialiasing: true
                                        color: ovChip.dispColor
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, 0.24)
                                    }

                                    Text {
                                        text: ovChip.modelData.label + (ovChip.overridden ? " •" : "")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: ovChip.sel ? Font.DemiBold : Font.Normal
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.activeOverrideToken === ovChip.modelData.key) {
                                            root.overridePickerExpanded = !root.overridePickerExpanded
                                        } else {
                                            root.activeOverrideToken = ovChip.modelData.key
                                            root.overridePickerExpanded = true
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: pickTogRow.implicitWidth + 16
                        implicitHeight: 26
                        radius: 8
                        antialiasing: true
                        color: root.overridePickerExpanded
                            ? Theme.colors.accent
                            : (pickTogMouse.containsMouse
                                ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08))

                        RowLayout {
                            id: pickTogRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: "󰈊"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 11
                                font.italic: false
                                color: root.overridePickerExpanded ? Theme.colors.accentFg : Theme.colors.fg
                            }

                            Text {
                                text: root.overridePickerExpanded
                                    ? Core.I18n.tr("Ocultar", "Hide")
                                    : Core.I18n.tr("Selector", "Picker")
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                font.italic: false
                                color: root.overridePickerExpanded ? Theme.colors.accentFg : Theme.colors.fg
                            }
                        }

                        MouseArea {
                            id: pickTogMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.overridePickerExpanded = !root.overridePickerExpanded
                        }
                    }
                }

                // Compact swatches strip when picker is collapsed
                Flow {
                    visible: !root.overridePickerExpanded
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.swatchesForToken(root.activeOverrideToken)

                        Rectangle {
                            id: ovDot
                            required property string modelData
                            readonly property bool sel: root.getOverrideValue(root.activeOverrideToken).toUpperCase() === modelData.toUpperCase()
                            width: 20
                            height: 20
                            radius: 10
                            antialiasing: true
                            color: modelData
                            border.width: sel ? 2 : 1
                            border.color: sel ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.16)

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.setOverrideValue(root.activeOverrideToken, ovDot.modelData)
                            }
                        }
                    }
                }

                // Expandable full interactive HSV color picker for the active override token
                Rectangle {
                    visible: root.overridePickerExpanded
                    Layout.fillWidth: true
                    implicitHeight: ovPicker.implicitHeight + 20
                    radius: 11
                    antialiasing: true
                    color: "#000000"
                    border.width: 1
                    border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                    SettingsColorPicker {
                        id: ovPicker
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        colorHex: root.getEffectiveThemeColor(root.activeOverrideToken)
                        swatches: root.swatchesForToken(root.activeOverrideToken)
                        showAutoButton: true
                        isAuto: root.getOverrideValue(root.activeOverrideToken) === ""
                        autoLabel: Core.I18n.tr("Del tema", "From theme")
                        onColorPicked: (hex) => root.setOverrideValue(root.activeOverrideToken, hex)
                        onAutoRequested: root.setOverrideValue(root.activeOverrideToken, "")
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

        // Inline Wallpaper -> Theme link editor (when user clicks the theme icon on a wallpaper tile)
        Item {
            visible: root.linkingWallpaperPath !== ""
            Layout.fillWidth: true
            implicitHeight: wallLinkCard.implicitHeight + 16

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
                id: wallLinkCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                implicitHeight: wallLinkCol.implicitHeight + 24
                radius: 12
                antialiasing: true
                color: "#000000"
                border.width: 1
                border.color: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.35)

                ColumnLayout {
                    id: wallLinkCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "󰏘"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 14
                            font.italic: false
                            color: Theme.colors.accent
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                            text: Core.I18n.tr("Tema asociado a: ", "Linked theme for: ") + root.fileBaseName(root.linkingWallpaperPath)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        Rectangle {
                            width: 24
                            height: 24
                            radius: 7
                            antialiasing: true
                            color: closeLinkMouse.containsMouse
                                ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)
                                : Theme.colors.surface

                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 11
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }

                            MouseArea {
                                id: closeLinkMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.linkingWallpaperPath = ""
                            }
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6

                        // "None" chip (clear link)
                        Rectangle {
                            readonly property string curLink: Config.appearanceWallpaperThemes[root.linkingWallpaperPath] || ""
                            readonly property bool sel: curLink === ""
                            implicitWidth: noneLinkTxt.implicitWidth + 16
                            implicitHeight: 26
                            radius: 8
                            antialiasing: true
                            color: sel ? Theme.colors.accent : Theme.colors.surface
                            border.width: 1
                            border.color: sel
                                ? Theme.colors.accent
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                            Text {
                                id: noneLinkTxt
                                anchors.centerIn: parent
                                text: Core.I18n.tr("Ninguno", "None")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: sel ? Font.DemiBold : Font.Normal
                                font.italic: false
                                color: sel ? Theme.colors.accentFg : Theme.colors.fg
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.svc.setWallpaperThemeLink(root.linkingWallpaperPath, "")
                                    root.linkingWallpaperPath = ""
                                }
                            }
                        }

                        Repeater {
                            model: root.linkingWallpaperPath !== "" ? root.svc.themes : []

                            Rectangle {
                                id: linkThemeChip
                                required property var modelData
                                readonly property string curLink: Config.appearanceWallpaperThemes[root.linkingWallpaperPath] || ""
                                readonly property bool sel: curLink === modelData.id

                                implicitWidth: linkThemeRow.implicitWidth + 16
                                implicitHeight: 26
                                radius: 8
                                antialiasing: true
                                color: sel
                                    ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.22)
                                    : Theme.colors.surface
                                border.width: sel ? 1.5 : 1
                                border.color: sel
                                    ? Theme.colors.accent
                                    : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                                RowLayout {
                                    id: linkThemeRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        antialiasing: true
                                        color: linkThemeChip.modelData.accent || "#4FD1A5"
                                    }

                                    Text {
                                        text: linkThemeChip.modelData.name || linkThemeChip.modelData.id
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: linkThemeChip.sel ? Font.DemiBold : Font.Normal
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.svc.setWallpaperThemeLink(root.linkingWallpaperPath, linkThemeChip.modelData.id)
                                        if (root.svc.currentWallpaper === root.linkingWallpaperPath && Config.appearanceAutoThemeFromWallpaper) {
                                            root.svc.applyTheme(linkThemeChip.modelData.id)
                                        }
                                        root.linkingWallpaperPath = ""
                                    }
                                }
                            }
                        }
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
                        readonly property bool isLinking: root.linkingWallpaperPath === modelData.path
                        readonly property string linkedThemeId: (Config.appearanceWallpaperThemes && Config.appearanceWallpaperThemes[modelData.path]) || ""
                        readonly property var linkedThemeObj: linkedThemeId !== "" ? root.svc.findTheme(linkedThemeId) : null
                        readonly property bool hovered: wallMouse.containsMouse || wallLinkMouse.containsMouse || wallDelMouse.containsMouse

                        Layout.fillWidth: true
                        implicitHeight: Math.max(76, Math.round(width * 9 / 16))
                        radius: 10
                        clip: true
                        antialiasing: true
                        color: "#000000"
                        border.width: (isCurrent || isLinking) ? 2 : 1
                        border.color: (isCurrent || isLinking)
                            ? Theme.colors.accent
                            : (hovered
                                ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.25)
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08))

                        Image {
                            anchors.fill: parent
                            anchors.margins: (wallTile.isCurrent || wallTile.isLinking) ? 2 : 1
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

                        // Linked theme pill badge (bottom-left)
                        Rectangle {
                            visible: wallTile.linkedThemeObj !== null
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.margins: 6
                            implicitWidth: Math.min(parent.width - 12, linkedPillRow.implicitWidth + 12)
                            implicitHeight: 18
                            radius: 9
                            z: 2
                            antialiasing: true
                            color: Qt.rgba(0, 0, 0, 0.78)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.12)

                            RowLayout {
                                id: linkedPillRow
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 4

                                Rectangle {
                                    width: 7
                                    height: 7
                                    radius: 4
                                    antialiasing: true
                                    color: wallTile.linkedThemeObj ? (wallTile.linkedThemeObj.accent || "#4FD1A5") : "#4FD1A5"
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: wallTile.linkedThemeObj ? (wallTile.linkedThemeObj.name || wallTile.linkedThemeObj.id) : ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: "#F2F4F8"
                                }
                            }
                        }

                        // Top-right hover actions: Link theme + Delete (if user-imported)
                        RowLayout {
                            visible: wallTile.hovered || wallTile.isLinking
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 6
                            spacing: 4
                            z: 3

                            Rectangle {
                                width: 20
                                height: 20
                                radius: 10
                                antialiasing: true
                                color: (wallLinkMouse.containsMouse || wallTile.isLinking)
                                    ? Theme.colors.accent
                                    : Qt.rgba(0, 0, 0, 0.78)

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰏘"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 10
                                    font.italic: false
                                    color: (wallLinkMouse.containsMouse || wallTile.isLinking)
                                        ? Theme.colors.accentFg
                                        : "#FFFFFF"
                                }

                                MouseArea {
                                    id: wallLinkMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.linkingWallpaperPath = (root.linkingWallpaperPath === wallTile.modelData.path)
                                            ? ""
                                            : wallTile.modelData.path
                                    }
                                }
                            }

                            Rectangle {
                                visible: wallTile.isUser
                                width: 20
                                height: 20
                                radius: 10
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
                                    onClicked: {
                                        if (root.linkingWallpaperPath === wallTile.modelData.path) {
                                            root.linkingWallpaperPath = ""
                                        }
                                        root.svc.deleteUserWallpaper(wallTile.modelData.path)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Auto-apply linked theme toggle
        SettingsToggleRow {
            label: Core.I18n.tr("Aplicar tema asociado automáticamente", "Auto-apply linked theme")
            description: Core.I18n.tr(
                "Al cambiar a un wallpaper que tiene un tema vinculado, aplica ese tema de inmediato.",
                "Automatically switches to the linked theme whenever you select that wallpaper."
            )
            checked: Config.appearanceAutoThemeFromWallpaper
            onToggled: (next) => {
                Config.appearanceAutoThemeFromWallpaper = next
                Config.save()
            }
        }

        // Wallpaper transition animation selector (7 options)
        Item {
            Layout.fillWidth: true
            implicitHeight: wallTransCol.implicitHeight + 24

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
                id: wallTransCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: Core.I18n.tr("Animación al cambiar de wallpaper", "Wallpaper transition animation")
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.colors.fg
                    }

                    Text {
                        text: Core.I18n.tr(
                            "Efecto visual de transición al cambiar el fondo de pantalla (compatible con software y swww).",
                            "Visual transition effect when switching wallpapers (works in software mode and swww)."
                        )
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.wallpaperTransitionOptions

                        Rectangle {
                            id: trChip
                            required property var modelData
                            readonly property bool sel: Config.appearanceWallpaperTransition === modelData.id

                            implicitWidth: trChipTxt.implicitWidth + 18
                            implicitHeight: 28
                            radius: 8
                            antialiasing: true
                            color: sel
                                ? Theme.colors.accent
                                : (trChipMouse.containsMouse ? Theme.colors.surfaceHover : Theme.colors.surface)
                            border.width: 1
                            border.color: sel
                                ? Theme.colors.accent
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.10)

                            Text {
                                id: trChipTxt
                                anchors.centerIn: parent
                                text: trChip.modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: trChip.sel ? Font.DemiBold : Font.Normal
                                font.italic: false
                                color: trChip.sel ? Theme.colors.accentFg : Theme.colors.fg
                            }

                            MouseArea {
                                id: trChipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Config.appearanceWallpaperTransition = trChip.modelData.id
                                    Config.save()
                                }
                            }
                        }
                    }
                }
            }
        }

        // Transition duration slider (visible when animation is active)
        SettingsSliderRow {
            visible: Config.appearanceWallpaperTransition !== "none"
            label: Core.I18n.tr("Duración de la transición", "Transition duration")
            description: Core.I18n.tr(
                "Velocidad de la animación al cambiar de fondo de pantalla.",
                "Duration of the wallpaper switch animation."
            )
            value: Config.appearanceWallpaperTransitionMs
            minVal: 200
            maxVal: 1200
            stepSize: 50
            unit: " ms"
            onMoved: (val) => {
                Config.appearanceWallpaperTransitionMs = Math.round(val / 50) * 50
                Config.save()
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
                root.svc.applyHyprlandAppearance()
            }
        }
    }
}
