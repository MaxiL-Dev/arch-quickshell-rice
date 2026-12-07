.pragma library

var MAX_ROW_UNITS = 5

var CATEGORIES = [
    { id: "pills", title: "Píldoras" },
    { id: "buttons", title: "Botones rápidos" },
    { id: "blocks", title: "Bloques" }
]

var MODULES = [
    // Píldoras (span: 2)
    { id: "wifi", title: "Wi-Fi", icon: "󰤨", span: 2, category: "pills", kind: "pill", description: "Red y submenú Wi-Fi" },
    { id: "bluetooth", title: "Bluetooth", icon: "󰂯", span: 2, category: "pills", kind: "pill", description: "Estado y submenú Bluetooth" },
    { id: "dnd", title: "No molestar", icon: "󰍷", span: 2, category: "pills", kind: "pill", description: "Silencia notificaciones" },
    { id: "gameMode", title: "Modo Juego", icon: "󰊗", span: 2, category: "pills", kind: "pill", description: "Barra superior y rendimiento" },

    // Botones rápidos (span: 1)
    { id: "lock", title: "Bloquear", icon: "󰌾", span: 1, category: "buttons", kind: "button", description: "Bloquea la sesión" },
    { id: "nightLight", title: "Luz Nocturna", icon: "󰖔", span: 1, category: "buttons", kind: "button", description: "Filtro de temperatura" },
    { id: "settings", title: "Ajustes", icon: "󰒓", span: 1, category: "buttons", kind: "button", description: "Abre panel de ajustes" },
    { id: "power", title: "Energía", icon: "󰐥", span: 1, category: "buttons", kind: "button", description: "Abre menú de energía" },
    { id: "screenshot", title: "Captura", icon: "󰄀", span: 1, category: "buttons", kind: "button", description: "Región (izq) / Pantalla (der)" },
    { id: "docker", title: "Docker", icon: "󰡨", span: 1, category: "buttons", kind: "button", description: "Demonio docker.service" },

    // Bloques completos (span: 5)
    { id: "audio", title: "Sonido", icon: "󰕾", span: 5, category: "blocks", kind: "block", description: "Slider + submenú de audio" },
    { id: "display", title: "Pantalla", icon: "󰃠", span: 5, category: "blocks", kind: "block", description: "Brillo + submenú de monitores" },
    { id: "media", title: "Multimedia", icon: "󰎈", span: 5, category: "blocks", kind: "block", description: "Mini reproductor MPRIS" },
    { id: "sysmon", title: "Rendimiento", icon: "󰍛", span: 5, category: "blocks", kind: "block", description: "CPU % y RAM usada/total" },
    { id: "notifications", title: "Notificaciones", icon: "󰂚", span: 5, category: "blocks", kind: "block", description: "Historial + Limpiar todo" }
]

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
