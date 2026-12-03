import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Scope {
    id: root

    signal lockRequested()

    FloatingWindow {
        id: win
        title: "Dynamic Island Settings"
        visible: Core.ShellState.settingsWindowOpen
        implicitWidth: 820
        implicitHeight: 560
        minimumSize: Qt.size(660, 440)
        color: Theme.bg

        onClosed: Core.ShellState.closeSettings()

        property string activeCategory: "Bar & Island"
        property string searchQuery: ""

        readonly property var categories: [
            { id: "Bar & Island", icon: "󰀻" },
            { id: "Clock & Date", icon: "󰥔" },
            { id: "Appearance", icon: "󰏘" },
            { id: "Motion", icon: "󰑐" },
            { id: "Launcher", icon: "" },
            { id: "Notifications", icon: "󰂚" },
            { id: "Control Center", icon: "󰒓" },
            { id: "Lock Screen", icon: "󰌾" },
            { id: "System", icon: "󰍹" }
        ]

        function matchesSearch(cat, title, desc) {
            const q = searchQuery.trim().toLowerCase()
            if (q === "") return activeCategory === cat
            return title.toLowerCase().includes(q)
                || desc.toLowerCase().includes(q)
                || cat.toLowerCase().includes(q)
        }

        function setCcOrder(nextOrder) {
            Config.controlCenterLayout.order = nextOrder
            Config.save()
        }

        function moveSection(index, delta) {
            const arr = []
            for (let i = 0; i < Config.controlCenterLayout.order.length; i++) {
                arr.push(Config.controlCenterLayout.order[i])
            }
            const target = index + delta
            if (target < 0 || target >= arr.length) return
            const tmp = arr[index]
            arr[index] = arr[target]
            arr[target] = tmp
            setCcOrder(arr)
        }

        function applyCcPreset(presetName) {
            if (presetName === "full") {
                Config.controlCenterLayout.order = ["toggles", "sliders", "notifications"]
                Config.controlCenterLayout.showWifi = true
                Config.controlCenterLayout.showBluetooth = true
                Config.controlCenterLayout.showFocus = true
                Config.controlCenterLayout.showGameMode = true
                Config.controlCenterLayout.showNightLight = true
                Config.controlCenterLayout.showSound = true
                Config.controlCenterLayout.showDisplay = true
                Config.controlCenterLayout.showNotifications = true
            } else if (presetName === "compact") {
                Config.controlCenterLayout.order = ["toggles", "sliders"]
                Config.controlCenterLayout.showWifi = true
                Config.controlCenterLayout.showBluetooth = false
                Config.controlCenterLayout.showFocus = true
                Config.controlCenterLayout.showGameMode = true
                Config.controlCenterLayout.showNightLight = false
                Config.controlCenterLayout.showSound = true
                Config.controlCenterLayout.showDisplay = false
                Config.controlCenterLayout.showNotifications = false
            }
            Config.save()
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Left sidebar
            Rectangle {
                Layout.preferredWidth: 210
                Layout.fillHeight: true
                color: Theme.surface

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        text: "Configuración"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLg
                        font.bold: true
                        color: Theme.fg
                    }

                    SearchInput {
                        id: optSearch
                        Layout.fillWidth: true
                        implicitHeight: 34
                        placeholder: "Buscar opción..."
                        onTextChanged: win.searchQuery = text
                        onEscapePressed: {
                            if (text !== "") {
                                clear()
                            } else {
                                Core.ShellState.closeSettings()
                            }
                        }
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        model: win.categories

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCurrent: win.searchQuery.trim() === "" && win.activeCategory === modelData.id

                            width: ListView.view.width
                            height: 36
                            radius: Theme.radiusSm
                            color: isCurrent ? Theme.accent : (catMouse.containsMouse ? Theme.surfaceHover : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: modelData.icon
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSizeMd
                                    color: isCurrent ? Theme.accentFg : Theme.accent
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.id
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    font.bold: isCurrent
                                    color: isCurrent ? Theme.accentFg : Theme.fg
                                }
                            }

                            MouseArea {
                                id: catMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    optSearch.clear()
                                    win.activeCategory = modelData.id
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: Theme.radiusSm
                        color: resetMouse.containsMouse ? Theme.urgent : Theme.bg
                        border.width: 1
                        border.color: Theme.border

                        Text {
                            anchors.centerIn: parent
                            text: "Restablecer defaults"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            font.bold: true
                            color: resetMouse.containsMouse ? Theme.accentFg : Theme.fg
                        }

                        MouseArea {
                            id: resetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Config.resetDefaults()
                        }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: Theme.border
            }

            // Right content area
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: contentCol.implicitHeight + 32
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: contentCol
                    width: parent.width - 36
                    x: 18
                    y: 16
                    spacing: 10

                    Text {
                        text: win.searchQuery.trim() !== ""
                            ? ("Resultados para \"" + win.searchQuery.trim() + "\"")
                            : win.activeCategory
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXl
                        font.bold: true
                        color: Theme.fg
                    }

                    // --- BAR & ISLAND ---
                    SettingToggle {
                        visible: win.matchesSearch("Bar & Island", "Notch Mode", "Pegar la isla al borde superior con esquinas rectas")
                        title: "Notch Mode"
                        description: "Pegar la isla al borde superior con esquinas superiores rectas"
                        checked: Config.notchMode
                        onToggled: { Config.notchMode = !Config.notchMode; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Bar & Island", "Always Show Media Pill", "Mostrar satélite multimedia incluso sin reproductor activo")
                        title: "Always Show Media Pill"
                        description: "Mostrar satélite izquierdo aunque no haya música reproduciéndose"
                        checked: Config.alwaysShowMediaPill
                        onToggled: { Config.alwaysShowMediaPill = !Config.alwaysShowMediaPill; Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Bar & Island", "Collapsed Width", "Ancho de la píldora en reposo")
                        title: "Collapsed Width"
                        description: "Ancho base de la píldora central (" + Config.collapsedWidth + " px)"
                        value: Config.collapsedWidth
                        minVal: 140
                        maxVal: 360
                        unit: "px"
                        onChangedValue: (v) => { Config.collapsedWidth = Math.round(v); Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Bar & Island", "Collapsed Height", "Alto de la píldora y satélites")
                        title: "Collapsed Height"
                        description: "Altura en reposo de la isla y satélites (" + Config.collapsedHeight + " px)"
                        value: Config.collapsedHeight
                        minVal: 28
                        maxVal: 52
                        unit: "px"
                        onChangedValue: (v) => { Config.collapsedHeight = Math.round(v); Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Bar & Island", "Expanded Height", "Altura máxima expandida")
                        title: "Expanded Height"
                        description: "Altura base para vistas expandidas (" + Config.expandedHeight + " px)"
                        value: Config.expandedHeight
                        minVal: 280
                        maxVal: 540
                        unit: "px"
                        onChangedValue: (v) => { Config.expandedHeight = Math.round(v); Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Bar & Island", "Edge Gap", "Separación al borde superior")
                        title: "Edge Gap"
                        description: "Separación superior cuando Notch Mode está apagado (" + Config.edgeGap + " px)"
                        value: Config.edgeGap
                        minVal: 0
                        maxVal: 24
                        unit: "px"
                        onChangedValue: (v) => { Config.edgeGap = Math.round(v); Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Bar & Island", "Inner Padding", "Margen interno de la isla")
                        title: "Inner Padding"
                        description: "Espaciado interno de los contenedores (" + Config.innerPadding + " px)"
                        value: Config.innerPadding
                        minVal: 6
                        maxVal: 24
                        unit: "px"
                        onChangedValue: (v) => { Config.innerPadding = Math.round(v); Config.save() }
                    }

                    // --- CLOCK & DATE ---
                    SettingToggle {
                        visible: win.matchesSearch("Clock & Date", "Show Status Icons", "Iconos de DND y batería baja junto al reloj")
                        title: "Show Status Icons"
                        description: "Mostrar micro-iconos (DND / batería) dentro de la píldora central"
                        checked: Config.showStatusIcons
                        onToggled: { Config.showStatusIcons = !Config.showStatusIcons; Config.save() }
                    }

                    // --- APPEARANCE ---
                    SettingSlider {
                        visible: win.matchesSearch("Appearance", "Corner Radius", "Radio en estado colapsado")
                        title: "Corner Radius"
                        description: "Radio de bordes en estado idle (" + Config.cornerRadius + " px)"
                        value: Config.cornerRadius
                        minVal: 8
                        maxVal: 32
                        unit: "px"
                        onChangedValue: (v) => { Config.cornerRadius = Math.round(v); Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Appearance", "Expanded Radius", "Radio de bordes al expandir")
                        title: "Expanded Radius"
                        description: "Radio de bordes para popups y vistas abiertas (" + Config.expandedRadius + " px)"
                        value: Config.expandedRadius
                        minVal: 12
                        maxVal: 36
                        unit: "px"
                        onChangedValue: (v) => { Config.expandedRadius = Math.round(v); Config.save() }
                    }

                    Rectangle {
                        visible: win.matchesSearch("Appearance", "Active Theme", "Tema activo paleta colores")
                        Layout.fillWidth: true
                        implicitHeight: themeCol.implicitHeight + 20
                        radius: Theme.radiusMd
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.border

                        ColumnLayout {
                            id: themeCol
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            Text {
                                text: "Tema activo (" + Config.activeTheme + ")"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.bold: true
                                color: Theme.fg
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 8

                                Repeater {
                                    model: Services.ThemeWallpaperService.themes

                                    Rectangle {
                                        required property var modelData
                                        readonly property bool active: modelData.id === Config.activeTheme
                                        implicitWidth: tLbl.implicitWidth + 20
                                        implicitHeight: 30
                                        radius: 15
                                        color: active ? Theme.accent : (tMouse.containsMouse ? Theme.surfaceHover : Theme.bg)
                                        border.width: 1
                                        border.color: active ? Theme.accent : Theme.border

                                        Text {
                                            id: tLbl
                                            anchors.centerIn: parent
                                            text: modelData.name || modelData.id
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            font.bold: active
                                            color: active ? Theme.accentFg : Theme.fg
                                        }

                                        MouseArea {
                                            id: tMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Services.ThemeWallpaperService.applyTheme(modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // --- MOTION ---
                    SettingToggle {
                        visible: win.matchesSearch("Motion", "Reduced Motion", "Desactivar animaciones para menor consumo o VM")
                        title: "Reduced Motion"
                        description: "Desactiva animaciones y desenfoque pesado (recomendado en VM)"
                        checked: Config.reducedMotion
                        onToggled: { Config.reducedMotion = !Config.reducedMotion; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Motion", "Stage Lift on Hover", "Resaltar borde al pasar el cursor")
                        title: "Stage Lift on Hover"
                        description: "Resalta el borde de la píldora y satélites al pasar el mouse"
                        checked: Config.stageLiftOnHover
                        onToggled: { Config.stageLiftOnHover = !Config.stageLiftOnHover; Config.save() }
                    }

                    // --- LAUNCHER ---
                    SettingSlider {
                        visible: win.matchesSearch("Launcher", "Launcher Width", "Ancho del buscador de aplicaciones")
                        title: "Launcher Width"
                        description: "Ancho de la isla al abrir el Launcher (" + Config.launcherWidth + " px)"
                        value: Config.launcherWidth
                        minVal: 380
                        maxVal: 720
                        unit: "px"
                        onChangedValue: (v) => { Config.launcherWidth = Math.round(v); Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Launcher", "Row Height", "Alto de cada fila de aplicación")
                        title: "Row Height"
                        description: "Altura por aplicación en la lista (" + Config.launcherRowHeight + " px)"
                        value: Config.launcherRowHeight
                        minVal: 36
                        maxVal: 64
                        unit: "px"
                        onChangedValue: (v) => { Config.launcherRowHeight = Math.round(v); Config.save() }
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Launcher", "Visible Rows", "Cantidad máxima de filas visibles")
                        title: "Visible Rows"
                        description: "Filas visibles antes de hacer scroll (" + Config.launcherVisibleRows + ")"
                        value: Config.launcherVisibleRows
                        minVal: 3
                        maxVal: 10
                        unit: ""
                        onChangedValue: (v) => { Config.launcherVisibleRows = Math.round(v); Config.save() }
                    }

                    // --- NOTIFICATIONS ---
                    SettingToggle {
                        visible: win.matchesSearch("Notifications", "Focus / Do Not Disturb", "Silenciar toasts entrantes")
                        title: "Focus / Do Not Disturb"
                        description: "Pausa los toasts emergentes en la isla manteniendo el historial"
                        checked: Services.NotificationService.dnd
                        onToggled: Services.NotificationService.toggleDnd()
                    }

                    SettingSlider {
                        visible: win.matchesSearch("Notifications", "Toast Duration", "Duración del toast en milisegundos")
                        title: "Toast Duration"
                        description: "Tiempo visible de cada toast (" + (Services.NotificationService.toastDurationMs / 1000).toFixed(1) + " s)"
                        value: Services.NotificationService.toastDurationMs
                        minVal: 1500
                        maxVal: 10000
                        unit: "ms"
                        onChangedValue: (v) => { Services.NotificationService.toastDurationMs = Math.round(v / 500) * 500 }
                    }

                    // --- CONTROL CENTER EDITOR ---
                    Rectangle {
                        visible: win.matchesSearch("Control Center", "Presets & Layout Order", "Reordenar bloques toggles sliders notificaciones Full Compact Reset")
                        Layout.fillWidth: true
                        implicitHeight: ccEdCol.implicitHeight + 20
                        radius: Theme.radiusMd
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.border

                        ColumnLayout {
                            id: ccEdCol
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: "Orden de bloques & Presets"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    font.bold: true
                                    color: Theme.fg
                                }

                                SmallBtn { label: "Full"; onClicked: win.applyCcPreset("full") }
                                SmallBtn { label: "Compact"; onClicked: win.applyCcPreset("compact") }
                                SmallBtn { label: "Reset"; onClicked: Config.resetDefaults() }
                            }

                            Repeater {
                                model: Config.controlCenterLayout.order

                                Rectangle {
                                    required property string modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    implicitHeight: 36
                                    radius: Theme.radiusSm
                                    color: Theme.bg
                                    border.width: 1
                                    border.color: Theme.border

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 8
                                        spacing: 6

                                        Text {
                                            Layout.fillWidth: true
                                            text: (index + 1) + ". " + modelData
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSm
                                            color: Theme.fg
                                        }

                                        IconButton {
                                            size: 26
                                            icon: "󰅃"
                                            iconSize: Theme.fontSizeXs
                                            interactive: index > 0
                                            opacity: interactive ? 1.0 : 0.35
                                            onClicked: win.moveSection(index, -1)
                                        }

                                        IconButton {
                                            size: 26
                                            icon: "󰅀"
                                            iconSize: Theme.fontSizeXs
                                            interactive: index < Config.controlCenterLayout.order.length - 1
                                            opacity: interactive ? 1.0 : 0.35
                                            onClicked: win.moveSection(index, 1)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Wi-Fi Tile", "Mostrar tile Wi-Fi en Control Center")
                        title: "Show Wi-Fi Tile"
                        description: "Bloque Wi-Fi / Red con submenú"
                        checked: Config.controlCenterLayout.showWifi
                        onToggled: { Config.controlCenterLayout.showWifi = !Config.controlCenterLayout.showWifi; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Bluetooth Tile", "Mostrar tile Bluetooth en Control Center")
                        title: "Show Bluetooth Tile"
                        description: "Bloque Bluetooth con submenú"
                        checked: Config.controlCenterLayout.showBluetooth
                        onToggled: { Config.controlCenterLayout.showBluetooth = !Config.controlCenterLayout.showBluetooth; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Focus Tile", "Mostrar tile Focus DND")
                        title: "Show Focus Tile"
                        description: "Acceso rápido a No molestar"
                        checked: Config.controlCenterLayout.showFocus
                        onToggled: { Config.controlCenterLayout.showFocus = !Config.controlCenterLayout.showFocus; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Game Mode Tile", "Mostrar tile Game Mode")
                        title: "Show Game Mode Tile"
                        description: "Acceso rápido a Game Mode"
                        checked: Config.controlCenterLayout.showGameMode
                        onToggled: { Config.controlCenterLayout.showGameMode = !Config.controlCenterLayout.showGameMode; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Night Light Button", "Mostrar botón Night Light")
                        title: "Show Night Light Button"
                        description: "Botón circular de filtro cálido en cabecera"
                        checked: Config.controlCenterLayout.showNightLight
                        onToggled: { Config.controlCenterLayout.showNightLight = !Config.controlCenterLayout.showNightLight; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Sound Slider", "Mostrar slider de volumen")
                        title: "Show Sound Slider"
                        description: "Slider rápido de salida de audio"
                        checked: Config.controlCenterLayout.showSound
                        onToggled: { Config.controlCenterLayout.showSound = !Config.controlCenterLayout.showSound; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Display Slider", "Mostrar slider de brillo")
                        title: "Show Display Slider"
                        description: "Slider rápido de pantalla / brillo"
                        checked: Config.controlCenterLayout.showDisplay
                        onToggled: { Config.controlCenterLayout.showDisplay = !Config.controlCenterLayout.showDisplay; Config.save() }
                    }

                    SettingToggle {
                        visible: win.matchesSearch("Control Center", "Show Notifications Section", "Mostrar historial de notificaciones")
                        title: "Show Notifications Section"
                        description: "Lista scrolleable de notificaciones en el Control Center"
                        checked: Config.controlCenterLayout.showNotifications
                        onToggled: { Config.controlCenterLayout.showNotifications = !Config.controlCenterLayout.showNotifications; Config.save() }
                    }

                    // --- LOCK SCREEN ---
                    Rectangle {
                        visible: win.matchesSearch("Lock Screen", "Lock Screen Test", "Bloquear pantalla WlSessionLock PAM")
                        Layout.fillWidth: true
                        implicitHeight: lockRow.implicitHeight + 20
                        radius: Theme.radiusMd
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.border

                        RowLayout {
                            id: lockRow
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: "Lock Screen Nativo (WlSessionLock + PAM)"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    font.bold: true
                                    color: Theme.fg
                                }

                                Text {
                                    text: "Usuario: " + Services.SystemInfo.username + " • Blur " + (Config.reducedMotion ? "desactivado (reducedMotion)" : "activo")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    color: Theme.fgMuted
                                }
                            }

                            SmallBtn {
                                label: "Bloquear ahora"
                                onClicked: {
                                    Core.ShellState.closeSettings()
                                    root.lockRequested()
                                }
                            }
                        }
                    }

                    // --- SYSTEM ---
                    SettingToggle {
                        visible: win.matchesSearch("System", "Game Mode", "Oculta satélites y desactiva animaciones de Hyprland")
                        title: "Game Mode"
                        description: "Modo compacto sin distracciones y sin animaciones/blur en Hyprland"
                        checked: Config.gameMode
                        onToggled: Services.SystemInfo.toggleGameMode()
                    }
                }
            }
        }
    }

    component SettingToggle: Rectangle {
        id: st
        property string title: ""
        property string description: ""
        property bool checked: false
        signal toggled()

        Layout.fillWidth: true
        implicitHeight: stRow.implicitHeight + 20
        radius: Theme.radiusMd
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        RowLayout {
            id: stRow
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: st.title
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.fg
                }

                Text {
                    Layout.fillWidth: true
                    text: st.description
                    wrapMode: Text.WordWrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    color: Theme.fgMuted
                }
            }

            Rectangle {
                implicitWidth: 46
                implicitHeight: 26
                radius: 13
                color: st.checked ? Theme.accent : Theme.bg
                border.width: 1
                border.color: st.checked ? Theme.accent : Theme.border

                Rectangle {
                    width: 20
                    height: 20
                    radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    x: st.checked ? parent.width - width - 3 : 3
                    color: st.checked ? Theme.accentFg : Theme.fgMuted

                    Behavior on x {
                        enabled: !Config.reducedMotion
                        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: st.toggled()
                }
            }
        }
    }

    component SettingSlider: Rectangle {
        id: ss
        property string title: ""
        property string description: ""
        property real value: 0
        property real minVal: 0
        property real maxVal: 100
        property string unit: ""
        signal changedValue(real val)

        Layout.fillWidth: true
        implicitHeight: ssCol.implicitHeight + 20
        radius: Theme.radiusMd
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
            id: ssCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: ss.title
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.fg
                    }

                    Text {
                        text: ss.description
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        color: Theme.fgMuted
                    }
                }

                Text {
                    text: Math.round(ss.value) + (ss.unit !== "" ? (" " + ss.unit) : "")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.accent
                }
            }

            PillSlider {
                Layout.fillWidth: true
                pillHeight: 26
                showPercent: false
                value: (ss.value - ss.minVal) / Math.max(1, ss.maxVal - ss.minVal)
                onMoved: (r) => ss.changedValue(ss.minVal + r * (ss.maxVal - ss.minVal))
            }
        }
    }

    component SmallBtn: Rectangle {
        id: sb
        property string label: ""
        signal clicked()

        implicitWidth: sbTxt.implicitWidth + 18
        implicitHeight: 28
        radius: 14
        color: sbMouse.containsMouse ? Theme.accent : Theme.bg
        border.width: 1
        border.color: sbMouse.containsMouse ? Theme.accent : Theme.border

        Text {
            id: sbTxt
            anchors.centerIn: parent
            text: sb.label
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeXs
            font.bold: true
            color: sbMouse.containsMouse ? Theme.accentFg : Theme.fg
        }

        MouseArea {
            id: sbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: sb.clicked()
        }
    }
}
