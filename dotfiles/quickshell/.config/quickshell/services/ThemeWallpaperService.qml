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

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string wallpapersDir: homeDir + "/Pictures/Wallpapers"
    readonly property string repoThemesDir: {
        // Resolve relative to ~/.config/quickshell or ~/arch-quickshell-rice
        return homeDir + "/arch-quickshell-rice/themes"
    }
    readonly property string applyScriptPath: homeDir + "/arch-quickshell-rice/scripts/apply-theme.sh"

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

    function applyWallpaper(wallpaperPath) {
        if (!wallpaperPath || applying) return
        applying = true
        currentWallpaper = wallpaperPath
        applyProc.command = ["bash", applyScriptPath, "--wallpaper", wallpaperPath]
        applyProc.running = true
    }

    Component.onCompleted: refreshAll()

    property Process _scanProc: Process {
        id: scanProc
        command: [
            "sh", "-c",
            `mkdir -p "${root.wallpapersDir}"
            echo "MATUGEN:$(command -v matugen >/dev/null 2>&1 && echo 1 || echo 0)"
            if [ -f "${root.homeDir}/.cache/quickshell/current-wallpaper" ]; then
              echo "CURWALL:$(cat "${root.homeDir}/.cache/quickshell/current-wallpaper" 2>/dev/null)"
            fi
            if [ -d "${root.repoThemesDir}" ]; then
              for f in "${root.repoThemesDir}"/*.json; do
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
                let cachedWall = ""

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (line.startsWith("MATUGEN:")) {
                        hasMatugen = line.slice(8).trim() === "1"
                    } else if (line.startsWith("CURWALL:")) {
                        cachedWall = line.slice(8).trim()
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
            }
        }
    }

    property Process _applyProc: Process {
        id: applyProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.lastStatus = text.trim()
            }
        }
        onExited: (exitCode) => {
            root.applying = false
            Theme.reloadPalette()
        }
    }
}
