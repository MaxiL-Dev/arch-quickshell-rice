pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Bar & Island geometry and behavior
    property alias notchMode: adapter.notchMode
    property alias islandScale: adapter.islandScale
    property alias islandHeight: adapter.islandHeight
    property alias islandCollapsedWidth: adapter.islandCollapsedWidth
    property alias islandTopGap: adapter.islandTopGap
    property alias islandSatelliteGap: adapter.islandSatelliteGap
    property alias islandCollapsedRadius: adapter.islandCollapsedRadius
    property alias islandExpandedRadius: adapter.islandExpandedRadius
    property alias showLeftSatellite: adapter.showLeftSatellite
    property alias showVinylCover: adapter.showVinylCover
    property alias showRightSatellite: adapter.showRightSatellite
    property alias gameModeBarHeight: adapter.gameModeBarHeight
    property alias gameModeClusterGap: adapter.gameModeClusterGap
    property alias gameModeIconScale: adapter.gameModeIconScale
    property alias gameModePopupGap: adapter.gameModePopupGap

    // Compatibility aliases & additional layout tokens
    property alias collapsedWidth: adapter.islandCollapsedWidth
    property alias collapsedHeight: adapter.islandHeight
    property alias expandedHeight: adapter.expandedHeight
    property alias edgeGap: adapter.islandTopGap
    property alias satelliteGap: adapter.islandSatelliteGap
    property alias innerPadding: adapter.innerPadding
    property alias cornerRadius: adapter.islandCollapsedRadius
    property alias expandedRadius: adapter.islandExpandedRadius

    // Island behavior & status
    property alias showStatusIcons: adapter.showStatusIcons
    property alias alwaysShowMediaPill: adapter.showLeftSatellite
    property alias stageLiftOnHover: adapter.motionIslandHover
    property alias gameMode: adapter.gameMode
    property alias reducedMotion: adapter.reducedMotion

    // Motion & Animations
    property alias motionSpeed: adapter.motionSpeed
    property alias motionCurve: adapter.motionCurve
    property alias motionIslandHover: adapter.motionIslandHover
    property alias motionHoverScale: adapter.motionHoverScale
    property alias motionVinylSpin: adapter.motionVinylSpin
    property alias motionVinylDurationSec: adapter.motionVinylDurationSec
    property alias motionPageFade: adapter.motionPageFade
    property alias motionPowerHoldMs: adapter.motionPowerHoldMs
    property alias hyprAnimationsEnabled: adapter.hyprAnimationsEnabled
    property alias hyprAnimPreset: adapter.hyprAnimPreset
    property alias hyprWindowStyle: adapter.hyprWindowStyle
    property alias hyprWorkspaceStyle: adapter.hyprWorkspaceStyle
    property alias motionDisableHyprInGameMode: adapter.motionDisableHyprInGameMode
    property alias motionReduceShellInGameMode: adapter.motionReduceShellInGameMode

    // System, Input, Apps & Keybinds
    property alias sysUiLanguage: adapter.sysUiLanguage
    property alias sysKbLayout: adapter.sysKbLayout
    property alias sysMouseSensitivity: adapter.sysMouseSensitivity
    property alias sysMouseAccelProfile: adapter.sysMouseAccelProfile
    property alias sysTouchpadNaturalScroll: adapter.sysTouchpadNaturalScroll
    property alias sysTouchpadTapToClick: adapter.sysTouchpadTapToClick
    property alias sysFollowMouse: adapter.sysFollowMouse
    property alias sysTerminalApp: adapter.sysTerminalApp
    property alias sysScreenshotMode: adapter.sysScreenshotMode
    property alias sysScreenshotDir: adapter.sysScreenshotDir
    property alias sysScreenshotDelaySec: adapter.sysScreenshotDelaySec
    property alias sysKeybinds: adapter.sysKeybinds

    signal settingsImported()

    readonly property bool effectiveReducedMotion: reducedMotion || (motionReduceShellInGameMode && gameMode)

    function animDuration(baseMs) {
        if (effectiveReducedMotion) return 0
        const spd = Math.max(0.5, Math.min(2.0, Number(motionSpeed) || 1.0))
        return Math.max(40, Math.round(baseMs / spd))
    }

    function animEasingType() {
        switch (motionCurve) {
        case "snappy": return Easing.OutQuart
        case "bouncy": return Easing.OutBack
        case "linear": return Easing.Linear
        default: return Easing.OutCubic
        }
    }

    function animOvershoot() {
        return motionCurve === "bouncy" ? 1.15 : 0
    }

    // Launcher
    property alias launcherSortMode: adapter.launcherSortMode
    property alias launcherPrioritizeNameMatch: adapter.launcherPrioritizeNameMatch
    property alias launcherFuzzySearch: adapter.launcherFuzzySearch
    property alias launcherSearchDescriptions: adapter.launcherSearchDescriptions
    property alias launcherShowTerminalApps: adapter.launcherShowTerminalApps
    property alias launcherClearOnClose: adapter.launcherClearOnClose
    property alias launcherWidth: adapter.launcherWidth
    property alias launcherMaxVisible: adapter.launcherMaxVisible
    property alias launcherVisibleRows: adapter.launcherMaxVisible
    property alias launcherShowIcons: adapter.launcherShowIcons
    property alias launcherIconSize: adapter.launcherIconSize
    property alias launcherShowDescriptions: adapter.launcherShowDescriptions
    property alias launcherRowHeight: adapter.launcherRowHeight

    // Theme & Control Center layout
    property alias activeTheme: adapter.activeTheme
    property alias appearanceActiveTheme: adapter.appearanceActiveTheme
    property alias appearanceActiveWallpaper: adapter.appearanceActiveWallpaper
    property alias appearanceAutoThemeFromWallpaper: adapter.appearanceAutoThemeFromWallpaper
    property alias appearanceWallpaperThemes: adapter.appearanceWallpaperThemes
    property alias appearanceWallpaperTransition: adapter.appearanceWallpaperTransition
    property alias appearanceWallpaperTransitionMs: adapter.appearanceWallpaperTransitionMs
    property alias appearanceAccentOverride: adapter.appearanceAccentOverride
    property alias appearanceSurfaceOverride: adapter.appearanceSurfaceOverride
    property alias appearanceFgOverride: adapter.appearanceFgOverride
    property alias appearanceUrgentOverride: adapter.appearanceUrgentOverride
    property alias appearanceSuccessOverride: adapter.appearanceSuccessOverride
    property alias appearanceWarningOverride: adapter.appearanceWarningOverride
    property alias appearanceBorderOverride: adapter.appearanceBorderOverride
    property alias appearanceSurfaceTone: adapter.appearanceSurfaceTone
    property alias appearanceFontFamily: adapter.appearanceFontFamily
    property alias appearanceFontScale: adapter.appearanceFontScale
    property alias appearancePanelRadius: adapter.appearancePanelRadius
    property alias hyprGapsIn: adapter.hyprGapsIn
    property alias hyprGapsOut: adapter.hyprGapsOut
    property alias hyprBorderSize: adapter.hyprBorderSize
    property alias hyprRounding: adapter.hyprRounding
    property alias hyprInactiveOpacity: adapter.hyprInactiveOpacity
    property alias hyprBlurEnabled: adapter.hyprBlurEnabled
    property alias hyprShadowEnabled: adapter.hyprShadowEnabled
    property alias appearanceDisableEffectsInGameMode: adapter.appearanceDisableEffectsInGameMode
    property alias controlCenterLayout: adapter.controlCenterLayout
    property alias ccSeparateGameMode: adapter.ccSeparateGameMode
    property alias ccNormalModules: adapter.ccNormalModules
    property alias ccGameModeModules: adapter.ccGameModeModules
    property alias ccWidth: adapter.ccWidth
    property alias ccModuleSpacing: adapter.ccModuleSpacing
    property alias ccCompactInGameMode: adapter.ccCompactInGameMode
    property alias ccShowSliderPercent: adapter.ccShowSliderPercent
    property alias ccAutoCloseOnAction: adapter.ccAutoCloseOnAction
    property alias ccResetSubmenuOnClose: adapter.ccResetSubmenuOnClose
    property alias ccSubmenuPlacement: adapter.ccSubmenuPlacement

    // Clock & Date
    property alias clockUse24h: adapter.clockUse24h
    property alias clockShowAmPm: adapter.clockShowAmPm
    property alias clockShowSeconds: adapter.clockShowSeconds
    property alias clockLeadingZero: adapter.clockLeadingZero
    property alias clockPillDateMode: adapter.clockPillDateMode
    property alias clockFontSize: adapter.clockFontSize
    property alias clockFontWeight: adapter.clockFontWeight
    property alias clockClickAction: adapter.clockClickAction
    property alias calendarFirstDay: adapter.calendarFirstDay
    property alias calendarLocale: adapter.calendarLocale
    property alias calendarHighlightWeekends: adapter.calendarHighlightWeekends
    property alias calendarShowAdjacentDays: adapter.calendarShowAdjacentDays
    property alias clockWeekShowBigClock: adapter.clockWeekShowBigClock

    // Notifications
    property alias notifAutoDndGameMode: adapter.notifAutoDndGameMode
    property alias notifAllowCriticalInDnd: adapter.notifAllowCriticalInDnd
    property alias notifPauseOnHover: adapter.notifPauseOnHover
    property alias notifClickToDismiss: adapter.notifClickToDismiss
    property alias notifShowPopups: adapter.notifShowPopups
    property alias notifTimeoutSec: adapter.notifTimeoutSec
    property alias notifOverrideAppTimeout: adapter.notifOverrideAppTimeout
    property alias notifToastWidth: adapter.notifToastWidth
    property alias notifMaxBodyLines: adapter.notifMaxBodyLines
    property alias notifShowIcons: adapter.notifShowIcons
    property alias notifHidePreview: adapter.notifHidePreview
    property alias notifShowProgressBar: adapter.notifShowProgressBar
    property alias notifSaveHistory: adapter.notifSaveHistory
    property alias notifMaxHistory: adapter.notifMaxHistory
    property alias notifMutedApps: adapter.notifMutedApps
    property alias notifMutedSkipHistory: adapter.notifMutedSkipHistory

    // Lock Screen
    property alias lockBgMode: adapter.lockBgMode
    property alias lockBlurRadius: adapter.lockBlurRadius
    property alias lockDimOpacity: adapter.lockDimOpacity
    property alias lockShowClock: adapter.lockShowClock
    property alias lockClockSize: adapter.lockClockSize
    property alias lockShowDate: adapter.lockShowDate
    property alias lockShowSeconds: adapter.lockShowSeconds
    property alias lockClockPosition: adapter.lockClockPosition
    property alias lockShowGreeting: adapter.lockShowGreeting
    property alias lockCustomGreeting: adapter.lockCustomGreeting
    property alias lockInputWidth: adapter.lockInputWidth
    property alias lockShowSubmitButton: adapter.lockShowSubmitButton
    property alias lockHideInputUntilTyping: adapter.lockHideInputUntilTyping
    property alias lockShowCapsLock: adapter.lockShowCapsLock
    property alias lockClearOnFail: adapter.lockClearOnFail
    property alias lockGraceSeconds: adapter.lockGraceSeconds
    property alias lockShowStatus: adapter.lockShowStatus
    property alias lockShowKeyboardLayout: adapter.lockShowKeyboardLayout
    property alias lockShowMedia: adapter.lockShowMedia
    property alias lockShowPowerButtons: adapter.lockShowPowerButtons

    readonly property var _defaultCcNormalModules: ["wifi", "dnd", "lock", "bluetooth", "gameMode", "nightLight", "audio", "display", "notifications"]
    readonly property var _defaultCcGameModeModules: ["gameMode", "dnd", "nightLight", "audio", "sysmon", "media"]
    readonly property var _knownCcModuleIds: [
        "wifi", "bluetooth", "dnd", "gameMode", "docker",
        "lock", "nightLight", "settings", "power", "screenshot",
        "audio", "display", "media", "sysmon", "notifications"
    ]

    function _sanitizeCcModuleList(rawList, fallbackList) {
        const out = []
        const seen = {}
        if (rawList && rawList.length !== undefined) {
            for (let i = 0; i < rawList.length; i++) {
                const id = String(rawList[i] || "").trim()
                if (id !== "" && _knownCcModuleIds.indexOf(id) !== -1 && !seen[id]) {
                    seen[id] = true
                    out.push(id)
                }
            }
        }
        if (out.length === 0 && rawList && rawList.length === 0) {
            // Preserve intentional empty list if user explicitly emptied it; fallback only on corrupted non-empty data
            return []
        }
        return out.length > 0 ? out : fallbackList.slice()
    }

    function _validateLoadedConfig() {
        if (!Array.isArray(adapter.ccNormalModules) && adapter.ccNormalModules.length === undefined) {
            adapter.ccNormalModules = _defaultCcNormalModules.slice()
        } else {
            const hadItems = adapter.ccNormalModules.length > 0
            const cleanNormal = _sanitizeCcModuleList(adapter.ccNormalModules, _defaultCcNormalModules)
            if (hadItems && cleanNormal.length === 0) {
                adapter.ccNormalModules = _defaultCcNormalModules.slice()
            } else {
                adapter.ccNormalModules = cleanNormal
            }
        }

        if (!Array.isArray(adapter.ccGameModeModules) && adapter.ccGameModeModules.length === undefined) {
            adapter.ccGameModeModules = _defaultCcGameModeModules.slice()
        } else {
            const hadGameItems = adapter.ccGameModeModules.length > 0
            const cleanGame = _sanitizeCcModuleList(adapter.ccGameModeModules, _defaultCcGameModeModules)
            if (hadGameItems && cleanGame.length === 0) {
                adapter.ccGameModeModules = _defaultCcGameModeModules.slice()
            } else {
                adapter.ccGameModeModules = cleanGame
            }
        }

        adapter.ccWidth = Math.max(350, Math.min(460, Math.round(Number(adapter.ccWidth) || 390)))
        adapter.ccModuleSpacing = Math.max(6, Math.min(16, Math.round(Number(adapter.ccModuleSpacing) || 10)))
        if (adapter.ccSubmenuPlacement !== "right" && adapter.ccSubmenuPlacement !== "bottom") {
            adapter.ccSubmenuPlacement = "right"
        }

        if (adapter.lockBgMode !== "blurred" && adapter.lockBgMode !== "wallpaper" && adapter.lockBgMode !== "oled") {
            adapter.lockBgMode = "blurred"
        }
        adapter.lockBlurRadius = Math.max(2, Math.min(24, Math.round(Number(adapter.lockBlurRadius) || 12)))
        const rawDim = Number(adapter.lockDimOpacity)
        adapter.lockDimOpacity = isNaN(rawDim) ? 0.35 : Math.max(0.0, Math.min(0.80, Math.round(rawDim * 20) / 20))
        adapter.lockClockSize = Math.max(56, Math.min(120, Math.round(Number(adapter.lockClockSize) || 84)))
        if (adapter.lockClockPosition !== "top" && adapter.lockClockPosition !== "center") {
            adapter.lockClockPosition = "top"
        }
        adapter.lockInputWidth = Math.max(220, Math.min(360, Math.round(Number(adapter.lockInputWidth) || 280)))
        const rawGrace = Number(adapter.lockGraceSeconds)
        adapter.lockGraceSeconds = isNaN(rawGrace) ? 0 : Math.max(0, Math.min(15, Math.round(rawGrace)))

        const rawSpeed = Number(adapter.motionSpeed)
        adapter.motionSpeed = isNaN(rawSpeed) ? 1.0 : Math.max(0.5, Math.min(2.0, Math.round(rawSpeed * 10) / 10))
        if (adapter.motionCurve !== "smooth" && adapter.motionCurve !== "snappy"
                && adapter.motionCurve !== "bouncy" && adapter.motionCurve !== "linear") {
            adapter.motionCurve = "smooth"
        }
        const rawHoverScale = Number(adapter.motionHoverScale)
        adapter.motionHoverScale = isNaN(rawHoverScale) ? 1.06 : Math.max(1.02, Math.min(1.10, Math.round(rawHoverScale * 100) / 100))
        adapter.motionVinylDurationSec = Math.max(6, Math.min(24, Math.round(Number(adapter.motionVinylDurationSec) || 13)))
        adapter.motionPowerHoldMs = Math.max(500, Math.min(2000, Math.round((Number(adapter.motionPowerHoldMs) || 1000) / 100) * 100))
        if (adapter.hyprAnimPreset !== "fast" && adapter.hyprAnimPreset !== "balanced" && adapter.hyprAnimPreset !== "fluid") {
            adapter.hyprAnimPreset = "balanced"
        }
        if (adapter.hyprWindowStyle !== "popin" && adapter.hyprWindowStyle !== "slide" && adapter.hyprWindowStyle !== "none") {
            adapter.hyprWindowStyle = "popin"
        }
        if (adapter.hyprWorkspaceStyle !== "slide" && adapter.hyprWorkspaceStyle !== "fade" && adapter.hyprWorkspaceStyle !== "none") {
            adapter.hyprWorkspaceStyle = "slide"
        }

        if (adapter.sysUiLanguage !== "es" && adapter.sysUiLanguage !== "en") {
            adapter.sysUiLanguage = "es"
        }
        if (adapter.sysKbLayout !== "latam" && adapter.sysKbLayout !== "es"
                && adapter.sysKbLayout !== "us" && adapter.sysKbLayout !== "latam,us") {
            adapter.sysKbLayout = "latam"
        }
        const rawSens = Number(adapter.sysMouseSensitivity)
        adapter.sysMouseSensitivity = isNaN(rawSens) ? 0.0 : Math.max(-0.8, Math.min(1.0, Math.round(rawSens * 10) / 10))
        if (adapter.sysMouseAccelProfile !== "adaptive" && adapter.sysMouseAccelProfile !== "flat") {
            adapter.sysMouseAccelProfile = "adaptive"
        }
        if (adapter.sysTerminalApp !== "foot" && adapter.sysTerminalApp !== "alacritty"
                && adapter.sysTerminalApp !== "ghostty" && adapter.sysTerminalApp !== "kitty") {
            adapter.sysTerminalApp = "foot"
        }
        if (adapter.sysScreenshotMode !== "both" && adapter.sysScreenshotMode !== "clipboard" && adapter.sysScreenshotMode !== "save") {
            adapter.sysScreenshotMode = "both"
        }
        if (typeof adapter.sysScreenshotDir !== "string" || adapter.sysScreenshotDir.trim() === "") {
            adapter.sysScreenshotDir = "~/Imágenes/Capturas"
        }
        const rawDelay = Number(adapter.sysScreenshotDelaySec)
        adapter.sysScreenshotDelaySec = isNaN(rawDelay) ? 0 : Math.max(0, Math.min(5, Math.round(rawDelay)))
        adapter.sysKeybinds = _sanitizeKeybinds(adapter.sysKeybinds)

        // Appearance validation
        if (typeof adapter.appearanceActiveTheme !== "string") adapter.appearanceActiveTheme = ""
        if (adapter.appearanceActiveTheme === "" && typeof adapter.activeTheme === "string" && adapter.activeTheme !== "") {
            adapter.appearanceActiveTheme = adapter.activeTheme
        } else if (adapter.appearanceActiveTheme !== "" && adapter.activeTheme !== adapter.appearanceActiveTheme) {
            adapter.activeTheme = adapter.appearanceActiveTheme
        }
        if (typeof adapter.appearanceActiveWallpaper !== "string") adapter.appearanceActiveWallpaper = ""
        adapter.appearanceWallpaperThemes = _sanitizeWallpaperThemes(adapter.appearanceWallpaperThemes)
        if (adapter.appearanceWallpaperTransition !== "none"
                && adapter.appearanceWallpaperTransition !== "fade"
                && adapter.appearanceWallpaperTransition !== "wipe"
                && adapter.appearanceWallpaperTransition !== "slideLeft"
                && adapter.appearanceWallpaperTransition !== "slideRight"
                && adapter.appearanceWallpaperTransition !== "slideDown"
                && adapter.appearanceWallpaperTransition !== "zoom") {
            adapter.appearanceWallpaperTransition = "fade"
        }
        const rawWallTransMs = Number(adapter.appearanceWallpaperTransitionMs)
        adapter.appearanceWallpaperTransitionMs = isNaN(rawWallTransMs)
            ? 550
            : Math.max(200, Math.min(1200, Math.round(rawWallTransMs / 50) * 50))
        const rawAccent = String(adapter.appearanceAccentOverride || "").trim()
        adapter.appearanceAccentOverride = /^#[0-9A-Fa-f]{6}$/.test(rawAccent) ? rawAccent.toUpperCase() : ""
        const rawSurfOv = String(adapter.appearanceSurfaceOverride || "").trim()
        adapter.appearanceSurfaceOverride = /^#[0-9A-Fa-f]{6}$/.test(rawSurfOv) ? rawSurfOv.toUpperCase() : ""
        const rawFgOv = String(adapter.appearanceFgOverride || "").trim()
        adapter.appearanceFgOverride = /^#[0-9A-Fa-f]{6}$/.test(rawFgOv) ? rawFgOv.toUpperCase() : ""
        const rawUrgOv = String(adapter.appearanceUrgentOverride || "").trim()
        adapter.appearanceUrgentOverride = /^#[0-9A-Fa-f]{6}$/.test(rawUrgOv) ? rawUrgOv.toUpperCase() : ""
        const rawOkOv = String(adapter.appearanceSuccessOverride || "").trim()
        adapter.appearanceSuccessOverride = /^#[0-9A-Fa-f]{6}$/.test(rawOkOv) ? rawOkOv.toUpperCase() : ""
        const rawWarnOv = String(adapter.appearanceWarningOverride || "").trim()
        adapter.appearanceWarningOverride = /^#[0-9A-Fa-f]{6}$/.test(rawWarnOv) ? rawWarnOv.toUpperCase() : ""
        const rawBordOv = String(adapter.appearanceBorderOverride || "").trim()
        adapter.appearanceBorderOverride = /^#[0-9A-Fa-f]{6}$/.test(rawBordOv) ? rawBordOv.toUpperCase() : ""
        if (adapter.appearanceSurfaceTone !== "pure" && adapter.appearanceSurfaceTone !== "soft" && adapter.appearanceSurfaceTone !== "elevated") {
            adapter.appearanceSurfaceTone = "soft"
        }
        if (adapter.appearanceFontFamily !== "system" && adapter.appearanceFontFamily !== "Inter"
                && adapter.appearanceFontFamily !== "JetBrains Mono" && adapter.appearanceFontFamily !== "Noto Sans") {
            adapter.appearanceFontFamily = "system"
        }
        const rawFontScale = Number(adapter.appearanceFontScale)
        adapter.appearanceFontScale = isNaN(rawFontScale) ? 1.0 : Math.max(0.90, Math.min(1.15, Math.round(rawFontScale * 20) / 20))
        adapter.appearancePanelRadius = Math.max(10, Math.min(26, Math.round(Number(adapter.appearancePanelRadius) || 20)))
        const rawGapsIn = Number(adapter.hyprGapsIn)
        adapter.hyprGapsIn = isNaN(rawGapsIn) ? 5 : Math.max(0, Math.min(20, Math.round(rawGapsIn)))
        const rawGapsOut = Number(adapter.hyprGapsOut)
        adapter.hyprGapsOut = isNaN(rawGapsOut) ? 10 : Math.max(0, Math.min(30, Math.round(rawGapsOut)))
        const rawBorder = Number(adapter.hyprBorderSize)
        adapter.hyprBorderSize = isNaN(rawBorder) ? 2 : Math.max(0, Math.min(4, Math.round(rawBorder)))
        const rawRounding = Number(adapter.hyprRounding)
        adapter.hyprRounding = isNaN(rawRounding) ? 12 : Math.max(0, Math.min(24, Math.round(rawRounding)))
        const rawInactiveOp = Number(adapter.hyprInactiveOpacity)
        adapter.hyprInactiveOpacity = isNaN(rawInactiveOp) ? 1.0 : Math.max(0.75, Math.min(1.00, Math.round(rawInactiveOp * 20) / 20))
    }

    readonly property var _knownKeybindIds: ["launcher", "settings", "gameMode", "theme", "lock", "terminal", "screenshot"]

    function _sanitizeWallpaperThemes(rawObj) {
        const out = {}
        if (rawObj && typeof rawObj === "object" && !Array.isArray(rawObj)) {
            const keys = Object.keys(rawObj)
            for (let i = 0; i < keys.length; i++) {
                const wp = String(keys[i] || "").trim()
                const tid = String(rawObj[keys[i]] || "").trim()
                if (wp !== "" && tid !== "" && /^[a-z0-9][a-z0-9_-]*$/.test(tid)) {
                    out[wp] = tid
                }
            }
        }
        return out
    }

    function _sanitizeKeybinds(rawObj) {
        const out = {}
        if (rawObj && typeof rawObj === "object" && !Array.isArray(rawObj)) {
            for (let i = 0; i < _knownKeybindIds.length; i++) {
                const k = _knownKeybindIds[i]
                if (typeof rawObj[k] === "string" && rawObj[k].indexOf(",") !== -1) {
                    const parts = rawObj[k].split(",")
                    const mods = parts[0].trim()
                    const key = parts.slice(1).join(",").trim()
                    if (key !== "") {
                        out[k] = mods + "," + key
                    }
                }
            }
        }
        return out
    }

    readonly property string settingsPath: Quickshell.env("HOME") + "/.config/quickshell/settings.json"
    property bool loaded: false

    function save() {
        saveTimer.restart()
    }

    function saveNow() {
        saveTimer.stop()
        settingsFile.writeAdapter()
    }

    function reload() {
        settingsFile.reload()
    }

    function resetBarIslandDefaults() {
        adapter.notchMode = false
        adapter.islandScale = 1.0
        adapter.islandHeight = 34
        adapter.islandCollapsedWidth = 96
        adapter.islandTopGap = 10
        adapter.islandSatelliteGap = 8
        adapter.islandCollapsedRadius = 17
        adapter.islandExpandedRadius = 26
        adapter.showLeftSatellite = true
        adapter.showVinylCover = true
        adapter.showRightSatellite = true
        adapter.gameModeBarHeight = 26
        adapter.gameModeClusterGap = 6
        adapter.gameModeIconScale = 0.74
        adapter.gameModePopupGap = 8
        saveNow()
    }

    function resetClockDateDefaults() {
        adapter.clockUse24h = true
        adapter.clockShowAmPm = true
        adapter.clockShowSeconds = false
        adapter.clockLeadingZero = true
        adapter.clockPillDateMode = "none"
        adapter.clockFontSize = 12
        adapter.clockFontWeight = "demibold"
        adapter.clockClickAction = "week"
        adapter.calendarFirstDay = 1
        adapter.calendarLocale = "es"
        adapter.calendarHighlightWeekends = true
        adapter.calendarShowAdjacentDays = true
        adapter.clockWeekShowBigClock = true
        saveNow()
    }

    function resetLauncherDefaults() {
        adapter.launcherSortMode = "frecency"
        adapter.launcherPrioritizeNameMatch = true
        adapter.launcherFuzzySearch = true
        adapter.launcherSearchDescriptions = true
        adapter.launcherShowTerminalApps = false
        adapter.launcherClearOnClose = true
        adapter.launcherWidth = 440
        adapter.launcherMaxVisible = 6
        adapter.launcherShowIcons = true
        adapter.launcherIconSize = 26
        adapter.launcherShowDescriptions = true
        adapter.launcherRowHeight = 54
        saveNow()
    }

    function resetNotificationsDefaults() {
        adapter.notifAutoDndGameMode = true
        adapter.notifAllowCriticalInDnd = true
        adapter.notifPauseOnHover = true
        adapter.notifClickToDismiss = true
        adapter.notifShowPopups = true
        adapter.notifTimeoutSec = 5
        adapter.notifOverrideAppTimeout = false
        adapter.notifToastWidth = 380
        adapter.notifMaxBodyLines = 2
        adapter.notifShowIcons = true
        adapter.notifHidePreview = false
        adapter.notifShowProgressBar = true
        adapter.notifSaveHistory = true
        adapter.notifMaxHistory = 20
        adapter.notifMutedSkipHistory = true
        saveNow()
    }

    function resetControlCenterLayout(isGameMode) {
        if (isGameMode) {
            adapter.ccGameModeModules = _defaultCcGameModeModules.slice()
        } else {
            adapter.ccNormalModules = _defaultCcNormalModules.slice()
        }
        saveNow()
    }

    function resetControlCenterDefaults() {
        adapter.ccSeparateGameMode = true
        adapter.ccNormalModules = _defaultCcNormalModules.slice()
        adapter.ccGameModeModules = _defaultCcGameModeModules.slice()
        adapter.ccWidth = 390
        adapter.ccModuleSpacing = 10
        adapter.ccCompactInGameMode = true
        adapter.ccShowSliderPercent = true
        adapter.ccAutoCloseOnAction = true
        adapter.ccResetSubmenuOnClose = true
        adapter.ccSubmenuPlacement = "right"
        saveNow()
    }

    function resetLockScreenDefaults() {
        adapter.lockBgMode = "blurred"
        adapter.lockBlurRadius = 12
        adapter.lockDimOpacity = 0.35
        adapter.lockShowClock = true
        adapter.lockClockSize = 84
        adapter.lockShowDate = true
        adapter.lockShowSeconds = false
        adapter.lockClockPosition = "top"
        adapter.lockShowGreeting = true
        adapter.lockCustomGreeting = ""
        adapter.lockInputWidth = 280
        adapter.lockShowSubmitButton = true
        adapter.lockHideInputUntilTyping = false
        adapter.lockShowCapsLock = true
        adapter.lockClearOnFail = true
        adapter.lockGraceSeconds = 0
        adapter.lockShowStatus = true
        adapter.lockShowKeyboardLayout = true
        adapter.lockShowMedia = true
        adapter.lockShowPowerButtons = true
        saveNow()
    }

    function resetMotionDefaults() {
        adapter.reducedMotion = false
        adapter.motionSpeed = 1.0
        adapter.motionCurve = "smooth"
        adapter.motionIslandHover = true
        adapter.motionHoverScale = 1.06
        adapter.motionVinylSpin = true
        adapter.motionVinylDurationSec = 13
        adapter.motionPageFade = true
        adapter.motionPowerHoldMs = 1000
        adapter.hyprAnimationsEnabled = true
        adapter.hyprAnimPreset = "balanced"
        adapter.hyprWindowStyle = "popin"
        adapter.hyprWorkspaceStyle = "slide"
        adapter.motionDisableHyprInGameMode = true
        adapter.motionReduceShellInGameMode = false
        saveNow()
    }

    function resetKeybindDefaults() {
        adapter.sysKeybinds = ({})
        saveNow()
    }

    function resetSystemDefaults() {
        adapter.sysUiLanguage = "es"
        adapter.sysKbLayout = "latam"
        adapter.sysMouseSensitivity = 0.0
        adapter.sysMouseAccelProfile = "adaptive"
        adapter.sysTouchpadNaturalScroll = true
        adapter.sysTouchpadTapToClick = true
        adapter.sysFollowMouse = true
        adapter.sysTerminalApp = "foot"
        adapter.sysScreenshotMode = "both"
        adapter.sysScreenshotDir = "~/Imágenes/Capturas"
        adapter.sysScreenshotDelaySec = 0
        adapter.sysKeybinds = ({})
        saveNow()
    }

    function resetAppearanceDefaults() {
        adapter.appearanceAccentOverride = ""
        adapter.appearanceSurfaceOverride = ""
        adapter.appearanceFgOverride = ""
        adapter.appearanceUrgentOverride = ""
        adapter.appearanceSuccessOverride = ""
        adapter.appearanceWarningOverride = ""
        adapter.appearanceBorderOverride = ""
        adapter.appearanceAutoThemeFromWallpaper = true
        adapter.appearanceWallpaperTransition = "fade"
        adapter.appearanceWallpaperTransitionMs = 550
        adapter.appearanceSurfaceTone = "soft"
        adapter.appearanceFontFamily = "system"
        adapter.appearanceFontScale = 1.0
        adapter.appearancePanelRadius = 20
        adapter.hyprGapsIn = 5
        adapter.hyprGapsOut = 10
        adapter.hyprBorderSize = 2
        adapter.hyprRounding = 12
        adapter.hyprInactiveOpacity = 1.0
        adapter.hyprBlurEnabled = true
        adapter.hyprShadowEnabled = true
        adapter.appearanceDisableEffectsInGameMode = true
        saveNow()
    }

    function resetAllDefaults() {
        resetDefaults()
        settingsImported()
    }

    function importSettingsObject(parsedObj) {
        if (!parsedObj || typeof parsedObj !== "object" || Array.isArray(parsedObj)) {
            return {
                ok: false,
                error: adapter.sysUiLanguage === "en"
                    ? "The file does not contain a valid JSON object."
                    : "El archivo no contiene un objeto JSON válido."
            }
        }
        const boolKeys = [
            "notchMode", "showLeftSatellite", "showVinylCover", "showRightSatellite",
            "showStatusIcons", "gameMode", "reducedMotion",
            "launcherPrioritizeNameMatch", "launcherFuzzySearch", "launcherSearchDescriptions",
            "launcherShowTerminalApps", "launcherClearOnClose", "launcherShowIcons", "launcherShowDescriptions",
            "clockUse24h", "clockShowAmPm", "clockShowSeconds", "clockLeadingZero",
            "calendarHighlightWeekends", "calendarShowAdjacentDays", "clockWeekShowBigClock",
            "notifAutoDndGameMode", "notifAllowCriticalInDnd", "notifPauseOnHover", "notifClickToDismiss",
            "notifShowPopups", "notifOverrideAppTimeout", "notifShowIcons", "notifHidePreview",
            "notifShowProgressBar", "notifSaveHistory", "notifMutedSkipHistory",
            "ccSeparateGameMode", "ccCompactInGameMode", "ccShowSliderPercent",
            "ccAutoCloseOnAction", "ccResetSubmenuOnClose",
            "lockShowClock", "lockShowDate", "lockShowSeconds", "lockShowGreeting",
            "lockShowSubmitButton", "lockHideInputUntilTyping", "lockShowCapsLock", "lockClearOnFail",
            "lockShowStatus", "lockShowKeyboardLayout", "lockShowMedia", "lockShowPowerButtons",
            "motionIslandHover", "motionVinylSpin", "motionPageFade",
            "hyprAnimationsEnabled", "motionDisableHyprInGameMode", "motionReduceShellInGameMode",
            "sysTouchpadNaturalScroll", "sysTouchpadTapToClick", "sysFollowMouse",
            "hyprBlurEnabled", "hyprShadowEnabled", "appearanceDisableEffectsInGameMode",
            "appearanceAutoThemeFromWallpaper"
        ]
        const numKeys = [
            "islandScale", "islandHeight", "islandCollapsedWidth", "islandTopGap",
            "islandSatelliteGap", "islandCollapsedRadius", "islandExpandedRadius",
            "gameModeBarHeight", "gameModeClusterGap", "gameModeIconScale", "gameModePopupGap",
            "expandedHeight", "innerPadding",
            "launcherWidth", "launcherMaxVisible", "launcherIconSize", "launcherRowHeight",
            "clockFontSize", "calendarFirstDay",
            "notifTimeoutSec", "notifToastWidth", "notifMaxBodyLines", "notifMaxHistory",
            "ccWidth", "ccModuleSpacing",
            "lockBlurRadius", "lockDimOpacity", "lockClockSize", "lockInputWidth", "lockGraceSeconds",
            "motionSpeed", "motionHoverScale", "motionVinylDurationSec", "motionPowerHoldMs",
            "sysMouseSensitivity", "sysScreenshotDelaySec",
            "appearanceFontScale", "appearancePanelRadius", "appearanceWallpaperTransitionMs",
            "hyprGapsIn", "hyprGapsOut", "hyprBorderSize", "hyprRounding", "hyprInactiveOpacity"
        ]
        const strKeys = [
            "launcherSortMode", "activeTheme", "clockPillDateMode", "clockFontWeight",
            "clockClickAction", "calendarLocale", "ccSubmenuPlacement",
            "lockBgMode", "lockClockPosition", "lockCustomGreeting",
            "motionCurve", "hyprAnimPreset", "hyprWindowStyle", "hyprWorkspaceStyle",
            "sysUiLanguage", "sysKbLayout", "sysMouseAccelProfile", "sysTerminalApp", "sysScreenshotMode", "sysScreenshotDir",
            "appearanceActiveTheme", "appearanceActiveWallpaper",
            "appearanceAccentOverride", "appearanceSurfaceOverride", "appearanceFgOverride",
            "appearanceUrgentOverride", "appearanceSuccessOverride", "appearanceWarningOverride", "appearanceBorderOverride",
            "appearanceSurfaceTone", "appearanceFontFamily", "appearanceWallpaperTransition"
        ]

        let appliedCount = 0
        for (let i = 0; i < boolKeys.length; i++) {
            const k = boolKeys[i]
            if (typeof parsedObj[k] === "boolean") {
                adapter[k] = parsedObj[k]
                appliedCount++
            }
        }
        for (let i = 0; i < numKeys.length; i++) {
            const k = numKeys[i]
            if (typeof parsedObj[k] === "number" && isFinite(parsedObj[k])) {
                adapter[k] = parsedObj[k]
                appliedCount++
            }
        }
        for (let i = 0; i < strKeys.length; i++) {
            const k = strKeys[i]
            if (typeof parsedObj[k] === "string") {
                adapter[k] = parsedObj[k]
                appliedCount++
            }
        }
        if (Array.isArray(parsedObj.notifMutedApps)) {
            const cleanMuted = []
            for (let i = 0; i < parsedObj.notifMutedApps.length; i++) {
                if (typeof parsedObj.notifMutedApps[i] === "string" && parsedObj.notifMutedApps[i].trim() !== "") {
                    cleanMuted.push(parsedObj.notifMutedApps[i].trim())
                }
            }
            adapter.notifMutedApps = cleanMuted
            appliedCount++
        }
        if (Array.isArray(parsedObj.ccNormalModules)) {
            adapter.ccNormalModules = _sanitizeCcModuleList(parsedObj.ccNormalModules, _defaultCcNormalModules)
            appliedCount++
        }
        if (Array.isArray(parsedObj.ccGameModeModules)) {
            adapter.ccGameModeModules = _sanitizeCcModuleList(parsedObj.ccGameModeModules, _defaultCcGameModeModules)
            appliedCount++
        }
        if (parsedObj.sysKeybinds && typeof parsedObj.sysKeybinds === "object" && !Array.isArray(parsedObj.sysKeybinds)) {
            adapter.sysKeybinds = _sanitizeKeybinds(parsedObj.sysKeybinds)
            appliedCount++
        }
        if (parsedObj.appearanceWallpaperThemes && typeof parsedObj.appearanceWallpaperThemes === "object" && !Array.isArray(parsedObj.appearanceWallpaperThemes)) {
            adapter.appearanceWallpaperThemes = _sanitizeWallpaperThemes(parsedObj.appearanceWallpaperThemes)
            appliedCount++
        }
        if (appliedCount === 0) {
            return {
                ok: false,
                error: adapter.sysUiLanguage === "en"
                    ? "No recognized Quickshell keys were found in the file."
                    : "No se encontraron claves reconocidas de Quickshell en el archivo."
            }
        }
        _validateLoadedConfig()
        saveNow()
        settingsImported()
        return { ok: true, count: appliedCount }
    }

    function resetDefaults() {
        adapter.notchMode = false
        adapter.islandScale = 1.0
        adapter.islandHeight = 34
        adapter.islandCollapsedWidth = 96
        adapter.islandTopGap = 10
        adapter.islandSatelliteGap = 8
        adapter.islandCollapsedRadius = 17
        adapter.islandExpandedRadius = 26
        adapter.showLeftSatellite = true
        adapter.showVinylCover = true
        adapter.showRightSatellite = true
        adapter.gameModeBarHeight = 26
        adapter.gameModeClusterGap = 6
        adapter.gameModeIconScale = 0.74
        adapter.gameModePopupGap = 8
        adapter.expandedHeight = 380
        adapter.innerPadding = 12
        adapter.showStatusIcons = true
        adapter.gameMode = false
        adapter.reducedMotion = false
        adapter.motionSpeed = 1.0
        adapter.motionCurve = "smooth"
        adapter.motionIslandHover = true
        adapter.motionHoverScale = 1.06
        adapter.motionVinylSpin = true
        adapter.motionVinylDurationSec = 13
        adapter.motionPageFade = true
        adapter.motionPowerHoldMs = 1000
        adapter.hyprAnimationsEnabled = true
        adapter.hyprAnimPreset = "balanced"
        adapter.hyprWindowStyle = "popin"
        adapter.hyprWorkspaceStyle = "slide"
        adapter.motionDisableHyprInGameMode = true
        adapter.motionReduceShellInGameMode = false
        adapter.sysUiLanguage = "es"
        adapter.sysKbLayout = "latam"
        adapter.sysMouseSensitivity = 0.0
        adapter.sysMouseAccelProfile = "adaptive"
        adapter.sysTouchpadNaturalScroll = true
        adapter.sysTouchpadTapToClick = true
        adapter.sysFollowMouse = true
        adapter.sysTerminalApp = "foot"
        adapter.sysScreenshotMode = "both"
        adapter.sysScreenshotDir = "~/Imágenes/Capturas"
        adapter.sysScreenshotDelaySec = 0
        adapter.sysKeybinds = ({})
        adapter.launcherSortMode = "frecency"
        adapter.launcherPrioritizeNameMatch = true
        adapter.launcherFuzzySearch = true
        adapter.launcherSearchDescriptions = true
        adapter.launcherShowTerminalApps = false
        adapter.launcherClearOnClose = true
        adapter.launcherWidth = 440
        adapter.launcherMaxVisible = 6
        adapter.launcherShowIcons = true
        adapter.launcherIconSize = 26
        adapter.launcherShowDescriptions = true
        adapter.launcherRowHeight = 54
        adapter.activeTheme = "oled"
        adapter.appearanceActiveTheme = "oled"
        adapter.appearanceAutoThemeFromWallpaper = true
        adapter.appearanceWallpaperThemes = ({})
        adapter.appearanceWallpaperTransition = "fade"
        adapter.appearanceWallpaperTransitionMs = 550
        adapter.appearanceAccentOverride = ""
        adapter.appearanceSurfaceOverride = ""
        adapter.appearanceFgOverride = ""
        adapter.appearanceUrgentOverride = ""
        adapter.appearanceSuccessOverride = ""
        adapter.appearanceWarningOverride = ""
        adapter.appearanceBorderOverride = ""
        adapter.appearanceSurfaceTone = "soft"
        adapter.appearanceFontFamily = "system"
        adapter.appearanceFontScale = 1.0
        adapter.appearancePanelRadius = 20
        adapter.hyprGapsIn = 5
        adapter.hyprGapsOut = 10
        adapter.hyprBorderSize = 2
        adapter.hyprRounding = 12
        adapter.hyprInactiveOpacity = 1.0
        adapter.hyprBlurEnabled = true
        adapter.hyprShadowEnabled = true
        adapter.appearanceDisableEffectsInGameMode = true
        adapter.clockUse24h = true
        adapter.clockShowAmPm = true
        adapter.clockShowSeconds = false
        adapter.clockLeadingZero = true
        adapter.clockPillDateMode = "none"
        adapter.clockFontSize = 12
        adapter.clockFontWeight = "demibold"
        adapter.clockClickAction = "week"
        adapter.calendarFirstDay = 1
        adapter.calendarLocale = "es"
        adapter.calendarHighlightWeekends = true
        adapter.calendarShowAdjacentDays = true
        adapter.clockWeekShowBigClock = true
        adapter.notifAutoDndGameMode = true
        adapter.notifAllowCriticalInDnd = true
        adapter.notifPauseOnHover = true
        adapter.notifClickToDismiss = true
        adapter.notifShowPopups = true
        adapter.notifTimeoutSec = 5
        adapter.notifOverrideAppTimeout = false
        adapter.notifToastWidth = 380
        adapter.notifMaxBodyLines = 2
        adapter.notifShowIcons = true
        adapter.notifHidePreview = false
        adapter.notifShowProgressBar = true
        adapter.notifSaveHistory = true
        adapter.notifMaxHistory = 20
        adapter.notifMutedApps = []
        adapter.notifMutedSkipHistory = true
        adapter.ccSeparateGameMode = true
        adapter.ccNormalModules = _defaultCcNormalModules.slice()
        adapter.ccGameModeModules = _defaultCcGameModeModules.slice()
        adapter.ccWidth = 390
        adapter.ccModuleSpacing = 10
        adapter.ccCompactInGameMode = true
        adapter.ccShowSliderPercent = true
        adapter.ccAutoCloseOnAction = true
        adapter.ccResetSubmenuOnClose = true
        adapter.ccSubmenuPlacement = "right"
        adapter.lockBgMode = "blurred"
        adapter.lockBlurRadius = 12
        adapter.lockDimOpacity = 0.35
        adapter.lockShowClock = true
        adapter.lockClockSize = 84
        adapter.lockShowDate = true
        adapter.lockShowSeconds = false
        adapter.lockClockPosition = "top"
        adapter.lockShowGreeting = true
        adapter.lockCustomGreeting = ""
        adapter.lockInputWidth = 280
        adapter.lockShowSubmitButton = true
        adapter.lockHideInputUntilTyping = false
        adapter.lockShowCapsLock = true
        adapter.lockClearOnFail = true
        adapter.lockGraceSeconds = 0
        adapter.lockShowStatus = true
        adapter.lockShowKeyboardLayout = true
        adapter.lockShowMedia = true
        adapter.lockShowPowerButtons = true
        adapter.controlCenterLayout.order = ["toggles", "sliders", "notifications"]
        adapter.controlCenterLayout.showWifi = true
        adapter.controlCenterLayout.showBluetooth = true
        adapter.controlCenterLayout.showFocus = true
        adapter.controlCenterLayout.showGameMode = true
        adapter.controlCenterLayout.showNightLight = true
        adapter.controlCenterLayout.showSound = true
        adapter.controlCenterLayout.showDisplay = true
        adapter.controlCenterLayout.showNotifications = true
        saveNow()
    }

    Timer {
        id: saveTimer
        interval: 250
        repeat: false
        onTriggered: settingsFile.writeAdapter()
    }

    FileView {
        id: settingsFile
        path: root.settingsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root._validateLoadedConfig()
            root.loaded = true
        }
        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                root.loaded = true
                writeAdapter()
            }
        }

        JsonAdapter {
            id: adapter
            property bool notchMode: false
            property real islandScale: 1.0
            property int islandHeight: 34
            property int islandCollapsedWidth: 96
            property int islandTopGap: 10
            property int islandSatelliteGap: 8
            property int islandCollapsedRadius: 17
            property int islandExpandedRadius: 26
            property bool showLeftSatellite: true
            property bool showVinylCover: true
            property bool showRightSatellite: true
            property int gameModeBarHeight: 26
            property int gameModeClusterGap: 6
            property real gameModeIconScale: 0.74
            property int gameModePopupGap: 8

            property int expandedHeight: 380
            property int innerPadding: 12
            property bool showStatusIcons: true
            property bool gameMode: false
            property bool reducedMotion: false

            property real motionSpeed: 1.0
            property string motionCurve: "smooth"
            property bool motionIslandHover: true
            property real motionHoverScale: 1.06
            property bool motionVinylSpin: true
            property int motionVinylDurationSec: 13
            property bool motionPageFade: true
            property int motionPowerHoldMs: 1000
            property bool hyprAnimationsEnabled: true
            property string hyprAnimPreset: "balanced"
            property string hyprWindowStyle: "popin"
            property string hyprWorkspaceStyle: "slide"
            property bool motionDisableHyprInGameMode: true
            property bool motionReduceShellInGameMode: false

            property string launcherSortMode: "frecency"
            property bool launcherPrioritizeNameMatch: true
            property bool launcherFuzzySearch: true
            property bool launcherSearchDescriptions: true
            property bool launcherShowTerminalApps: false
            property bool launcherClearOnClose: true
            property int launcherWidth: 440
            property int launcherMaxVisible: 6
            property bool launcherShowIcons: true
            property int launcherIconSize: 26
            property bool launcherShowDescriptions: true
            property int launcherRowHeight: 54

            property string activeTheme: "oled"

            property bool clockUse24h: true
            property bool clockShowAmPm: true
            property bool clockShowSeconds: false
            property bool clockLeadingZero: true
            property string clockPillDateMode: "none"
            property int clockFontSize: 12
            property string clockFontWeight: "demibold"
            property string clockClickAction: "week"
            property int calendarFirstDay: 1
            property string calendarLocale: "es"
            property bool calendarHighlightWeekends: true
            property bool calendarShowAdjacentDays: true
            property bool clockWeekShowBigClock: true

            property bool notifAutoDndGameMode: true
            property bool notifAllowCriticalInDnd: true
            property bool notifPauseOnHover: true
            property bool notifClickToDismiss: true
            property bool notifShowPopups: true
            property int notifTimeoutSec: 5
            property bool notifOverrideAppTimeout: false
            property int notifToastWidth: 380
            property int notifMaxBodyLines: 2
            property bool notifShowIcons: true
            property bool notifHidePreview: false
            property bool notifShowProgressBar: true
            property bool notifSaveHistory: true
            property int notifMaxHistory: 20
            property list<string> notifMutedApps: []
            property bool notifMutedSkipHistory: true

            property bool ccSeparateGameMode: true
            property list<string> ccNormalModules: ["wifi", "dnd", "lock", "bluetooth", "gameMode", "nightLight", "audio", "display", "notifications"]
            property list<string> ccGameModeModules: ["gameMode", "dnd", "nightLight", "audio", "sysmon", "media"]
            property int ccWidth: 390
            property int ccModuleSpacing: 10
            property bool ccCompactInGameMode: true
            property bool ccShowSliderPercent: true
            property bool ccAutoCloseOnAction: true
            property bool ccResetSubmenuOnClose: true
            property string ccSubmenuPlacement: "right"

            property string lockBgMode: "blurred"
            property int lockBlurRadius: 12
            property real lockDimOpacity: 0.35
            property bool lockShowClock: true
            property int lockClockSize: 84
            property bool lockShowDate: true
            property bool lockShowSeconds: false
            property string lockClockPosition: "top"
            property bool lockShowGreeting: true
            property string lockCustomGreeting: ""
            property int lockInputWidth: 280
            property bool lockShowSubmitButton: true
            property bool lockHideInputUntilTyping: false
            property bool lockShowCapsLock: true
            property bool lockClearOnFail: true
            property int lockGraceSeconds: 0
            property bool lockShowStatus: true
            property bool lockShowKeyboardLayout: true
            property bool lockShowMedia: true
            property bool lockShowPowerButtons: true

            property string sysUiLanguage: "es"
            property string sysKbLayout: "latam"
            property real sysMouseSensitivity: 0.0
            property string sysMouseAccelProfile: "adaptive"
            property bool sysTouchpadNaturalScroll: true
            property bool sysTouchpadTapToClick: true
            property bool sysFollowMouse: true
            property string sysTerminalApp: "foot"
            property string sysScreenshotMode: "both"
            property string sysScreenshotDir: "~/Imágenes/Capturas"
            property int sysScreenshotDelaySec: 0
            property var sysKeybinds: ({})

            property string appearanceActiveTheme: ""
            property string appearanceActiveWallpaper: ""
            property bool appearanceAutoThemeFromWallpaper: true
            property var appearanceWallpaperThemes: ({})
            property string appearanceWallpaperTransition: "fade"
            property int appearanceWallpaperTransitionMs: 550
            property string appearanceAccentOverride: ""
            property string appearanceSurfaceOverride: ""
            property string appearanceFgOverride: ""
            property string appearanceUrgentOverride: ""
            property string appearanceSuccessOverride: ""
            property string appearanceWarningOverride: ""
            property string appearanceBorderOverride: ""
            property string appearanceSurfaceTone: "soft"
            property string appearanceFontFamily: "system"
            property real appearanceFontScale: 1.0
            property int appearancePanelRadius: 20
            property int hyprGapsIn: 5
            property int hyprGapsOut: 10
            property int hyprBorderSize: 2
            property int hyprRounding: 12
            property real hyprInactiveOpacity: 1.0
            property bool hyprBlurEnabled: true
            property bool hyprShadowEnabled: true
            property bool appearanceDisableEffectsInGameMode: true

            property JsonObject controlCenterLayout: JsonObject {
                property list<string> order: ["toggles", "sliders", "notifications"]
                property bool showWifi: true
                property bool showBluetooth: true
                property bool showFocus: true
                property bool showGameMode: true
                property bool showNightLight: true
                property bool showSound: true
                property bool showDisplay: true
                property bool showNotifications: true
            }
        }
    }
}
