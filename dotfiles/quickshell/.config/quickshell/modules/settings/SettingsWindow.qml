import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

FloatingWindow {
    id: win

    signal lockRequested()

    title: Core.I18n.tr("Ajustes de Quickshell", "Quickshell Settings")
    visible: true
    implicitWidth: 920
    implicitHeight: 640
    minimumSize: Qt.size(720, 480)
    color: "transparent"

    onClosed: Qt.callLater(() => Core.ShellState.closeSettings())

    readonly property var categories: [
        {
            id: "barIsland",
            title: Core.I18n.tr("Barra e Isla", "Bar & Island"),
            icon: "󰍹",
            page: "pages/BarIslandPage.qml",
            keywords: "barra isla bar island notch escala scale altura height ancho width borde superior separacion satelite izquierdo derecho multimedia vinilo juego radio esquinas restablecer",
            optionLabels: [
                "Modo Notch",
                "Escala general",
                "Altura de la isla",
                "Ancho de la píldora",
                "Separación del borde superior",
                "Separación entre islas",
                "Radio de esquinas (colapsada)",
                "Radio de esquinas (expandida)",
                "Satélite izquierdo (Multimedia)",
                "Carátula de vinilo",
                "Satélite derecho (Estado y Control)",
                "Altura de la barra superior",
                "Separación entre íconos",
                "Escala de los íconos",
                "Separación del panel desprendido",
                "Restablecer valores de Barra e Isla"
            ]
        },
        {
            id: "clockDate",
            title: Core.I18n.tr("Reloj y Fecha", "Clock & Date"),
            icon: "󰥔",
            page: "pages/ClockDatePage.qml",
            keywords: "reloj clock fecha date hora time semana week calendario calendar 24 horas am/pm am pm segundos seconds cero inicial pildora oculta corta numerica tamaño peso negrita clic vista semanal mensual primer dia lunes domingo idioma español ingles fines de semana otros meses restablecer",
            optionLabels: [
                "Formato de 24 horas",
                "Mostrar AM/PM",
                "Mostrar segundos",
                "Cero inicial en horas",
                "Fecha junto a la hora",
                "Tamaño del reloj",
                "Peso tipográfico",
                "Al hacer clic en el reloj",
                "Primer día de la semana",
                "Idioma de fechas",
                "Resaltar fines de semana",
                "Mostrar días de otros meses",
                "Reloj grande en vista semanal",
                "Restablecer valores de Reloj y Fecha"
            ]
        },
        {
            id: "appearance",
            title: Core.I18n.tr("Apariencia", "Appearance"),
            icon: "󰏘",
            page: "pages/AppearancePage.qml",
            keywords: "apariencia appearance tema temas crear tema estudio theme custom colores colors paleta palette selector hsv rgb hex armonizar harmonize duplicar duplicate acento accent superficie surface texto text borde border exito success aviso warning urgente urgent override wallpaper fondo fondos tema asociado vincular link transicion transition animacion animation fundido fade barrido wipe deslizar slide zoom duracion duration arrastrar drag drop imagen fuente font tipografia typography escala redondeo radius gaps espaciado bordes opacidad opacity blur desenfoque sombras shadow shadows oled modo juego hyprland",
            optionLabels: [
                "Crear tema nuevo",
                "Estudio de tema personalizado",
                "Armonizar paleta",
                "Extraer del wallpaper",
                "Personalización rápida de colores",
                "Guardar como tema",
                "Fondos de pantalla",
                "Aplicar tema asociado automáticamente",
                "Animación al cambiar de wallpaper",
                "Duración de la transición",
                "Abrir carpeta",
                "Importar desde portapapeles",
                "Fuente de interfaz",
                "Escala de texto",
                "Contraste de tarjetas OLED",
                "Redondeo de paneles",
                "Espaciado entre ventanas",
                "Margen de pantalla",
                "Grosor de borde",
                "Redondeo de ventanas",
                "Opacidad de ventanas inactivas",
                "Desenfoque en ventanas (Blur)",
                "Sombras de ventanas",
                "Desactivar blur y sombras en Modo Juego",
                "Restablecer valores de Apariencia"
            ]
        },
        {
            id: "motion",
            title: Core.I18n.tr("Animaciones", "Motion"),
            icon: "󰑐",
            page: "pages/MotionPage.qml",
            keywords: "animaciones animations motion velocidad speed curva curve suave agil elastico lineal reducir accesibilidad hover intensidad vinilo giro vuelta fundido energia hold mantener hyprland compositor escritorios workspaces ventanas estilo de ventanas popin pop-in slide abrir ventanas cerrar ventanas deslizar modo juego game mode restablecer",
            optionLabels: [
                "Reducir animaciones",
                "Velocidad de animaciones",
                "Estilo de curva",
                "Vista previa de curva y velocidad",
                "Efecto hover en las islas",
                "Intensidad del hover",
                "Giro del vinilo al reproducir",
                "Duración por vuelta del vinilo",
                "Fundido entre páginas y submenús",
                "Mantener presionado en Energía",
                "Animaciones de Hyprland",
                "Ritmo de ventanas",
                "Estilo de ventanas",
                "Cambio de escritorios",
                "Desactivar animaciones de Hyprland en Modo Juego",
                "Reducir animaciones del shell en Modo Juego",
                "Restablecer valores de Animaciones"
            ]
        },
        {
            id: "launcher",
            title: Core.I18n.tr("Lanzador", "Launcher"),
            icon: "",
            page: "pages/LauncherPage.qml",
            keywords: "lanzador launcher aplicaciones apps orden alfabetico recientes mas usadas frecency historial fuzzy difusa busqueda search descripciones etiquetas terminal iconos tamaño ancho resultados visibles recargar restablecer",
            optionLabels: [
                "Orden de aplicaciones",
                "Priorizar coincidencias por nombre",
                "Limpiar historial de uso",
                "Búsqueda difusa (fuzzy)",
                "Buscar en descripciones y etiquetas",
                "Mostrar apps de terminal",
                "Limpiar búsqueda al cerrar",
                "Ancho del lanzador",
                "Resultados visibles",
                "Mostrar íconos",
                "Tamaño de íconos",
                "Mostrar descripción de cada app",
                "Recargar aplicaciones instaladas",
                "Restablecer valores de Lanzador"
            ]
        },
        {
            id: "notifications",
            title: Core.I18n.tr("Notificaciones", "Notifications"),
            icon: "󰂚",
            page: "pages/NotificationsPage.qml",
            keywords: "notificaciones notifications toast no molestar dnd silencio modo juego urgentes criticas hover pausar clic duracion timeout ancho lineas privacidad vista previa icono barra progreso aplicaciones silenciadas apps silenciadas bloquear app mutear historial vaciar probar restablecer",
            optionLabels: [
                "No molestar",
                "Silenciar en Modo Juego",
                "Permitir urgentes en silencio",
                "Pausar tiempo al pasar el mouse",
                "Descartar al hacer clic",
                "Mostrar avisos emergentes",
                "Duración en pantalla",
                "Forzar duración configurada",
                "Ancho del aviso",
                "Líneas máximas del texto",
                "Mostrar ícono de la aplicación",
                "Ocultar vista previa (Privacidad)",
                "Barra de tiempo restante",
                "Aplicaciones silenciadas",
                "Omitir apps silenciadas del historial",
                "Guardar historial en Centro de Control",
                "Máximo de notificaciones guardadas",
                "Vaciar historial de notificaciones",
                "Enviar notificación de prueba",
                "Restablecer valores de Notificaciones"
            ]
        },
        {
            id: "controlCenter",
            title: Core.I18n.tr("Centro de Control", "Control Center"),
            icon: "󰀻",
            page: "pages/ControlCenterPage.qml",
            keywords: "centro control center modo juego modulos arrastrar soltar docker rendimiento cpu ram captura screenshot compacto ancho espaciado wifi bluetooth no molestar sonido pantalla multimedia notificaciones porcentaje submenus posicion derecha abajo card paralela restablecer",
            optionLabels: [
                "Usar diseño independiente en Modo Juego",
                "Submódulos (15)",
                "Ancho del Centro de Control",
                "Espaciado entre módulos",
                "Diseño compacto en Modo Juego",
                "Mostrar porcentaje en sliders",
                "Cerrar al ejecutar acción rápida",
                "Volver a la vista principal al cerrar",
                "Posición de submenús",
                "Restablecer valores de Centro de Control"
            ]
        },
        {
            id: "lockScreen",
            title: Core.I18n.tr("Pantalla de Bloqueo", "Lock Screen"),
            icon: "󰌾",
            page: "pages/LockScreenPage.qml",
            keywords: "bloqueo lock screen pam contraseña password desenfoque blur oscurecimiento oled wallpaper reloj fecha segundos posicion saludo usuario bloq mayus caps lock gracia teclado layout reproductor multimedia energia suspender reiniciar apagar seguridad probar restablecer",
            optionLabels: [
                "Estilo de fondo",
                "Intensidad de desenfoque",
                "Oscurecimiento del fondo",
                "Mostrar reloj",
                "Tamaño del reloj",
                "Mostrar fecha debajo",
                "Mostrar segundos",
                "Posición del reloj",
                "Mostrar usuario y saludo",
                "Saludo personalizado",
                "Ancho del campo de contraseña",
                "Mostrar botón de envío (>)",
                "Ocultar campo hasta interactuar",
                "Aviso de Bloq Mayús",
                "Limpiar contraseña al fallar",
                "Período de gracia al bloquear",
                "Indicador de red y batería",
                "Distribución de teclado",
                "Mini reproductor multimedia",
                "Botones rápidos de energía",
                "Probar pantalla de bloqueo",
                "Restablecer valores de Pantalla de Bloqueo"
            ]
        },
        {
            id: "system",
            title: Core.I18n.tr("Sistema", "System"),
            icon: "󰒓",
            page: "pages/SystemPage.qml",
            keywords: "sistema system idioma language english español interfaz ui kernel cpu ram equipo hyprland teclado layout atajos keybinds shortcuts mouse sensibilidad aceleracion touchpad desplazamiento natural tap enfoque terminal foot alacritty ghostty kitty capturas hyprshot carpeta retraso energia perfil cache exportar importar backup respaldo reiniciar recargar restablecer todo",
            optionLabels: [
                "Idioma de la interfaz",
                "Interface language",
                "Información del equipo",
                "Copiar resumen del sistema",
                "Distribución de teclado",
                "Sensibilidad del mouse",
                "Aceleración del puntero",
                "Desplazamiento natural (Touchpad)",
                "Tocar para hacer clic (Touchpad)",
                "Enfoque al mover el mouse",
                "Atajos de teclado",
                "Restablecer atajos predeterminados",
                "Terminal predeterminada",
                "Modo de captura",
                "Carpeta de capturas",
                "Retraso antes de capturar",
                "Perfil de energía",
                "Exportar configuración",
                "Importar configuración (settings.json)",
                "Recargar Hyprland",
                "Reiniciar Quickshell",
                "Limpiar caché del shell",
                "Restablecer valores de Sistema",
                "Restablecer todos los ajustes"
            ]
        }
    ]

    property string activeCategory: {
        const requested = Core.ShellState.settingsCategory
        return categoryById(requested) ? requested : "barIsland"
    }
    property var historyStack: [activeCategory]
    property int historyIndex: 0
    property alias searchQuery: searchInput.text

    readonly property bool canGoBack: historyIndex > 0
    readonly property bool canGoForward: historyIndex < historyStack.length - 1

    readonly property var filteredCategories: {
        const q = normalizeText(searchQuery)
        if (q === "") return categories
        const out = []
        for (let i = 0; i < categories.length; i++) {
            const cat = categories[i]
            if (matchesCategory(cat, q)) {
                out.push(cat)
            }
        }
        return out
    }

    function normalizeText(value) {
        return String(value || "")
            .toLowerCase()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .trim()
    }

    function matchesCategory(cat, normalizedQuery) {
        if (!cat) return false
        if (normalizeText(cat.title).indexOf(normalizedQuery) !== -1) return true
        if (normalizeText(cat.keywords).indexOf(normalizedQuery) !== -1) return true
        const labels = cat.optionLabels || []
        for (let i = 0; i < labels.length; i++) {
            if (normalizeText(labels[i]).indexOf(normalizedQuery) !== -1) {
                return true
            }
        }
        return false
    }

    function categoryById(id) {
        for (let i = 0; i < categories.length; i++) {
            if (categories[i].id === id) return categories[i]
        }
        return null
    }

    function navigateTo(categoryId, recordHistory) {
        const cat = categoryById(categoryId)
        if (!cat) return
        const pushHistory = recordHistory !== false

        if (pushHistory && activeCategory !== cat.id) {
            const nextStack = historyStack.slice(0, historyIndex + 1)
            nextStack.push(cat.id)
            historyStack = nextStack
            historyIndex = nextStack.length - 1
        }

        if (activeCategory !== cat.id) {
            activeCategory = cat.id
            Core.ShellState.settingsCategory = cat.id
        }
    }

    function goBack() {
        if (!canGoBack) return
        historyIndex = historyIndex - 1
        const targetId = historyStack[historyIndex]
        if (targetId && activeCategory !== targetId) {
            activeCategory = targetId
            Core.ShellState.settingsCategory = targetId
        }
    }

    function goForward() {
        if (!canGoForward) return
        historyIndex = historyIndex + 1
        const targetId = historyStack[historyIndex]
        if (targetId && activeCategory !== targetId) {
            activeCategory = targetId
            Core.ShellState.settingsCategory = targetId
        }
    }

    function stepVisibleCategory(delta) {
        const list = filteredCategories
        if (!list || list.length === 0) return
        let idx = -1
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === activeCategory) {
                idx = i
                break
            }
        }
        const nextIdx = idx === -1
            ? 0
            : Math.max(0, Math.min(list.length - 1, idx + delta))
        navigateTo(list[nextIdx].id, true)
        sidebarList.positionViewAtIndex(nextIdx, ListView.Contain)
    }

    function loadActivePage() {
        const cat = categoryById(activeCategory)
        if (!cat) return
        pageFadeAnim.stop()
        pageLoader.opacity = 0.0
        detailFlick.contentY = 0
        pageLoader.setSource(cat.page)
    }

    Connections {
        target: Core.ShellState
        function onSettingsCategoryChanged() {
            const ext = Core.ShellState.settingsCategory
            if (ext !== "" && ext !== win.activeCategory && win.categoryById(ext)) {
                win.navigateTo(ext, true)
            }
        }
    }

    onActiveCategoryChanged: loadActivePage()

    Component.onCompleted: {
        loadActivePage()
        focusTimer.restart()
    }

    Timer {
        id: focusTimer
        interval: 20
        repeat: false
        onTriggered: rootScope.forceActiveFocus()
    }

    Rectangle {
        id: windowSurface
        anchors.fill: parent
        radius: 18
        color: "#000000"
        border.width: 0
        clip: true

        FocusScope {
            id: rootScope
            anchors.fill: parent
            focus: true

            Keys.onPressed: (event) => {
                const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
                const alt = (event.modifiers & Qt.AltModifier) !== 0
                if (ctrl && event.key === Qt.Key_F) {
                    searchInput.forceActiveFocus()
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    if (win.searchQuery !== "") {
                        searchInput.text = ""
                    } else {
                        Core.ShellState.closeSettings()
                    }
                    event.accepted = true
                } else if (alt && event.key === Qt.Key_Left) {
                    win.goBack()
                    event.accepted = true
                } else if (alt && event.key === Qt.Key_Right) {
                    win.goForward()
                    event.accepted = true
                }
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // Left column: Fixed OLED sidebar (220px)
                Rectangle {
                    Layout.preferredWidth: 220
                    Layout.minimumWidth: 220
                    Layout.maximumWidth: 220
                    Layout.fillHeight: true
                    color: "#000000"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.topMargin: 14
                        anchors.bottomMargin: 12
                        spacing: 12

                        // Search field (34px, radius 9, Theme.colors.surface)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            implicitHeight: 34
                            radius: 9
                            color: Theme.colors.surface
                            border.width: 1
                            border.color: searchInput.activeFocus
                                ? Theme.colors.accent
                                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)

                            Behavior on border.color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 8
                                spacing: 8

                                Text {
                                    text: ""
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 12
                                    font.italic: false
                                    color: searchInput.activeFocus ? Theme.colors.accent : Theme.colors.fgMuted
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        visible: searchInput.text.length === 0
                                        text: Core.I18n.tr("Buscar ajustes...", "Search settings...")
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.italic: false
                                        color: Theme.colors.fgMuted
                                    }

                                    TextInput {
                                        id: searchInput
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.italic: false
                                        color: Theme.colors.fg
                                        selectionColor: Theme.colors.accent
                                        selectedTextColor: Theme.colors.accentFg
                                        clip: true

                                        Keys.onPressed: (event) => {
                                            if (event.key === Qt.Key_Escape) {
                                                if (searchInput.text !== "") {
                                                    searchInput.text = ""
                                                } else {
                                                    Core.ShellState.closeSettings()
                                                }
                                                event.accepted = true
                                            } else if (event.key === Qt.Key_Up) {
                                                win.stepVisibleCategory(-1)
                                                event.accepted = true
                                            } else if (event.key === Qt.Key_Down) {
                                                win.stepVisibleCategory(1)
                                                event.accepted = true
                                            }
                                        }
                                    }
                                }

                                Text {
                                    visible: searchInput.text.length > 0
                                    text: "󰅖"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 12
                                    font.italic: false
                                    color: clearSearchMouse.containsMouse ? Theme.colors.fg : Theme.colors.fgMuted

                                    MouseArea {
                                        id: clearSearchMouse
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            searchInput.text = ""
                                            searchInput.forceActiveFocus()
                                        }
                                    }
                                }
                            }
                        }

                        // Categories list (9 Spanish sections, padding 10px, spacing 4)
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: sidebarList
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                clip: true
                                spacing: 4
                                boundsBehavior: Flickable.StopAtBounds
                                model: win.filteredCategories

                                delegate: Rectangle {
                                    id: sideItem
                                    required property var modelData
                                    readonly property bool isCurrent: win.activeCategory === modelData.id
                                    readonly property bool hovered: sideMouse.containsMouse

                                    width: ListView.view.width
                                    height: 38
                                    radius: 10
                                    color: sideItem.isCurrent
                                        ? Theme.colors.surface
                                        : (sideItem.hovered
                                            ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.05)
                                            : "transparent")
                                    border.width: sideItem.isCurrent ? 1 : 0
                                    border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.06)

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 10
                                        spacing: 10

                                        // 26x26px icon circle
                                        Rectangle {
                                            Layout.preferredWidth: 26
                                            Layout.preferredHeight: 26
                                            radius: 13
                                            color: sideItem.isCurrent
                                                ? Theme.colors.accent
                                                : Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.16)

                                            Behavior on color {
                                                enabled: !Config.reducedMotion
                                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: sideItem.modelData.icon
                                                font.family: Theme.iconFontFamily
                                                font.pixelSize: 13
                                                font.italic: false
                                                color: sideItem.isCurrent ? Theme.colors.accentFg : Theme.colors.accent
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: sideItem.modelData.title
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 13
                                            font.weight: sideItem.isCurrent ? Font.DemiBold : Font.Normal
                                            font.italic: false
                                            color: Theme.colors.fg
                                        }
                                    }

                                    MouseArea {
                                        id: sideMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.navigateTo(sideItem.modelData.id, true)
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: win.filteredCategories.length === 0
                                text: Core.I18n.tr("Sin coincidencias", "No matches")
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.italic: false
                                color: Theme.colors.fgMuted
                            }
                        }
                    }
                }

                // Vertical 1px hairline divider
                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
                }

                // Right column: Top navigation bar (44px) + scrollable page Loader
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        // Top navigation bar (44px)
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 20
                                anchors.rightMargin: 16
                                spacing: 8

                                // Back button (28x28, radius 8)
                                Rectangle {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 8
                                    opacity: win.canGoBack ? 1.0 : 0.35
                                    color: backMouse.containsMouse && win.canGoBack
                                        ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)
                                        : Theme.colors.surface

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅁"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 15
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }

                                    MouseArea {
                                        id: backMouse
                                        anchors.fill: parent
                                        enabled: win.canGoBack
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: win.goBack()
                                    }
                                }

                                // Forward button (28x28, radius 8)
                                Rectangle {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 8
                                    opacity: win.canGoForward ? 1.0 : 0.35
                                    color: fwdMouse.containsMouse && win.canGoForward
                                        ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.12)
                                        : Theme.colors.surface

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅂"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 15
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }

                                    MouseArea {
                                        id: fwdMouse
                                        anchors.fill: parent
                                        enabled: win.canGoForward
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: win.goForward()
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                // Close button (28x28, radius 8)
                                Rectangle {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 8
                                    color: closeMouse.containsMouse
                                        ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
                                        : "transparent"

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅖"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 14
                                        font.italic: false
                                        color: closeMouse.containsMouse ? Theme.colors.fg : Theme.colors.fgMuted
                                    }

                                    MouseArea {
                                        id: closeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Core.ShellState.closeSettings()
                                    }
                                }
                            }
                        }

                        // Scrollable content area (Flickable + thin scrollbar + single-page Loader)
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Flickable {
                                id: detailFlick
                                anchors.fill: parent
                                anchors.leftMargin: 20
                                anchors.rightMargin: 20
                                anchors.bottomMargin: 20
                                clip: true
                                contentWidth: width
                                contentHeight: pageLoader.item ? pageLoader.item.implicitHeight + 8 : 0
                                boundsBehavior: Flickable.StopAtBounds

                                Loader {
                                    id: pageLoader
                                    width: detailFlick.width
                                    y: 4
                                    opacity: 0.0

                                    onLoaded: {
                                        const dur = Config.motionPageFade ? Config.animDuration(140) : 0
                                        if (dur <= 0) {
                                            opacity = 1.0
                                        } else {
                                            pageFadeAnim.duration = dur
                                            pageFadeAnim.easing.type = Config.animEasingType()
                                            pageFadeAnim.easing.overshoot = Config.animOvershoot()
                                            pageFadeAnim.restart()
                                        }
                                    }

                                    NumberAnimation {
                                        id: pageFadeAnim
                                        target: pageLoader
                                        property: "opacity"
                                        from: 0.0
                                        to: 1.0
                                        duration: Config.motionPageFade ? Config.animDuration(140) : 0
                                        easing.type: Config.animEasingType()
                                        easing.overshoot: Config.animOvershoot()
                                    }
                                }

                                Connections {
                                    target: pageLoader.item
                                    ignoreUnknownSignals: true
                                    function onLockRequested() {
                                        Core.ShellState.closeSettings()
                                        win.lockRequested()
                                    }
                                }
                            }

                            // Discrete thin OLED scrollbar
                            Item {
                                readonly property bool scrollable: detailFlick.contentHeight > detailFlick.height + 2
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.right: parent.right
                                anchors.topMargin: 6
                                anchors.bottomMargin: 20
                                anchors.rightMargin: 6
                                width: 3
                                visible: scrollable

                                Rectangle {
                                    width: parent.width
                                    radius: 2
                                    color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.28)
                                    opacity: detailFlick.moving ? 0.9 : 0.45
                                    height: Math.max(24, Math.round((detailFlick.height / Math.max(1, detailFlick.contentHeight)) * parent.height))
                                    y: detailFlick.contentHeight > detailFlick.height
                                        ? Math.round((detailFlick.contentY / (detailFlick.contentHeight - detailFlick.height)) * Math.max(0, parent.height - height))
                                        : 0

                                    Behavior on opacity {
                                        enabled: !Config.reducedMotion
                                        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
