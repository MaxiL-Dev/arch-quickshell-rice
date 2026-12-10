pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

Singleton {
    id: root

    property var themes: []
    property var wallpapers: []
    property var wallpaperItems: []
    property string currentWallpaper: ""
    property bool matugenAvailable: false
    property bool _applyingTheme: false
    property bool _applyingWallpaper: false
    readonly property bool applying: _applyingTheme || _applyingWallpaper
    property string lastStatus: ""
    property int lockWallpaperRevision: 0
    property bool lockWallpaperReady: false
    property bool fallbackWallpaperActive: Quickshell.env("QT_QUICK_BACKEND") === "software"
    property string _pendingBlurPath: ""
    property int _pendingBlurRadius: -1
    property string _pendingWallpaperPath: ""
    property string _pendingThemeId: ""
    readonly property bool regeneratingLockBlur: blurProc.running || blurDebounceTimer.running

    readonly property string homeDir: Quickshell.env("HOME") || ""
    property string repoDir: homeDir + "/arch-quickshell-rice"
    readonly property string wallpapersDir: homeDir + "/Pictures/Wallpapers"
    readonly property string userThemesDir: homeDir + "/.config/quickshell/themes"
    readonly property string userWallpapersDir: homeDir + "/.local/share/quickshell/wallpapers"
    readonly property string lockWallpaperPath: homeDir + "/.cache/quickshell/lock-wallpaper.jpg"
    readonly property string currentWallpaperUrl: currentWallpaper !== "" ? ("file://" + currentWallpaper) : ""
    readonly property string lockWallpaperUrl: lockWallpaperReady
        ? ("file://" + lockWallpaperPath + (lockWallpaperRevision > 0 ? ("?v=" + lockWallpaperRevision) : ""))
        : ""
    readonly property string repoThemesDir: repoDir + "/themes"
    readonly property string applyScriptPath: repoDir + "/scripts/apply-theme.sh"

    function refreshAll() {
        if (!scanProc.running) {
            scanProc.running = true
        }
    }

    function findThemeById(themeId) {
        if (!themeId) return null
        const list = themes || []
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === themeId) return list[i]
        }
        return null
    }

    function linkedThemeForWallpaper(wallpaperPath) {
        const clean = String(wallpaperPath || "").trim()
        if (clean === "") return ""
        const map = Config.appearanceWallpaperThemes
        if (!map || typeof map !== "object") return ""
        const tid = String(map[clean] || "").trim()
        return tid
    }

    function linkedThemeObjForWallpaper(wallpaperPath) {
        const tid = linkedThemeForWallpaper(wallpaperPath)
        return tid !== "" ? findThemeById(tid) : null
    }

    function setWallpaperThemeLink(wallpaperPath, themeId) {
        const cleanWp = String(wallpaperPath || "").trim()
        if (cleanWp === "") return
        const cleanTheme = String(themeId || "").trim()
        const prev = (Config.appearanceWallpaperThemes && typeof Config.appearanceWallpaperThemes === "object")
            ? Config.appearanceWallpaperThemes
            : ({})
        const next = {}
        const keys = Object.keys(prev)
        for (let i = 0; i < keys.length; i++) {
            next[keys[i]] = prev[keys[i]]
        }
        if (cleanTheme === "") {
            delete next[cleanWp]
        } else {
            next[cleanWp] = cleanTheme
        }
        Config.appearanceWallpaperThemes = next
        Config.save()
    }

    function removeLinksForTheme(themeId) {
        const cleanTheme = String(themeId || "").trim()
        if (cleanTheme === "") return
        const prev = (Config.appearanceWallpaperThemes && typeof Config.appearanceWallpaperThemes === "object")
            ? Config.appearanceWallpaperThemes
            : ({})
        const next = {}
        let changed = false
        const keys = Object.keys(prev)
        for (let i = 0; i < keys.length; i++) {
            if (prev[keys[i]] === cleanTheme) {
                changed = true
            } else {
                next[keys[i]] = prev[keys[i]]
            }
        }
        if (changed) {
            Config.appearanceWallpaperThemes = next
            Config.save()
        }
    }

    function applyTheme(themeId) {
        if (!themeId) return
        if (_applyingTheme) {
            _pendingThemeId = themeId
            return
        }
        _applyingTheme = true
        _pendingThemeId = ""
        Config.activeTheme = themeId
        Config.appearanceActiveTheme = themeId
        Config.save()
        themeApplyProc.command = ["bash", applyScriptPath, "--theme", themeId]
        themeApplyProc.running = true
    }

    function generateLockWallpaper(wallpaperPath, radiusOverride) {
        if (!wallpaperPath) return
        const targetRadius = (radiusOverride !== undefined && radiusOverride !== null && radiusOverride > 0)
            ? Math.max(2, Math.min(24, Math.round(radiusOverride)))
            : Math.max(2, Math.min(24, Math.round(Config.lockBlurRadius || 12)))
        if (blurProc.running) {
            _pendingBlurPath = wallpaperPath
            _pendingBlurRadius = targetRadius
            return
        }
        _pendingBlurPath = ""
        _pendingBlurRadius = -1
        blurProc.command = ["bash", applyScriptPath, "--lock-blur", wallpaperPath, String(targetRadius)]
        blurProc.running = true
    }

    function scheduleLockBlurRegen() {
        if (currentWallpaper === "") return
        blurDebounceTimer.restart()
    }

    function applyWallpaper(wallpaperPath, options) {
        if (!wallpaperPath) return
        const opts = (options && typeof options === "object") ? options : ({})
        currentWallpaper = wallpaperPath
        Config.appearanceActiveWallpaper = wallpaperPath
        Config.save()
        generateLockWallpaper(wallpaperPath)

        // Auto-apply linked theme in parallel (unless explicitly skipped to avoid loops)
        if (!opts.skipAutoTheme && Config.appearanceAutoThemeFromWallpaper) {
            const linkedId = linkedThemeForWallpaper(wallpaperPath)
            if (linkedId !== "" && linkedId !== Config.activeTheme && findThemeById(linkedId) !== null) {
                applyTheme(linkedId)
            }
        }

        if (_applyingWallpaper) {
            _pendingWallpaperPath = wallpaperPath
            return
        }
        _applyingWallpaper = true
        _pendingWallpaperPath = ""
        const transType = Config.effectiveReducedMotion
            ? (Config.appearanceWallpaperTransition === "none" ? "none" : "fade")
            : (Config.appearanceWallpaperTransition || "fade")
        const transMs = Config.effectiveReducedMotion
            ? Math.min(200, Config.appearanceWallpaperTransitionMs || 550)
            : (Config.appearanceWallpaperTransitionMs || 550)
        applyProc.command = [
            "bash", applyScriptPath,
            "--wallpaper", wallpaperPath,
            "--no-blur",
            "--transition", transType,
            "--transition-ms", String(transMs)
        ]
        applyProc.running = true
    }

    Component.onCompleted: refreshAll()

    property Process _scanProc: Process {
        id: scanProc
        command: [
            "sh", "-c",
            `mkdir -p "${root.wallpapersDir}" "${root.userThemesDir}" "${root.userWallpapersDir}"
            shell_real="$(readlink -f "${root.homeDir}/.config/quickshell/shell.qml" 2>/dev/null || true)"
            if [ -n "$shell_real" ]; then
              detected_repo="$(cd "$(dirname "$shell_real")/../../../.." && pwd)"
              [ -d "$detected_repo/themes" ] && echo "REPO:$detected_repo"
            fi
            themes_dir="${root.repoThemesDir}"
            [ -n "\${detected_repo:-}" ] && [ -d "$detected_repo/themes" ] && themes_dir="$detected_repo/themes"
            echo "MATUGEN:$(command -v matugen >/dev/null 2>&1 && echo 1 || echo 0)"
            if [ -f "${root.homeDir}/.cache/quickshell/current-wallpaper" ]; then
              echo "CURWALL:$(cat "${root.homeDir}/.cache/quickshell/current-wallpaper" 2>/dev/null)"
            fi
            echo "LOCKWALL:$([ -f "${root.lockWallpaperPath}" ] && echo 1 || echo 0)"
            echo "HYPRPAPER:$(pgrep -x hyprpaper >/dev/null 2>&1 && echo 1 || echo 0)"
            echo "SWWW:$(pgrep -x swww-daemon >/dev/null 2>&1 && echo 1 || echo 0)"
            if [ -d "$themes_dir" ]; then
              for f in "$themes_dir"/*.json; do
                [ -f "$f" ] || continue
                jq -c '{
                  id: (.id // ""),
                  name: (.name // ""),
                  custom: false,
                  background: (.background // "#000000"),
                  surface: (.surface // "#141416"),
                  surfaceAlt: (.surfaceAlt // "#1F1F23"),
                  cardBg: (.cardBg // .background // .surface // "#141416"),
                  fg: (.fg // .foreground // "#EAE3D2"),
                  fgMuted: (.fgMuted // .subtext // "#9C968B"),
                  accent: (.accent // "#4FD1A5"),
                  accentFg: (.accentFg // ""),
                  success: (.success // "#4FD1A5"),
                  warning: (.warning // "#D8B979"),
                  urgent: (.urgent // "#D96B6B"),
                  border: (.border // "#262626"),
                  wallpaper: (.wallpaper // ""),
                  preview: (if (.preview | type) == "array" and (.preview | length) >= 6 then .preview[0:6] else [(.urgent // "#D96B6B"), (.success // "#4FD1A5"), (.warning // "#D8B979"), (.accent // "#4FD1A5"), (.border // "#585b70"), (.subtext // "#9C968B")] end),
                  colors: [(.background // "#000000"), (.surface // "#141416"), (.fg // .foreground // "#EAE3D2"), (.accent // "#4FD1A5"), (.warning // "#D8B979"), (.urgent // "#D96B6B")]
                }' "$f" 2>/dev/null | sed 's/^/THEME:/'
              done
            fi
            if [ -d "${root.userThemesDir}" ]; then
              for f in "${root.userThemesDir}"/*.json; do
                [ -f "$f" ] || continue
                jq -c '{
                  id: (.id // ""),
                  name: (.name // ""),
                  custom: true,
                  background: (.background // "#000000"),
                  surface: (.surface // "#141416"),
                  surfaceAlt: (.surfaceAlt // "#1F1F23"),
                  cardBg: (.cardBg // .background // .surface // "#141416"),
                  fg: (.fg // .foreground // "#EAE3D2"),
                  fgMuted: (.fgMuted // .subtext // "#9C968B"),
                  accent: (.accent // "#4FD1A5"),
                  accentFg: (.accentFg // ""),
                  success: (.success // "#4FD1A5"),
                  warning: (.warning // "#D8B979"),
                  urgent: (.urgent // "#D96B6B"),
                  border: (.border // "#262626"),
                  wallpaper: (.wallpaper // ""),
                  preview: (if (.preview | type) == "array" and (.preview | length) >= 6 then .preview[0:6] else [(.urgent // "#D96B6B"), (.success // "#4FD1A5"), (.warning // "#D8B979"), (.accent // "#4FD1A5"), (.border // "#585b70"), (.subtext // "#9C968B")] end),
                  colors: [(.background // "#000000"), (.surface // "#141416"), (.fg // .foreground // "#EAE3D2"), (.accent // "#4FD1A5"), (.warning // "#D8B979"), (.urgent // "#D96B6B")]
                }' "$f" 2>/dev/null | sed 's/^/THEME:/'
              done
            fi
            if [ -d "${root.userWallpapersDir}" ]; then
              find "${root.userWallpapersDir}" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) | LC_ALL=C sort | sed 's/^/UWALL:/'
            fi
            if [ -d "${root.wallpapersDir}" ]; then
              find "${root.wallpapersDir}" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) | LC_ALL=C sort | sed 's/^/WALL:/'
            fi`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const nextThemes = []
                const seenThemeIds = {}
                const nextWalls = []
                const nextWallItems = []
                const seenWalls = {}
                let hasMatugen = false
                let hasLockWall = false
                let hasHyprpaper = false
                let hasSwww = false
                let cachedWall = ""

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (line.startsWith("REPO:")) {
                        const detected = line.slice(5).trim()
                        if (detected !== "") root.repoDir = detected
                    } else if (line.startsWith("MATUGEN:")) {
                        hasMatugen = line.slice(8).trim() === "1"
                    } else if (line.startsWith("CURWALL:")) {
                        cachedWall = line.slice(8).trim()
                    } else if (line.startsWith("LOCKWALL:")) {
                        hasLockWall = line.slice(9).trim() === "1"
                    } else if (line.startsWith("HYPRPAPER:")) {
                        hasHyprpaper = line.slice(10).trim() === "1"
                    } else if (line.startsWith("SWWW:")) {
                        hasSwww = line.slice(5).trim() === "1"
                    } else if (line.startsWith("THEME:")) {
                        try {
                            const obj = JSON.parse(line.slice(6))
                            if (obj && obj.id && !seenThemeIds[obj.id]) {
                                seenThemeIds[obj.id] = true
                                nextThemes.push(obj)
                            }
                        } catch (e) {}
                    } else if (line.startsWith("UWALL:")) {
                        const wpPath = line.slice(6)
                        if (wpPath !== "" && !seenWalls[wpPath]) {
                            seenWalls[wpPath] = true
                            const parts = wpPath.split("/")
                            nextWalls.push(wpPath)
                            nextWallItems.push({ path: wpPath, name: parts[parts.length - 1], userImported: true })
                        }
                    } else if (line.startsWith("WALL:")) {
                        const wpPath = line.slice(5)
                        if (wpPath !== "" && !seenWalls[wpPath]) {
                            seenWalls[wpPath] = true
                            const parts = wpPath.split("/")
                            nextWalls.push(wpPath)
                            nextWallItems.push({ path: wpPath, name: parts[parts.length - 1], userImported: false })
                        }
                    }
                }

                if (hasMatugen) {
                    nextThemes.push({
                        id: "material-you",
                        name: "Material You (Auto)",
                        custom: false,
                        background: "#000000",
                        surface: Theme.surface,
                        surfaceAlt: Theme.surfaceHover,
                        cardBg: Theme.surface,
                        fg: Theme.fg,
                        fgMuted: Theme.fgMuted,
                        accent: Theme.accent,
                        accentFg: Theme.accentFg,
                        success: Theme.success,
                        warning: Theme.warning,
                        urgent: Theme.urgent,
                        border: Theme.border,
                        wallpaper: "",
                        preview: [Theme.urgent, Theme.success, Theme.warning, Theme.accent, Theme.border, Theme.fgMuted],
                        colors: [Theme.bg, Theme.surface, Theme.fg, Theme.accent, Theme.warning, Theme.urgent]
                    })
                }

                root.matugenAvailable = hasMatugen
                root.themes = nextThemes
                root.wallpapers = nextWalls
                root.wallpaperItems = nextWallItems
                if (cachedWall !== "" && nextWalls.indexOf(cachedWall) !== -1) {
                    root.currentWallpaper = cachedWall
                } else if (root.currentWallpaper === "" && nextWalls.length > 0) {
                    root.currentWallpaper = nextWalls[0]
                }

                if (Quickshell.env("QT_QUICK_BACKEND") === "software") {
                    root.fallbackWallpaperActive = true
                } else {
                    root.fallbackWallpaperActive = !hasHyprpaper && !hasSwww
                }

                root.lockWallpaperReady = hasLockWall
                if (hasLockWall && root.lockWallpaperRevision === 0) {
                    root.lockWallpaperRevision = 1
                } else if (!hasLockWall && root.currentWallpaper !== "") {
                    root.generateLockWallpaper(root.currentWallpaper)
                }
            }
        }
    }

    property Process _themeApplyProc: Process {
        id: themeApplyProc
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                if (raw !== "") root.lastStatus = raw
            }
        }
        onExited: (exitCode) => {
            root._applyingTheme = false
            Theme.reloadPalette()
            if (root._pendingThemeId !== "") {
                const nextTheme = root._pendingThemeId
                root._pendingThemeId = ""
                root.applyTheme(nextTheme)
            }
        }
    }

    property Process _applyProc: Process {
        id: applyProc
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                root.lastStatus = raw
                const lines = raw.split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (line === "WALLPAPER_RENDERER:fallback") {
                        root.fallbackWallpaperActive = true
                    } else if (line === "WALLPAPER_RENDERER:hyprpaper" || line === "WALLPAPER_RENDERER:swww") {
                        root.fallbackWallpaperActive = false
                    }
                }
            }
        }
        onExited: (exitCode) => {
            root._applyingWallpaper = false
            if (root._pendingWallpaperPath !== "") {
                const nextPath = root._pendingWallpaperPath
                root._pendingWallpaperPath = ""
                root.applyWallpaper(nextPath, { skipAutoTheme: true })
            }
        }
    }

    property Timer _blurDebounceTimer: Timer {
        id: blurDebounceTimer
        interval: 500
        repeat: false
        onTriggered: {
            if (root.currentWallpaper !== "") {
                root.generateLockWallpaper(root.currentWallpaper, Config.lockBlurRadius)
            }
        }
    }

    property Connections _blurConfigConn: Connections {
        target: Config
        function onLockBlurRadiusChanged() {
            if (Config.loaded && root.currentWallpaper !== "") {
                root.scheduleLockBlurRegen()
            }
        }
    }

    property Process _blurProc: Process {
        id: blurProc
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root.lockWallpaperReady = true
                root.lockWallpaperRevision = root.lockWallpaperRevision + 1
            }
            if (root._pendingBlurPath !== "") {
                const nextBlur = root._pendingBlurPath
                const nextRadius = root._pendingBlurRadius
                root._pendingBlurPath = ""
                root._pendingBlurRadius = -1
                root.generateLockWallpaper(nextBlur, nextRadius > 0 ? nextRadius : Config.lockBlurRadius)
            }
        }
    }
}
