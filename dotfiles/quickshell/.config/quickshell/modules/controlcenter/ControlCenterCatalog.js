.pragma library

var MAX_ROW_UNITS = 5

var CATEGORIES = [
    { id: "pills", title: "Píldoras", titleEn: "Pills" },
    { id: "buttons", title: "Botones rápidos", titleEn: "Quick buttons" },
    { id: "blocks", title: "Bloques", titleEn: "Blocks" }
]

var MODULES = [
    // Píldoras (span: 2)
    { id: "wifi", title: "Wi-Fi", titleEn: "Wi-Fi", icon: "󰤨", span: 2, category: "pills", kind: "pill", description: "Red y submenú Wi-Fi", descriptionEn: "Network & Wi-Fi submenu" },
    { id: "bluetooth", title: "Bluetooth", titleEn: "Bluetooth", icon: "󰂯", span: 2, category: "pills", kind: "pill", description: "Estado y submenú Bluetooth", descriptionEn: "Status & Bluetooth submenu" },
    { id: "dnd", title: "No molestar", titleEn: "Do Not Disturb", icon: "󰍷", span: 2, category: "pills", kind: "pill", description: "Silencia notificaciones", descriptionEn: "Silences notifications" },
    { id: "gameMode", title: "Modo Juego", titleEn: "Game Mode", icon: "󰊗", span: 2, category: "pills", kind: "pill", description: "Barra superior y rendimiento", descriptionEn: "Top bar & performance" },

    // Botones rápidos (span: 1)
    { id: "lock", title: "Bloquear", titleEn: "Lock", icon: "󰌾", span: 1, category: "buttons", kind: "button", description: "Bloquea la sesión", descriptionEn: "Locks the session" },
    { id: "nightLight", title: "Luz Nocturna", titleEn: "Night Light", icon: "󰖔", span: 1, category: "buttons", kind: "button", description: "Filtro de temperatura", descriptionEn: "Color temperature filter" },
    { id: "settings", title: "Ajustes", titleEn: "Settings", icon: "󰒓", span: 1, category: "buttons", kind: "button", description: "Abre panel de ajustes", descriptionEn: "Opens settings panel" },
    { id: "power", title: "Energía", titleEn: "Power", icon: "󰐥", span: 1, category: "buttons", kind: "button", description: "Abre menú de energía", descriptionEn: "Opens power menu" },
    { id: "screenshot", title: "Captura", titleEn: "Screenshot", icon: "󰄀", span: 1, category: "buttons", kind: "button", description: "Región (izq) / Pantalla (der)", descriptionEn: "Region (left) / Screen (right)" },
    { id: "docker", title: "Docker", titleEn: "Docker", icon: "󰡨", span: 1, category: "buttons", kind: "button", description: "Demonio docker.service", descriptionEn: "docker.service daemon" },

    // Bloques completos (span: 5)
    { id: "audio", title: "Sonido", titleEn: "Sound", icon: "󰕾", span: 5, category: "blocks", kind: "block", description: "Slider + submenú de audio", descriptionEn: "Slider & audio submenu" },
    { id: "display", title: "Pantalla", titleEn: "Display", icon: "󰃠", span: 5, category: "blocks", kind: "block", description: "Brillo + submenú de monitores", descriptionEn: "Brightness & monitors submenu" },
    { id: "media", title: "Multimedia", titleEn: "Media", icon: "󰎈", span: 5, category: "blocks", kind: "block", description: "Mini reproductor MPRIS", descriptionEn: "MPRIS mini player" },
    { id: "sysmon", title: "Rendimiento", titleEn: "Performance", icon: "󰍛", span: 5, category: "blocks", kind: "block", description: "CPU % y RAM usada/total", descriptionEn: "CPU % & used/total RAM" },
    { id: "notifications", title: "Notificaciones", titleEn: "Notifications", icon: "󰂚", span: 5, category: "blocks", kind: "block", description: "Historial + Limpiar todo", descriptionEn: "History & Clear all" }
]

function catTitle(cat, isEn) {
    if (!cat) return ""
    return isEn ? (cat.titleEn || cat.title) : cat.title
}

function modTitle(mod, isEn) {
    if (!mod) return ""
    return isEn ? (mod.titleEn || mod.title) : mod.title
}

function modDesc(mod, isEn) {
    if (!mod) return ""
    return isEn ? (mod.descriptionEn || mod.description) : mod.description
}

var MODULE_BY_ID = (function() {
    var map = {}
    for (var i = 0; i < MODULES.length; i++) {
        map[MODULES[i].id] = MODULES[i]
    }
    return map
})()

function getModule(id) {
    return MODULE_BY_ID[String(id || "")] || null
}

function isValidId(id) {
    return !!getModule(id)
}

function modulesForCategory(categoryId) {
    var out = []
    for (var i = 0; i < MODULES.length; i++) {
        if (MODULES[i].category === categoryId) {
            out.push(MODULES[i])
        }
    }
    return out
}

function containsModule(list, id) {
    if (!list || list.length === undefined) return false
    for (var i = 0; i < list.length; i++) {
        if (String(list[i]) === id) return true
    }
    return false
}

function toJsArray(list) {
    var out = []
    if (!list || list.length === undefined) return out
    for (var i = 0; i < list.length; i++) {
        var s = String(list[i] || "").trim()
        if (s !== "") out.push(s)
    }
    return out
}

function packRows(moduleIds) {
    var rows = []
    if (!moduleIds || moduleIds.length === undefined) return rows

    var currentItems = []
    var currentSpan = 0
    var seen = {}
    var flatIndex = 0

    for (var i = 0; i < moduleIds.length; i++) {
        var id = String(moduleIds[i] || "").trim()
        var def = getModule(id)
        if (!def || seen[id]) continue
        seen[id] = true

        if (currentSpan + def.span > MAX_ROW_UNITS && currentItems.length > 0) {
            rows.push({
                items: currentItems,
                totalSpan: currentSpan,
                hasPills: rowHasKind(currentItems, "pill"),
                hasBlocks: rowHasKind(currentItems, "block")
            })
            currentItems = []
            currentSpan = 0
        }

        currentItems.push({
            id: def.id,
            def: def,
            moduleIndex: flatIndex
        })
        currentSpan += def.span
        flatIndex++

        if (currentSpan >= MAX_ROW_UNITS) {
            rows.push({
                items: currentItems,
                totalSpan: currentSpan,
                hasPills: rowHasKind(currentItems, "pill"),
                hasBlocks: rowHasKind(currentItems, "block")
            })
            currentItems = []
            currentSpan = 0
        }
    }

    if (currentItems.length > 0) {
        rows.push({
            items: currentItems,
            totalSpan: currentSpan,
            hasPills: rowHasKind(currentItems, "pill"),
            hasBlocks: rowHasKind(currentItems, "block")
        })
    }

    return rows
}

function rowHasKind(items, kind) {
    for (var i = 0; i < items.length; i++) {
        if (items[i].def.kind === kind) return true
    }
    return false
}
