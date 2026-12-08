pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

Singleton {
    id: root

    property var themes: []
    property var wallpapers: []
    property string currentWallpaper: ""
    property bool matugenAvailable: false
    property bool applying: false
    property string lastStatus: ""
    property int lockWallpaperRevision: 0
    property bool lockWallpaperReady: false
    property bool fallbackWallpaperActive: Quickshell.env("QT_QUICK_BACKEND") === "software"
    property string _pendingBlurPath: ""
    property int _pendingBlurRadius: -1
    property string _pendingWallpaperPath: ""
    readonly property bool regeneratingLockBlur: blurProc.running || blurDebounceTimer.running

    readonly property string homeDir: Quickshell.env("HOME") || ""
    property string repoDir: homeDir + "/arch-quickshell-rice"
    readonly property string wallpapersDir: homeDir + "/Pictures/Wallpapers"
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

    function applyTheme(themeId) {
        if (!themeId || applying) return
        applying = true
        Config.activeTheme = themeId
        Config.save()
        applyProc.command = ["bash", applyScriptPath, "--theme", themeId]
        applyProc.running = true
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

    function applyWallpaper(wallpaperPath) {
        if (!wallpaperPath) return
        currentWallpaper = wallpaperPath
        generateLockWallpaper(wallpaperPath)
        if (applying) {
            _pendingWallpaperPath = wallpaperPath
            return
        }
        applying = true
        _pendingWallpaperPath = ""
        applyProc.command = ["bash", applyScriptPath, "--wallpaper", wallpaperPath, "--no-blur"]
        applyProc.running = true
    }

    Component.onCompleted: refreshAll()

    property Process _scanProc: Process {
        id: scanProc
        command: [
            "sh", "-c",
            `mkdir -p "${root.wallpapersDir}"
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
                  cardBg: (.cardBg // .background // .surface // "#141416"),
                  fg: (.fg // .foreground // "#EAE3D2"),
                  preview: (if (.preview | type) == "array" and (.preview | length) >= 6 then .preview[0:6] else [(.urgent // "#D96B6B"), (.success // "#4FD1A5"), (.warning // "#D8B979"), (.accent // "#4FD1A5"), (.border // "#585b70"), (.subtext // "#9C968B")] end),
                  colors: [(.background // "#000000"), (.surface // "#141416"), (.fg // .foreground // "#EAE3D2"), (.accent // "#4FD1A5"), (.warning // "#D8B979"), (.urgent // "#D96B6B")]
                }' "$f" 2>/dev/null | sed 's/^/THEME:/'
              done
            fi
            if [ -d "${root.wallpapersDir}" ]; then
              find "${root.wallpapersDir}" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) | LC_ALL=C sort | sed 's/^/WALL:/'
            fi`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const nextThemes = []
                const nextWalls = []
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
                            if (obj && obj.id) nextThemes.push(obj)
                        } catch (e) {}
                    } else if (line.startsWith("WALL:")) {
                        nextWalls.push(line.slice(5))
                    }
                }

                if (hasMatugen) {
                    nextThemes.push({
                        id: "material-you",
                        name: "Material You (Auto)",
                        cardBg: Theme.surface,
                        fg: Theme.fg,
                        preview: [Theme.urgent, Theme.success, Theme.warning, Theme.accent, Theme.border, Theme.fgMuted],
                        colors: [Theme.bg, Theme.surface, Theme.fg, Theme.accent, Theme.warning, Theme.urgent]
                    })
                }

                root.matugenAvailable = hasMatugen
                root.themes = nextThemes
                root.wallpapers = nextWalls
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
            root.applying = false
            Theme.reloadPalette()
            if (root._pendingWallpaperPath !== "") {
                const nextPath = root._pendingWallpaperPath
                root._pendingWallpaperPath = ""
                root.applyWallpaper(nextPath)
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
