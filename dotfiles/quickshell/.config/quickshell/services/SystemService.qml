pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.core as Core
import qs.services as Services

Singleton {
    id: root

    // On-demand system info (zero background polling)
    property string hostUser: ""
    property string osKernel: ""
    property string hyprVersion: ""
    property string cpuModel: ""
    property string ramTotal: ""
    property string uptimeText: ""
    property string hyprErrors: ""
    property string cacheSize: "—"
    property var backupFiles: []

    // Optional power-profiles-daemon support
    property bool powerProfileAvailable: false
    property string powerProfile: "balanced"

    // Feedback state for UI
    property string importFeedbackText: ""
    property bool importFeedbackError: false
    property string exportFeedbackText: ""
    property string keybindFeedbackText: ""

    property bool _pendingInputApply: false
    property bool _pendingKeybindApply: false
    property var _appliedKeybinds: ({})
    property string _pendingImportPath: ""

    readonly property string homeDir: Quickshell.env("HOME") || ""

    readonly property var keybindDefs: [
        { id: "launcher",   label: Core.I18n.tr("Lanzador", "Launcher"),              defaultBind: "SUPER,R" },
        { id: "settings",   label: Core.I18n.tr("Ajustes", "Settings"),               defaultBind: "SUPER,comma" },
        { id: "gameMode",   label: Core.I18n.tr("Modo Juego", "Game Mode"),           defaultBind: "SUPER CTRL,G" },
        { id: "theme",      label: Core.I18n.tr("Selector de tema", "Theme Picker"),  defaultBind: "SUPER,T" },
        { id: "lock",       label: Core.I18n.tr("Bloquear pantalla", "Lock Screen"),  defaultBind: "SUPER,L" },
        { id: "terminal",   label: Core.I18n.tr("Terminal", "Terminal"),              defaultBind: "SUPER,Return" },
        { id: "screenshot", label: Core.I18n.tr("Captura de pantalla", "Screenshot"), defaultBind: "SHIFT,Print" }
    ]

    function _shellQuote(s) {
        return "'" + String(s || "").replace(/'/g, "'\\''") + "'"
    }

    function _luaEscape(s) {
        return String(s || "").replace(/\\/g, "\\\\").replace(/"/g, "\\\"")
    }

    function _expandHome(p) {
        const s = String(p || "").trim()
        if (s === "~") return homeDir
        if (s.startsWith("~/")) return homeDir + s.slice(1)
        return s
    }

    function _toLuaKey(bindStr) {
        const parts = String(bindStr || "").split(",")
        const mods = (parts[0] || "").trim().split(/\s+/).filter(m => m !== "")
        const key = parts.slice(1).join(",").trim()
        if (key === "") return ""
        return mods.length > 0 ? (mods.join(" + ") + " + " + key) : key
    }

    function formatDisplayBind(bindStr) {
        const parts = String(bindStr || "").split(",")
        const mods = (parts[0] || "").trim().split(/\s+/).filter(m => m !== "")
        const key = parts.slice(1).join(",").trim()
        const prettyKey = key === "comma" ? "," : key
        return mods.length > 0 ? (mods.join(" + ") + " + " + prettyKey) : prettyKey
    }

    function defaultBindFor(actionId) {
        for (let i = 0; i < keybindDefs.length; i++) {
            if (keybindDefs[i].id === actionId) return keybindDefs[i].defaultBind
        }
        return ""
    }

    function getBind(actionId) {
        const map = Config.sysKeybinds || {}
        if (typeof map[actionId] === "string" && map[actionId].indexOf(",") !== -1) {
            return map[actionId]
        }
        return defaultBindFor(actionId)
    }

    function isCustomBind(actionId) {
        return getBind(actionId) !== defaultBindFor(actionId)
    }

    function setKeybind(actionId, newBind) {
        const normalized = String(newBind || "").trim()
        if (normalized.indexOf(",") === -1) return { ok: false, error: Core.I18n.tr("Combinación inválida", "Invalid shortcut") }
        const parts = normalized.split(",")
        const key = parts.slice(1).join(",").trim()
        if (key === "") return { ok: false, error: Core.I18n.tr("Tecla inválida", "Invalid key") }

        // Check duplicate across the 7 managed actions
        for (let i = 0; i < keybindDefs.length; i++) {
            const def = keybindDefs[i]
            if (def.id !== actionId && getBind(def.id).toUpperCase() === normalized.toUpperCase()) {
                keybindFeedbackText = Core.I18n.tr("Ya está asignado a «", "Already assigned to “") + def.label + Core.I18n.tr("»", "”")
                keybindFeedbackTimer.restart()
                return { ok: false, conflictLabel: def.label }
            }
        }

        const next = Object.assign({}, Config.sysKeybinds || {})
        if (normalized === defaultBindFor(actionId)) {
            delete next[actionId]
        } else {
            next[actionId] = normalized
        }
        Config.sysKeybinds = next
        Config.save()
        keybindFeedbackText = ""
        scheduleKeybindApply()
        return { ok: true }
    }

    function resetSingleKeybind(actionId) {
        const next = Object.assign({}, Config.sysKeybinds || {})
        delete next[actionId]
        Config.sysKeybinds = next
        Config.save()
        keybindFeedbackText = ""
        scheduleKeybindApply()
    }

    function buildScreenshotShellCmd(mode) {
        const m = (mode === "output" || mode === "window") ? mode : "region"
        const dir = _expandHome(Config.sysScreenshotDir || "~/Imágenes/Capturas")
        const delay = Math.max(0, Math.min(5, Math.round(Config.sysScreenshotDelaySec || 0)))
        const sleepPrefix = delay > 0 ? ("sleep " + delay + " && ") : ""

        if (Config.sysScreenshotMode === "clipboard") {
            return sleepPrefix + "hyprshot -m " + m + " --clipboard-only"
        }
        if (Config.sysScreenshotMode === "save") {
            return sleepPrefix + "mkdir -p " + _shellQuote(dir) + " && hyprshot -m " + m + " -o " + _shellQuote(dir)
        }
        // "both": save into dir AND copy to clipboard (hyprshot copies to clipboard by default when saving)
        return sleepPrefix + "mkdir -p " + _shellQuote(dir) + " && hyprshot -m " + m + " -o " + _shellQuote(dir)
    }

    function _commandForAction(actionId) {
        switch (actionId) {
        case "launcher":
            return "qs ipc call island toggleLauncher"
        case "settings":
            return "qs ipc call island openSettings"
        case "gameMode":
            return "qs ipc call island toggleGameMode"
        case "theme":
            return "qs ipc call island toggleThemes"
        case "lock":
            return "qs ipc call island lock"
        case "terminal": {
            const term = Config.sysTerminalApp || "foot"
            if (term === "foot") return "foot"
            return "sh -c 'command -v " + term + " >/dev/null 2>&1 && exec " + term + " || exec foot'"
        }
        case "screenshot":
            return "sh -c " + _shellQuote(buildScreenshotShellCmd("region"))
        default:
            return ""
        }
    }

    function _notify(title, body) {
        Quickshell.execDetached([
            "sh", "-c",
            "command -v notify-send >/dev/null 2>&1 && notify-send -a Quickshell "
                + _shellQuote(title) + " " + _shellQuote(body) + " || true"
        ])
    }

    // ---- On-demand System Info ----
    function refreshSystemInfo() {
        if (!infoProc.running) {
            infoProc.running = true
        }
    }

    function copySystemInfo() {
        const lines = [
            "Equipo: " + (hostUser || "—"),
            "Sistema: " + (osKernel || "—"),
            "Hyprland: " + (hyprVersion || "—"),
            "CPU: " + (cpuModel || "—"),
            "RAM: " + (ramTotal || "—"),
            "Tiempo activo: " + (uptimeText || "—"),
            "Errores Hyprland: " + (hyprErrors !== "" ? hyprErrors : "Sin errores")
        ]
        Quickshell.execDetached([
            "sh", "-c",
            "printf '%s\\n' " + _shellQuote(lines.join("\n")) + " | wl-copy"
        ])
    }

    // ---- Live Hyprland Input Sync ----
    function applyHyprlandInput() {
        if (!Config.loaded) return
        if (inputProc.running) {
            _pendingInputApply = true
            return
        }
        _pendingInputApply = false

        const kbLayout = Config.sysKbLayout || "latam"
        const kbOptions = kbLayout === "latam,us" ? "grp:alt_shift_toggle" : ""
        const sens = Number(Config.sysMouseSensitivity || 0.0).toFixed(1)
        const accel = Config.sysMouseAccelProfile === "flat" ? "flat" : "adaptive"
        const natScroll = Config.sysTouchpadNaturalScroll ? "true" : "false"
        const tapClick = Config.sysTouchpadTapToClick ? "true" : "false"
        const follow = Config.sysFollowMouse ? 1 : 2

        if (Hyprland.usingLua) {
            const lua = `hl.config({ input = { kb_layout = "${_luaEscape(kbLayout)}", kb_options = "${_luaEscape(kbOptions)}", sensitivity = ${sens}, accel_profile = "${accel}", follow_mouse = ${follow}, touchpad = { natural_scroll = ${natScroll}, tap_to_click = ${tapClick} } } })`
            inputProc.command = ["hyprctl", "eval", lua]
        } else {
            const batch = [
                `keyword input:kb_layout ${kbLayout}`,
                `keyword input:kb_options ${kbOptions}`,
                `keyword input:sensitivity ${sens}`,
                `keyword input:accel_profile ${accel}`,
                `keyword input:touchpad:natural_scroll ${natScroll}`,
                `keyword input:touchpad:tap-to-click ${tapClick}`,
                `keyword input:follow_mouse ${follow}`
            ].join(" ; ")
            inputProc.command = ["hyprctl", "--batch", batch]
        }
        inputProc.running = true
    }

    function scheduleInputApply() {
        if (!Config.loaded) return
        inputDebounceTimer.restart()
    }

    // ---- Live Hyprland Keybinds Sync ----
    function applyHyprlandKeybinds() {
        if (!Config.loaded) return
        if (keybindProc.running) {
            _pendingKeybindApply = true
            return
        }
        _pendingKeybindApply = false

        const stmts = []
        const nextApplied = {}

        for (let i = 0; i < keybindDefs.length; i++) {
            const def = keybindDefs[i]
            const prevBind = _appliedKeybinds[def.id] || def.defaultBind
            const curBind = getBind(def.id)
            const cmd = _commandForAction(def.id)
            nextApplied[def.id] = curBind

            if (Hyprland.usingLua) {
                const prevLua = _toLuaKey(prevBind)
                const curLua = _toLuaKey(curBind)
                if (prevLua !== "") {
                    stmts.push(`hl.unbind("${_luaEscape(prevLua)}")`)
                }
                if (curLua !== "" && cmd !== "") {
                    if (curLua !== prevLua) {
                        stmts.push(`hl.unbind("${_luaEscape(curLua)}")`)
                    }
                    stmts.push(`hl.bind("${_luaEscape(curLua)}", hl.dsp.exec_cmd("${_luaEscape(cmd)}"))`)
                }
            } else {
                if (prevBind !== "") {
                    stmts.push(`keyword unbind ${prevBind}`)
                }
                if (curBind !== "" && cmd !== "") {
                    if (curBind !== prevBind) {
                        stmts.push(`keyword unbind ${curBind}`)
                    }
                    stmts.push(`keyword bind ${curBind},exec,${cmd}`)
                }
            }
        }

        _appliedKeybinds = nextApplied
        if (stmts.length === 0) return

        if (Hyprland.usingLua) {
            keybindProc.command = ["hyprctl", "eval", stmts.join("; ")]
        } else {
            keybindProc.command = ["hyprctl", "--batch", stmts.join(" ; ")]
        }
        keybindProc.running = true
    }

    function scheduleKeybindApply() {
        if (!Config.loaded) return
        keybindDebounceTimer.restart()
    }

    // ---- Power Profile (Optional) ----
    function setPowerProfile(profileName) {
        if (!powerProfileAvailable) return
        if (profileName !== "power-saver" && profileName !== "balanced" && profileName !== "performance") return
        powerProfile = profileName
        Quickshell.execDetached(["powerprofilesctl", "set", profileName])
    }

    // ---- Export / Import / Maintenance ----
    function exportSettings() {
        if (exportProc.running) return
        exportProc.running = true
    }

    function importSettingsFromFile(filePath) {
        const expanded = _expandHome(filePath)
        if (expanded === "") {
            importFeedbackError = true
            importFeedbackText = Core.I18n.tr("Ingresá la ruta a un archivo settings.json.", "Enter the path to a settings.json file.")
            return
        }
        if (importProc.running) return
        _pendingImportPath = expanded
        importFeedbackError = false
        importFeedbackText = Core.I18n.tr("Importando...", "Importing...")
        importProc.command = [
            "sh", "-c",
            "if [ ! -f " + _shellQuote(expanded) + " ]; then echo '__ERR_NOT_FOUND__'; exit 0; fi; cat " + _shellQuote(expanded)
        ]
        importProc.running = true
    }

    function reloadHyprland() {
        if (reloadHyprProc.running) return
        reloadHyprProc.running = true
    }

    function restartQuickshell() {
        const script = Services.ThemeWallpaperService.repoDir + "/scripts/start-shell.sh"
        Quickshell.execDetached([
            "sh", "-c",
            "setsid -f bash " + _shellQuote(script) + " --restart >/dev/null 2>&1 </dev/null"
        ])
    }

    function clearCache() {
        if (clearCacheProc.running) return
        clearCacheProc.running = true
    }

    // ---- Timers & Connections ----
    property Timer _keybindFeedbackTimer: Timer {
        id: keybindFeedbackTimer
        interval: 3200
        repeat: false
        onTriggered: root.keybindFeedbackText = ""
    }

    property Timer _inputDebounceTimer: Timer {
        id: inputDebounceTimer
        interval: 120
        repeat: false
        onTriggered: root.applyHyprlandInput()
    }

    property Timer _keybindDebounceTimer: Timer {
        id: keybindDebounceTimer
        interval: 120
        repeat: false
        onTriggered: root.applyHyprlandKeybinds()
    }

    property Connections _configConn: Connections {
        target: Config
        function onLoadedChanged() {
            if (Config.loaded) {
                root.scheduleInputApply()
                root.scheduleKeybindApply()
            }
        }
        function onSettingsImported() {
            root.scheduleInputApply()
            root.scheduleKeybindApply()
            Services.MotionService.scheduleApply()
            if (Config.lockBgMode === "blurred" && Services.ThemeWallpaperService.currentWallpaper !== "") {
                Services.ThemeWallpaperService.scheduleLockBlurRegen()
            }
        }
        function onSysKbLayoutChanged() { root.scheduleInputApply() }
        function onSysMouseSensitivityChanged() { root.scheduleInputApply() }
        function onSysMouseAccelProfileChanged() { root.scheduleInputApply() }
        function onSysTouchpadNaturalScrollChanged() { root.scheduleInputApply() }
        function onSysTouchpadTapToClickChanged() { root.scheduleInputApply() }
        function onSysFollowMouseChanged() { root.scheduleInputApply() }
        function onSysKeybindsChanged() { root.scheduleKeybindApply() }
        function onSysTerminalAppChanged() { root.scheduleKeybindApply() }
        function onSysScreenshotModeChanged() { root.scheduleKeybindApply() }
        function onSysScreenshotDirChanged() { root.scheduleKeybindApply() }
        function onSysScreenshotDelaySecChanged() { root.scheduleKeybindApply() }
    }

    // ---- Processes ----
    property Process _infoProc: Process {
        id: infoProc
        command: [
            "sh", "-c",
            `echo "USERHOST:$(whoami)@$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null)"
            os_name="$(grep -m1 '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '"')"
            echo "OSKERNEL:\${os_name:-Arch Linux} · $(uname -r)"
            hypr_v="$(hyprctl version 2>/dev/null | head -n1 | sed -E 's/^Hyprland[[:space:]]+//')"
            echo "HYPR:$hypr_v"
            cpu_m="$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^[[:space:]]*//')"
            echo "CPU:$cpu_m"
            mem_kb="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null)"
            if [ -n "$mem_kb" ]; then
              awk -v kb="$mem_kb" 'BEGIN { printf "RAM:%.1f GiB\n", kb / 1048576.0 }'
            else
              echo "RAM:—"
            fi
            up_s="$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 0)"
            echo "UPTIME:$up_s"
            errs="$(hyprctl configerrors 2>/dev/null | tr '\n' ' ' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
            echo "HYPRERR:$errs"
            csz="$(du -sh "$HOME/.cache/quickshell" 2>/dev/null | awk '{print $1}')"
            echo "CACHESIZE:\${csz:-0}"
            if command -v powerprofilesctl >/dev/null 2>&1; then
              pp="$(powerprofilesctl get 2>/dev/null | tr -d '[:space:]')"
              if [ -n "$pp" ]; then
                echo "PPD:1:$pp"
              else
                echo "PPD:0:"
              fi
            else
              echo "PPD:0:"
            fi
            for f in $(ls -1t "$HOME"/quickshell-settings-*.json 2>/dev/null | head -n 6); do
              [ -f "$f" ] && echo "BACKUP:$f"
            done`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (text || "").split("\n")
                const backups = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (line.startsWith("USERHOST:")) root.hostUser = line.slice(9).trim()
                    else if (line.startsWith("OSKERNEL:")) root.osKernel = line.slice(9).trim()
                    else if (line.startsWith("HYPR:")) root.hyprVersion = line.slice(5).trim() || Core.I18n.tr("Desconocido", "Unknown")
                    else if (line.startsWith("CPU:")) root.cpuModel = line.slice(4).trim() || Core.I18n.tr("Desconocido", "Unknown")
                    else if (line.startsWith("RAM:")) root.ramTotal = line.slice(4).trim()
                    else if (line.startsWith("UPTIME:")) {
                        const sec = Math.max(0, parseInt(line.slice(7).trim(), 10) || 0)
                        const d = Math.floor(sec / 86400)
                        const h = Math.floor((sec % 86400) / 3600)
                        const m = Math.floor((sec % 3600) / 60)
                        if (d > 0) root.uptimeText = d + " d " + h + " h " + m + " m"
                        else if (h > 0) root.uptimeText = h + " h " + m + " m"
                        else root.uptimeText = Math.max(1, m) + " min"
                    } else if (line.startsWith("HYPRERR:")) root.hyprErrors = line.slice(8).trim()
                    else if (line.startsWith("CACHESIZE:")) root.cacheSize = line.slice(10).trim()
                    else if (line.startsWith("PPD:")) {
                        const p = line.slice(4).split(":")
                        root.powerProfileAvailable = p[0] === "1"
                        if (p[1]) root.powerProfile = p[1].trim()
                    } else if (line.startsWith("BACKUP:")) {
                        const b = line.slice(7).trim()
                        if (b !== "") backups.push(b)
                    }
                }
                root.backupFiles = backups
            }
        }
    }

    property Process _inputProc: Process {
        id: inputProc
        onExited: () => {
            if (root._pendingInputApply) {
                root._pendingInputApply = false
                root.applyHyprlandInput()
            }
        }
    }

    property Process _keybindProc: Process {
        id: keybindProc
        onExited: () => {
            if (root._pendingKeybindApply) {
                root._pendingKeybindApply = false
                root.applyHyprlandKeybinds()
            }
        }
    }

    property Process _exportProc: Process {
        id: exportProc
        command: [
            "sh", "-c",
            `dst="$HOME/quickshell-settings-$(date +%Y%m%d-%H%M).json"
            src="$HOME/.config/quickshell/settings.json"
            if [ -f "$src" ]; then
              cp "$src" "$dst" && echo "$dst"
            else
              echo "__ERR__"
            fi`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = (text || "").trim()
                if (out !== "" && out !== "__ERR__") {
                    const pretty = out.startsWith(root.homeDir) ? ("~" + out.slice(root.homeDir.length)) : out
                    root.exportFeedbackText = Core.I18n.tr("Guardado en ", "Saved to ") + pretty
                    root._notify(Core.I18n.tr("Configuración exportada", "Settings exported"), pretty)
                    root.refreshSystemInfo()
                } else {
                    root.exportFeedbackText = Core.I18n.tr("No se encontró settings.json", "settings.json not found")
                }
            }
        }
    }

    property Process _importProc: Process {
        id: importProc
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (text || "").trim()
                if (raw === "__ERR_NOT_FOUND__" || raw === "") {
                    root.importFeedbackError = true
                    root.importFeedbackText = Core.I18n.tr("Archivo no encontrado o vacío.", "File not found or empty.")
                    return
                }
                try {
                    const parsed = JSON.parse(raw)
                    const res = Config.importSettingsObject(parsed)
                    if (!res.ok) {
                        root.importFeedbackError = true
                        root.importFeedbackText = res.error || Core.I18n.tr("Configuración inválida.", "Invalid configuration.")
                        return
                    }
                    root.importFeedbackError = false
                    root.importFeedbackText = Core.I18n.tr("Importados ", "Imported ") + res.count + Core.I18n.tr(" ajustes correctamente.", " settings successfully.")
                    root._notify(
                        Core.I18n.tr("Configuración importada", "Settings imported"),
                        Core.I18n.tr("Se aplicaron ", "Applied ") + res.count + Core.I18n.tr(" ajustes en vivo.", " settings live.")
                    )
                } catch (e) {
                    root.importFeedbackError = true
                    root.importFeedbackText = Core.I18n.tr("JSON inválido: verificá la sintaxis del archivo.", "Invalid JSON: check the file syntax.")
                }
            }
        }
    }

    property Process _reloadHyprProc: Process {
        id: reloadHyprProc
        command: ["hyprctl", "reload"]
        onExited: () => {
            // Reset tracked keybinds to defaults since Hyprland reloaded hyprland.lua
            root._appliedKeybinds = ({})
            Services.MotionService.applyHyprlandMotion()
            Services.AppearanceService.applyHyprlandAppearance()
            root.applyHyprlandInput()
            root.applyHyprlandKeybinds()
            root.refreshSystemInfo()
        }
    }

    property Process _clearCacheProc: Process {
        id: clearCacheProc
        command: [
            "sh", "-c",
            `cache="$HOME/.cache/quickshell"
            mkdir -p "$cache"
            find "$cache" -maxdepth 1 -type f ! -name 'colors.json' ! -name 'foot-colors.ini' ! -name 'gtk4-colors.css' ! -name 'current-wallpaper' ! -name 'display-state.json' -delete 2>/dev/null || true
            du -sh "$cache" 2>/dev/null | awk '{print $1}'`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const sz = (text || "").trim()
                if (sz !== "") root.cacheSize = sz
                if (Config.lockBgMode === "blurred" && Services.ThemeWallpaperService.currentWallpaper !== "") {
                    Services.ThemeWallpaperService.generateLockWallpaper(
                        Services.ThemeWallpaperService.currentWallpaper,
                        Config.lockBlurRadius
                    )
                }
                root._notify(
                    Core.I18n.tr("Caché limpiado", "Cache cleared"),
                    Core.I18n.tr("Se liberaron archivos temporales de Quickshell.", "Temporary Quickshell files were removed.")
                )
            }
        }
    }

    Component.onCompleted: {
        if (Config.loaded) {
            scheduleInputApply()
            scheduleKeybindApply()
        }
    }
}
