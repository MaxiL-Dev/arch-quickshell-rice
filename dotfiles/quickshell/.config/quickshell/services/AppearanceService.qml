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

    readonly property var themes: Services.ThemeWallpaperService.themes || []
    readonly property var wallpaperItems: Services.ThemeWallpaperService.wallpaperItems || []
    readonly property string currentWallpaper: Services.ThemeWallpaperService.currentWallpaper || ""
    readonly property string userThemesDir: Services.ThemeWallpaperService.userThemesDir
    readonly property string userWallpapersDir: Services.ThemeWallpaperService.userWallpapersDir

    property string wallpaperFeedback: ""
    property bool wallpaperFeedbackError: false
    property string themeFeedback: ""
    property bool themeFeedbackError: false
    property var extractedPalette: []
    property bool extractingPalette: false

    property bool _pendingHyprApply: false
    property string _pendingSaveThemeId: ""
    property string _pendingDeleteThemeId: ""
    property bool _pendingImportApply: false
    property var _extractCallback: null

    readonly property bool effectiveBlurEnabled: Config.hyprBlurEnabled
        && !(Config.gameMode && Config.appearanceDisableEffectsInGameMode)
    readonly property bool effectiveShadowEnabled: Config.hyprShadowEnabled
        && !(Config.gameMode && Config.appearanceDisableEffectsInGameMode)

    function _shellQuote(s) {
        return "'" + String(s || "").replace(/'/g, "'\\''") + "'"
    }

    function _isValidHex(hex) {
        return /^#[0-9A-Fa-f]{6}$/.test(String(hex || "").trim())
    }

    function normalizeHex(hex, fallback) {
        const s = String(hex || "").trim()
        if (/^#[0-9A-Fa-f]{6}$/.test(s)) return s.toUpperCase()
        if (/^[0-9A-Fa-f]{6}$/.test(s)) return "#" + s.toUpperCase()
        return fallback || "#4FD1A5"
    }

    function _colorToHex6(c) {
        const col = Qt.color(c)
        const r = Math.max(0, Math.min(255, Math.round(col.r * 255))).toString(16).padStart(2, "0")
        const g = Math.max(0, Math.min(255, Math.round(col.g * 255))).toString(16).padStart(2, "0")
        const b = Math.max(0, Math.min(255, Math.round(col.b * 255))).toString(16).padStart(2, "0")
        return (r + g + b).toLowerCase()
    }

    function computeAccentFg(hexColor) {
        const h = normalizeHex(hexColor, "#4FD1A5")
        const r = parseInt(h.slice(1, 3), 16) / 255.0
        const g = parseInt(h.slice(3, 5), 16) / 255.0
        const b = parseInt(h.slice(5, 7), 16) / 255.0
        const lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return lum > 0.42 ? "#000000" : "#FFFFFF"
    }

    function _mixHex(hexA, hexB, ratio) {
        const a = normalizeHex(hexA, "#141416")
        const b = normalizeHex(hexB, "#FFFFFF")
        const t = Math.max(0, Math.min(1, ratio))
        const r = Math.round(parseInt(a.slice(1, 3), 16) * (1 - t) + parseInt(b.slice(1, 3), 16) * t)
        const g = Math.round(parseInt(a.slice(3, 5), 16) * (1 - t) + parseInt(b.slice(3, 5), 16) * t)
        const bl = Math.round(parseInt(a.slice(5, 7), 16) * (1 - t) + parseInt(b.slice(5, 7), 16) * t)
        return ("#" + r.toString(16).padStart(2, "0") + g.toString(16).padStart(2, "0") + bl.toString(16).padStart(2, "0")).toUpperCase()
    }

    function deriveSurfaceAlt(surfaceHex) {
        return _mixHex(surfaceHex, "#FFFFFF", 0.08)
    }

    function deriveFgMuted(fgHex) {
        return _mixHex(fgHex, "#000000", 0.34)
    }

    function deriveBorder(surfaceHex, fgHex) {
        return _mixHex(surfaceHex, fgHex, 0.14)
    }

    function harmonizePaletteFromAccent(accentHex) {
        const acc = normalizeHex(accentHex, "#4FD1A5")
        const surf = _mixHex("#121215", acc, 0.08)
        const surfAlt = _mixHex(surf, "#FFFFFF", 0.09)
        const fg = _mixHex("#ECEAE4", acc, 0.05)
        const fgMuted = _mixHex(fg, "#000000", 0.35)
        const border = _mixHex(surf, acc, 0.22)
        return {
            accent: acc,
            accentFg: computeAccentFg(acc),
            surface: surf,
            surfaceAlt: surfAlt,
            fg: fg,
            fgMuted: fgMuted,
            border: border,
            success: "#4FD1A5",
            warning: "#D8B979",
            urgent: "#D96B6B"
        }
    }

    function clearAllColorOverrides() {
        Config.appearanceAccentOverride = ""
        Config.appearanceSurfaceOverride = ""
        Config.appearanceFgOverride = ""
        Config.appearanceUrgentOverride = ""
        Config.appearanceSuccessOverride = ""
        Config.appearanceWarningOverride = ""
        Config.appearanceBorderOverride = ""
        Config.save()
    }

    function slugifyThemeId(name, existingCustomId) {
        if (existingCustomId && /^[a-z0-9][a-z0-9_-]*$/.test(existingCustomId)) {
            return existingCustomId
        }
        let slug = String(name || "")
            .toLowerCase()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/[^a-z0-9]+/g, "-")
            .replace(/^-+|-+$/g, "")
        if (slug === "") slug = "custom-theme"

        const builtInIds = {}
        const allIds = {}
        for (let i = 0; i < themes.length; i++) {
            const t = themes[i]
            if (!t || !t.id) continue
            allIds[t.id] = true
            if (!t.custom) builtInIds[t.id] = true
        }
        if (builtInIds[slug] || slug === "material-you") {
            slug = slug + "-custom"
        }
        let candidate = slug
        let n = 2
        while (allIds[candidate]) {
            candidate = slug + "-" + n
            n++
        }
        return candidate
    }

    function findTheme(themeId) {
        for (let i = 0; i < themes.length; i++) {
            if (themes[i] && themes[i].id === themeId) return themes[i]
        }
        return null
    }

    function refreshThemes() {
        Services.ThemeWallpaperService.refreshAll()
    }

    function refreshWallpapers() {
        Services.ThemeWallpaperService.refreshAll()
    }

    function applyTheme(themeId) {
        if (!themeId) return
        const t = findTheme(themeId)
        Services.ThemeWallpaperService.applyTheme(themeId)
        if (t && t.wallpaper && String(t.wallpaper).trim() !== "") {
            Services.ThemeWallpaperService.applyWallpaper(String(t.wallpaper).trim(), { skipAutoTheme: true })
        }
        scheduleHyprApply()
    }

    function linkedThemeForWallpaper(path) {
        return Services.ThemeWallpaperService.linkedThemeForWallpaper(path)
    }

    function linkedThemeObjForWallpaper(path) {
        return Services.ThemeWallpaperService.linkedThemeObjForWallpaper(path)
    }

    function setWallpaperThemeLink(path, themeId) {
        Services.ThemeWallpaperService.setWallpaperThemeLink(path, themeId)
        if (themeId && themeId !== "") {
            const t = findTheme(themeId)
            const tName = t ? (t.name || t.id) : themeId
            setWallpaperFeedback(
                Core.I18n.tr("Tema asociado: ", "Linked theme: ") + tName,
                false
            )
        } else {
            setWallpaperFeedback(
                Core.I18n.tr("Asociación de tema quitada.", "Theme link removed."),
                false
            )
        }
    }

    function saveCustomTheme(themeObj, existingCustomId) {
        if (!themeObj || typeof themeObj !== "object") {
            setThemeFeedback(Core.I18n.tr("Datos de tema inválidos.", "Invalid theme data."), true)
            return false
        }
        const cleanName = String(themeObj.name || "").trim()
        if (cleanName === "") {
            setThemeFeedback(Core.I18n.tr("Ingresá un nombre para el tema.", "Enter a theme name."), true)
            return false
        }
        const accent = normalizeHex(themeObj.accent, "")
        if (!_isValidHex(accent)) {
            setThemeFeedback(Core.I18n.tr("Color de acento inválido (usá formato #RRGGBB).", "Invalid accent color (use #RRGGBB format)."), true)
            return false
        }

        const surface = normalizeHex(themeObj.surface, "#141416")
        const surfaceAlt = _isValidHex(themeObj.surfaceAlt) ? normalizeHex(themeObj.surfaceAlt, "#1F1F23") : deriveSurfaceAlt(surface)
        const fg = normalizeHex(themeObj.fg, "#EAE3D2")
        const fgMuted = _isValidHex(themeObj.fgMuted) ? normalizeHex(themeObj.fgMuted, "#9C968B") : deriveFgMuted(fg)
        const urgent = normalizeHex(themeObj.urgent, "#D96B6B")
        const success = normalizeHex(themeObj.success, "#4FD1A5")
        const warning = normalizeHex(themeObj.warning, "#D8B979")
        const border = _isValidHex(themeObj.border) ? normalizeHex(themeObj.border, "#262626") : deriveBorder(surface, fg)
        const accentFg = _isValidHex(themeObj.accentFg) ? normalizeHex(themeObj.accentFg, "#000000") : computeAccentFg(accent)
        const wallpaper = String(themeObj.wallpaper || "").trim()
        const id = slugifyThemeId(cleanName, existingCustomId || "")

        const payload = {
            id: id,
            name: cleanName,
            custom: true,
            background: "#000000",
            surface: surface,
            surfaceAlt: surfaceAlt,
            surfaceHover: surfaceAlt,
            foreground: fg,
            fg: fg,
            subtext: fgMuted,
            fgMuted: fgMuted,
            accent: accent,
            accentFg: accentFg,
            success: success,
            warning: warning,
            urgent: urgent,
            border: border,
            wallpaper: wallpaper,
            preview: [urgent, success, warning, accent, border, fgMuted]
        }

        const jsonStr = JSON.stringify(payload, null, 2) + "\n"
        const targetPath = userThemesDir + "/" + id + ".json"
        _pendingSaveThemeId = id
        saveThemeProc.command = [
            "sh", "-c",
            "mkdir -p " + _shellQuote(userThemesDir)
                + " && tmp=$(mktemp " + _shellQuote(targetPath + ".XXXXXX") + ")"
                + " && printf '%s' " + _shellQuote(jsonStr) + " > \"$tmp\""
                + " && mv \"$tmp\" " + _shellQuote(targetPath)
        ]
        saveThemeProc.running = true
        return true
    }

    function deleteCustomTheme(themeId) {
        const t = findTheme(themeId)
        if (!t || !t.custom) {
            setThemeFeedback(Core.I18n.tr("Solo se pueden eliminar temas personalizados.", "Only custom themes can be deleted."), true)
            return false
        }
        if (!/^[a-z0-9][a-z0-9_-]*$/.test(themeId)) return false

        const targetPath = userThemesDir + "/" + themeId + ".json"
        _pendingDeleteThemeId = themeId
        deleteThemeProc.command = ["rm", "-f", targetPath]
        deleteThemeProc.running = true
        return true
    }

    function extractPaletteFromImage(imagePath, callback) {
        const target = String(imagePath || currentWallpaper || "").trim()
        if (target === "") {
            setThemeFeedback(Core.I18n.tr("No hay wallpaper activo para extraer colores.", "No active wallpaper to extract colors from."), true)
            return
        }
        _extractCallback = (typeof callback === "function") ? callback : null
        extractingPalette = true
        extractPaletteProc.command = [
            "sh", "-c",
            "if command -v magick >/dev/null 2>&1; then "
                + "magick " + _shellQuote(target) + " -resize 120x120! -colors 10 -unique-colors txt:- 2>/dev/null; "
                + "elif command -v python3 >/dev/null 2>&1; then "
                + "python3 - " + _shellQuote(target) + " <<'PY'\n"
                + "import ctypes, sys\n"
                + "p = sys.argv[1].encode('utf-8')\n"
                + "gdk = ctypes.CDLL('libgdk_pixbuf-2.0.so.0')\n"
                + "gobj = ctypes.CDLL('libgobject-2.0.so.0')\n"
                + "gdk.gdk_pixbuf_new_from_file_at_scale.restype = ctypes.c_void_p\n"
                + "gdk.gdk_pixbuf_new_from_file_at_scale.argtypes = [ctypes.c_char_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.POINTER(ctypes.c_void_p)]\n"
                + "gdk.gdk_pixbuf_get_width.argtypes = [ctypes.c_void_p]\n"
                + "gdk.gdk_pixbuf_get_height.argtypes = [ctypes.c_void_p]\n"
                + "gdk.gdk_pixbuf_get_rowstride.argtypes = [ctypes.c_void_p]\n"
                + "gdk.gdk_pixbuf_get_n_channels.argtypes = [ctypes.c_void_p]\n"
                + "gdk.gdk_pixbuf_get_pixels.argtypes = [ctypes.c_void_p]\n"
                + "gdk.gdk_pixbuf_get_pixels.restype = ctypes.POINTER(ctypes.c_ubyte)\n"
                + "gobj.g_object_unref.argtypes = [ctypes.c_void_p]\n"
                + "err = ctypes.c_void_p(None)\n"
                + "pb = gdk.gdk_pixbuf_new_from_file_at_scale(p, 64, 64, 0, ctypes.byref(err))\n"
                + "if not pb: sys.exit(1)\n"
                + "w, h = gdk.gdk_pixbuf_get_width(pb), gdk.gdk_pixbuf_get_height(pb)\n"
                + "rs, ch = gdk.gdk_pixbuf_get_rowstride(pb), gdk.gdk_pixbuf_get_n_channels(pb)\n"
                + "ptr = gdk.gdk_pixbuf_get_pixels(pb)\n"
                + "base = ctypes.addressof(ptr.contents)\n"
                + "buckets = {}\n"
                + "for y in range(h):\n"
                + "    row = ctypes.string_at(base + y * rs, w * ch)\n"
                + "    for x in range(w):\n"
                + "        r, g, b = row[x*ch], row[x*ch+1], row[x*ch+2]\n"
                + "        k = ((r >> 5), (g >> 5), (b >> 5))\n"
                + "        c = buckets.get(k)\n"
                + "        if c: c[0]+=1; c[1]+=r; c[2]+=g; c[3]+=b\n"
                + "        else: buckets[k] = [1, r, g, b]\n"
                + "gobj.g_object_unref(pb)\n"
                + "for cnt, sr, sg, sb in sorted(buckets.values(), key=lambda v: -v[0])[:16]:\n"
                + "    print('#%02X%02X%02X' % (sr//cnt, sg//cnt, sb//cnt))\n"
                + "PY\n"
                + "else echo '__NO_MAGICK__'; fi"
        ]
        extractPaletteProc.running = true
    }

    function _decodeFileUrl(raw) {
        let s = String(raw || "").trim()
        if (s === "") return ""
        if (s.startsWith("file://localhost/")) {
            s = "/" + s.slice(17)
        } else if (s.startsWith("file://")) {
            s = s.slice(7)
        }
        try {
            s = decodeURIComponent(s)
        } catch (e) {}
        return s.trim()
    }

    function _isSupportedImagePath(p) {
        return /\.(png|jpe?g|webp)$/i.test(String(p || "").trim())
    }

    function importWallpaperUrls(urls, applyImmediately) {
        if (!urls || urls.length === 0) {
            setWallpaperFeedback(Core.I18n.tr("No se detectó ninguna imagen.", "No image detected."), true)
            return false
        }
        const validPaths = []
        let hadInvalid = false
        for (let i = 0; i < urls.length; i++) {
            const p = _decodeFileUrl(urls[i])
            if (p === "") continue
            if (_isSupportedImagePath(p)) {
                validPaths.push(p)
            } else {
                hadInvalid = true
            }
        }
        if (validPaths.length === 0) {
            setWallpaperFeedback(
                Core.I18n.tr("Formato no soportado. Arrastrá una imagen PNG, JPG o WebP.", "Unsupported format. Drop a PNG, JPG, or WebP image."),
                true
            )
            return false
        }

        _pendingImportApply = !!applyImmediately
        const quotedArgs = validPaths.map(p => _shellQuote(p)).join(" ")
        importWallProc.command = [
            "sh", "-c",
            "dst_dir=" + _shellQuote(userWallpapersDir) + "\n"
            + "mkdir -p \"$dst_dir\"\n"
            + "for src in " + quotedArgs + "; do\n"
            + "  if [ ! -f \"$src\" ]; then echo \"MISSING:$src\"; continue; fi\n"
            + "  base=$(basename -- \"$src\")\n"
            + "  ext=\"${base##*.}\"\n"
            + "  stem=\"${base%.*}\"\n"
            + "  dst=\"$dst_dir/$base\"\n"
            + "  if [ -e \"$dst\" ]; then\n"
            + "    if cmp -s \"$src\" \"$dst\" 2>/dev/null; then\n"
            + "      echo \"COPIED:$dst\"\n"
            + "      continue\n"
            + "    fi\n"
            + "    n=1\n"
            + "    while [ -e \"$dst_dir/${stem}-${n}.${ext}\" ]; do n=$((n+1)); done\n"
            + "    dst=\"$dst_dir/${stem}-${n}.${ext}\"\n"
            + "  fi\n"
            + "  if cp -- \"$src\" \"$dst\"; then echo \"COPIED:$dst\"; else echo \"ERR:$src\"; fi\n"
            + "done"
        ]
        importWallProc.running = true
        if (hadInvalid) {
            setWallpaperFeedback(
                Core.I18n.tr("Se omitieron archivos no compatibles; importando imágenes válidas...", "Skipped unsupported files; importing valid images..."),
                false
            )
        }
        return true
    }

    function applyWallpaper(path) {
        const clean = String(path || "").trim()
        if (clean === "") return
        Services.ThemeWallpaperService.applyWallpaper(clean)
    }

    function deleteUserWallpaper(path) {
        const clean = String(path || "").trim()
        if (!clean.startsWith(userWallpapersDir + "/") || clean.indexOf("..") !== -1) {
            setWallpaperFeedback(Core.I18n.tr("Solo se pueden borrar wallpapers importados por el usuario.", "Only user-imported wallpapers can be deleted."), true)
            return false
        }
        Services.ThemeWallpaperService.setWallpaperThemeLink(clean, "")
        deleteWallProc.command = ["rm", "-f", clean]
        deleteWallProc.running = true
        return true
    }

    function openWallpapersFolder() {
        Quickshell.execDetached(["sh", "-c", "mkdir -p " + _shellQuote(userWallpapersDir) + " && xdg-open " + _shellQuote(userWallpapersDir)])
    }

    function importFromClipboard() {
        if (clipboardProc.running) return
        clipboardProc.command = [
            "sh", "-c",
            "out=$(wl-paste --type text/uri-list 2>/dev/null || true)\n"
            + "if [ -z \"$out\" ]; then out=$(wl-paste --no-newline 2>/dev/null || true); fi\n"
            + "printf '%s' \"$out\""
        ]
        clipboardProc.running = true
    }

    function setWallpaperFeedback(msg, isErr) {
        wallpaperFeedback = msg
        wallpaperFeedbackError = !!isErr
        wallFeedbackTimer.restart()
    }

    function setThemeFeedback(msg, isErr) {
        themeFeedback = msg
        themeFeedbackError = !!isErr
        themeFeedbackTimer.restart()
    }

    function _buildHyprLuaPayload() {
        const activeHex = _colorToHex6(Theme.accent)
        const inactiveHex = _colorToHex6(Theme.border)
        const inactOp = Number(Config.hyprInactiveOpacity || 1.0).toFixed(2)
        return `hl.config({`
            + ` general = {`
            + ` gaps_in = ${Config.hyprGapsIn},`
            + ` gaps_out = ${Config.hyprGapsOut},`
            + ` border_size = ${Config.hyprBorderSize},`
            + ` ["col.active_border"] = "rgba(${activeHex}ee)",`
            + ` ["col.inactive_border"] = "rgba(${inactiveHex}aa)"`
            + ` },`
            + ` decoration = {`
            + ` rounding = ${Config.hyprRounding},`
            + ` inactive_opacity = ${inactOp},`
            + ` blur = { enabled = ${effectiveBlurEnabled ? "true" : "false"} },`
            + ` shadow = { enabled = ${effectiveShadowEnabled ? "true" : "false"} }`
            + ` }`
            + ` })`
    }

    function _buildHyprBatchPayload() {
        const activeHex = _colorToHex6(Theme.accent)
        const inactiveHex = _colorToHex6(Theme.border)
        const inactOp = Number(Config.hyprInactiveOpacity || 1.0).toFixed(2)
        return [
            `keyword general:gaps_in ${Config.hyprGapsIn}`,
            `keyword general:gaps_out ${Config.hyprGapsOut}`,
            `keyword general:border_size ${Config.hyprBorderSize}`,
            `keyword general:col.active_border rgba(${activeHex}ee)`,
            `keyword general:col.inactive_border rgba(${inactiveHex}aa)`,
            `keyword decoration:rounding ${Config.hyprRounding}`,
            `keyword decoration:inactive_opacity ${inactOp}`,
            `keyword decoration:blur:enabled ${effectiveBlurEnabled ? 1 : 0}`,
            `keyword decoration:shadow:enabled ${effectiveShadowEnabled ? 1 : 0}`
        ].join(" ; ")
    }

    function applyHyprlandAppearance() {
        if (!Config.loaded) return
        if (hyprProc.running) {
            _pendingHyprApply = true
            return
        }
        _pendingHyprApply = false
        if (Hyprland.usingLua) {
            hyprProc.command = ["hyprctl", "eval", _buildHyprLuaPayload()]
        } else {
            hyprProc.command = ["hyprctl", "--batch", _buildHyprBatchPayload()]
        }
        hyprProc.running = true
    }

    function scheduleHyprApply() {
        if (!Config.loaded) return
        hyprDebounceTimer.restart()
    }

    property Timer _hyprDebounceTimer: Timer {
        id: hyprDebounceTimer
        interval: 120
        repeat: false
        onTriggered: root.applyHyprlandAppearance()
    }

    property Timer _wallFeedbackTimer: Timer {
        id: wallFeedbackTimer
        interval: 4200
        repeat: false
        onTriggered: root.wallpaperFeedback = ""
    }

    property Timer _themeFeedbackTimer: Timer {
        id: themeFeedbackTimer
        interval: 4200
        repeat: false
        onTriggered: root.themeFeedback = ""
    }

    property Connections _configConn: Connections {
        target: Config
        function onLoadedChanged() {
            if (Config.loaded) root.scheduleHyprApply()
        }
        function onSettingsImported() {
            if (Config.appearanceActiveTheme !== "") {
                Services.ThemeWallpaperService.applyTheme(Config.appearanceActiveTheme)
            }
            if (Config.appearanceActiveWallpaper !== "") {
                Services.ThemeWallpaperService.applyWallpaper(Config.appearanceActiveWallpaper)
            }
            root.scheduleHyprApply()
        }
        function onHyprGapsInChanged() { root.scheduleHyprApply() }
        function onHyprGapsOutChanged() { root.scheduleHyprApply() }
        function onHyprBorderSizeChanged() { root.scheduleHyprApply() }
        function onHyprRoundingChanged() { root.scheduleHyprApply() }
        function onHyprInactiveOpacityChanged() { root.scheduleHyprApply() }
        function onHyprBlurEnabledChanged() { root.scheduleHyprApply() }
        function onHyprShadowEnabledChanged() { root.scheduleHyprApply() }
        function onAppearanceDisableEffectsInGameModeChanged() { root.scheduleHyprApply() }
        function onGameModeChanged() { root.scheduleHyprApply() }
        function onAppearanceAccentOverrideChanged() { root.scheduleHyprApply() }
        function onAppearanceBorderOverrideChanged() { root.scheduleHyprApply() }
    }

    property Connections _themeConn: Connections {
        target: Theme
        function onAccentChanged() { root.scheduleHyprApply() }
        function onBorderChanged() { root.scheduleHyprApply() }
    }

    property Process _hyprProc: Process {
        id: hyprProc
        onExited: () => {
            if (root._pendingHyprApply) {
                root._pendingHyprApply = false
                root.applyHyprlandAppearance()
            }
        }
    }

    property Process _saveThemeProc: Process {
        id: saveThemeProc
        onExited: (exitCode) => {
            const savedId = root._pendingSaveThemeId
            root._pendingSaveThemeId = ""
            if (exitCode === 0 && savedId !== "") {
                Services.ThemeWallpaperService.refreshAll()
                Services.ThemeWallpaperService.applyTheme(savedId)
                root.scheduleHyprApply()
                root.setThemeFeedback(Core.I18n.tr("Tema guardado y aplicado.", "Theme saved and applied."), false)
            } else {
                root.setThemeFeedback(Core.I18n.tr("No se pudo guardar el tema.", "Failed to save theme."), true)
            }
        }
    }

    property Process _deleteThemeProc: Process {
        id: deleteThemeProc
        onExited: (exitCode) => {
            const delId = root._pendingDeleteThemeId
            root._pendingDeleteThemeId = ""
            if (exitCode === 0) {
                if (delId !== "") {
                    Services.ThemeWallpaperService.removeLinksForTheme(delId)
                }
                if (Config.activeTheme === delId || Config.appearanceActiveTheme === delId) {
                    let fallbackId = "oled"
                    for (let i = 0; i < root.themes.length; i++) {
                        if (root.themes[i] && !root.themes[i].custom && root.themes[i].id !== "material-you") {
                            fallbackId = root.themes[i].id
                            break
                        }
                    }
                    Services.ThemeWallpaperService.applyTheme(fallbackId)
                }
                Services.ThemeWallpaperService.refreshAll()
                root.setThemeFeedback(Core.I18n.tr("Tema eliminado.", "Theme deleted."), false)
            }
        }
    }

    property Process _extractPaletteProc: Process {
        id: extractPaletteProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.extractingPalette = false
                const raw = (text || "").trim()
                if (raw === "__NO_MAGICK__" || raw === "") {
                    root.setThemeFeedback(Core.I18n.tr("No se pudieron extraer colores de la imagen.", "Could not extract colors from the image."), true)
                    return
                }
                const matches = raw.match(/#[0-9A-Fa-f]{6}/g) || []
                const seen = {}
                const candidates = []
                for (let i = 0; i < matches.length; i++) {
                    const hex = matches[i].toUpperCase()
                    if (seen[hex]) continue
                    seen[hex] = true
                    const r = parseInt(hex.slice(1, 3), 16) / 255.0
                    const g = parseInt(hex.slice(3, 5), 16) / 255.0
                    const b = parseInt(hex.slice(5, 7), 16) / 255.0
                    const maxC = Math.max(r, g, b)
                    const minC = Math.min(r, g, b)
                    const sat = maxC > 0 ? (maxC - minC) / maxC : 0
                    const lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
                    if (lum < 0.14 || lum > 0.94) continue
                    candidates.push({ hex: hex, score: sat * 0.75 + (1 - Math.abs(lum - 0.58)) * 0.25 })
                }
                candidates.sort((a, b) => b.score - a.score)
                let finalColors = candidates.slice(0, 6).map(c => c.hex)
                if (finalColors.length === 0) {
                    // Fallback: include any unique non-black colors
                    for (let i = 0; i < matches.length && finalColors.length < 6; i++) {
                        const hex = matches[i].toUpperCase()
                        if (finalColors.indexOf(hex) === -1 && hex !== "#000000") {
                            finalColors.push(hex)
                        }
                    }
                }
                root.extractedPalette = finalColors
                if (root._extractCallback && finalColors.length > 0) {
                    const cb = root._extractCallback
                    root._extractCallback = null
                    cb(finalColors)
                }
            }
        }
        onExited: () => {
            root.extractingPalette = false
        }
    }

    property Process _importWallProc: Process {
        id: importWallProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (text || "").trim().split("\n")
                const copied = []
                let missingCount = 0
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (line.startsWith("COPIED:")) {
                        copied.push(line.slice(7))
                    } else if (line.startsWith("MISSING:") || line.startsWith("ERR:")) {
                        missingCount++
                    }
                }
                if (copied.length > 0) {
                    Services.ThemeWallpaperService.refreshAll()
                    if (root._pendingImportApply) {
                        root.applyWallpaper(copied[0])
                    }
                    root.setWallpaperFeedback(
                        copied.length === 1
                            ? Core.I18n.tr("Imagen agregada", "Image added")
                            : (copied.length + Core.I18n.tr(" imágenes agregadas", " images added")),
                        false
                    )
                } else if (missingCount > 0) {
                    root.setWallpaperFeedback(
                        Core.I18n.tr("No se encontró el archivo de imagen.", "Image file not found."),
                        true
                    )
                }
            }
        }
    }

    property Process _deleteWallProc: Process {
        id: deleteWallProc
        onExited: (exitCode) => {
            if (exitCode === 0) {
                Services.ThemeWallpaperService.refreshAll()
                root.setWallpaperFeedback(Core.I18n.tr("Wallpaper eliminado.", "Wallpaper deleted."), false)
            }
        }
    }

    property Process _clipboardProc: Process {
        id: clipboardProc
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (text || "").trim()
                if (raw === "") {
                    root.setWallpaperFeedback(
                        Core.I18n.tr("El portapapeles no contiene una ruta de imagen.", "Clipboard does not contain an image path."),
                        true
                    )
                    return
                }
                const urls = raw.split(/\r?\n/).map(l => l.trim()).filter(l => l !== "" && !l.startsWith("#"))
                root.importWallpaperUrls(urls, true)
            }
        }
    }

    Component.onCompleted: {
        if (Config.loaded) {
            scheduleHyprApply()
        }
    }
}
