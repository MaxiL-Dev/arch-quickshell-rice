# Contexto V2 y Planificación Modular: Dynamic Island Rice en Quickshell

## 1. Punto de Partida (Estado Base Verificado)
El repositorio `~/arch-quickshell-rice` ya cuenta con una base operativa validada sobre Arch Linux:
- **Stack instalado:** Hyprland `0.57.2` (configuración en Lua: `hyprland.lua`), Quickshell `0.3.2` (Qt6 `6.12.1`), PipeWire, WirePlumber, UPower, NetworkManager, `foot`, `hyprpaper`, GNU Stow (`--no-folding`), `ttf-jetbrains-mono-nerd`, `noto-fonts-emoji`.
- **Despliegue reproducible:** `./install.sh` idempotente con autodetección de hardware (`vm`, `desktop`, `laptop`), backup seguro que ignora rutas dentro de `$REPO_DIR` y symlinks por perfiles (`~/.config/hypr/host.lua` -> `profiles/<perfil>.lua`).
- **Reglas técnicas obligatorias (NO romper):**
  - Hyprland 0.57+ usa exclusivamente Lua (`hl.config`, `hl.env`, `hl.bind`, `hl.on("hyprland.start", ...)` y `hyprctl dispatch 'hl.dsp....'`). Stubs en `/usr/share/hypr/stubs`.
  - En VMware, `QT_QUICK_BACKEND=software` y `cursor.no_hardware_cursors = 1` deben permanecer **exclusivamente** en `profiles/vm.lua`.
  - Nunca hardcodear el usuario `mazi` ni nombres de monitores de VM en archivos compartidos; usar `Quickshell.env("HOME")` / `os.getenv("HOME")`.
  - Mantener `.gitattributes` con `eol=lf` y `.gitignore` excluyendo `host.lua`, `*.bak-*` y `**/.qmlls.ini`.
  - Para correr `hyprctl` desde SSH, exportar `XDG_RUNTIME_DIR="/run/user/$(id -u)"` y `HYPRLAND_INSTANCE_SIGNATURE="$(ls -1 "$XDG_RUNTIME_DIR/hypr" | head -n 1)"`.

---

## 2. Objetivo Visual y Funcional (Referencia: Dynamic Island Quickshell)
Evolucionar el esqueleto actual de barra tradicional hacia un entorno unificado estilo **Dynamic Island** moderno, oscuro, con bordes redondeados suaves, animaciones fluidas tipo spring/OutCubic y control total desde Quickshell:
- Barra superior flotante centrada (píldora principal + 2 botones satélite circulares) con soporte opcional de **Notch Mode** (pegada al borde superior) y **Game Mode** (minimalista / sin distracciones).
- Popups contextuales y vistas que mutan directamente desde la isla: Media Player, Calendario mensual, Control Center con submenús internos, App Launcher, Power Menu, Notificaciones en vivo, OSD de volumen/brillo, Lock Screen nativo, Polkit UI, Selector de Temas, Selector de Wallpapers y Ventana de Settings en vivo.
- **Todo debe vivir versionado en `~/arch-quickshell-rice`** (dotfiles, perfiles Lua, paquetes, scripts auxiliares, temas y assets mínimos) para poder replicarlo en `desktop` y `laptop` ejecutando solo `./install.sh`.

---

## 3. Arquitectura Objetivo del Repositorio

    ~/arch-quickshell-rice/
    ├── install.sh
    ├── README.md
    ├── .gitignore
    ├── .gitattributes
    ├── packages/
    │   ├── pacman-base.txt        # Paquetes oficiales comunes (hyprland, quickshell, pipewire, etc.)
    │   ├── pacman-vm.txt          # open-vm-tools, mesa (SIN xf86-video-vmware)
    │   ├── pacman-desktop.txt     # ddcutil (brillo monitor externo opcional)
    │   ├── pacman-laptop.txt      # brightnessctl, power-profiles-daemon, bluez, bluez-utils
    │   └── aur-optional.txt       # Opcionales (ej. matugen para Material You)
    ├── profiles/
    │   ├── vm.lua                 # QT_QUICK_BACKEND=software, no_hardware_cursors, reducedMotion
    │   ├── desktop.lua            # Aceleración GPU completa, monitores de escritorio
    │   └── laptop.lua             # Aceleración GPU, touchpad, teclas brillo, Bluetooth
    ├── themes/                    # Paletas JSON versionadas (catppuccin, gruvbox-material, everforest, kanagawa, tokyo-night)
    ├── scripts/
    │   └── apply-theme.sh         # Sincroniza colors.json, foot-colors.ini y colores de borde Hyprland
    └── dotfiles/
        ├── hypr/.config/hypr/
        │   └── hyprland.lua       # Keybinds IPC, autostart, carga de host.lua y bordes dinámicos
        ├── foot/.config/foot/
        │   └── foot.ini           # Incluye ~/.cache/quickshell/foot-colors.ini
        └── quickshell/.config/quickshell/
            ├── shell.qml          # Orquestador raíz (Island, LockScreen, Settings, Polkit, IPC)
            ├── config/
            │   ├── Config.qml     # Settings reactivos persistidos en ~/.config/quickshell/settings.json
            │   └── Theme.qml      # Tokens de color/tipografía/radio + FileView sobre colors.json
            ├── core/
            │   ├── ShellState.qml # Máquina de estados única de la isla y exclusividad de popups
            │   └── IpcRouter.qml  # IpcHandler para keybinds de Hyprland
            ├── components/        # Primitivas UI: IslandSurface, PillSlider, ToggleTile, IconButton, SearchInput
            ├── services/
            │   ├── SystemInfo.qml          # Laptop vs Desktop (UPower), Game Mode, Power Profiles
            │   ├── AudioService.qml        # PipeWire: sinks, sources, volumen/mute y mixer por app
            │   ├── MediaService.qml        # MPRIS: carátula, título, progreso, controles
            │   ├── NetworkService.qml      # nmcli reactivo: estado, SSID, escaneo, conectar/desconectar
            │   ├── BluetoothService.qml    # Adaptador, emparejados, escaneo, connect/pair
            │   ├── DisplayService.qml      # Hyprland monitors (escala), brightnessctl/ddcutil, hyprsunset
            │   ├── NotificationService.qml # Daemon Notifications + historial + DND (Focus)
            │   └── ThemeWallpaperService.qml # Lista de temas/wallpapers + ejecución de apply-theme.sh
            └── modules/
                ├── island/        # IslandWindow, IdlePill, LeftSatellite, RightSatellite
                ├── media/         # MediaPopup
                ├── calendar/      # CalendarPopup
                ├── controlcenter/ # ControlCenterPopup, submenús (Wifi, Bluetooth, Sound, Display), NotificationList
                ├── launcher/      # LauncherView (DesktopEntries + búsqueda en vivo)
                ├── powermenu/     # PowerMenuView (Lock, Suspend, Log Out, Reboot, Power Off)
                ├── osd/           # OsdView (volumen y brillo dentro de la isla)
                ├── notifications/ # NotificationToastView (toasts entrantes en la isla)
                ├── polkit/        # PolkitView (si API disponible en QS 0.3.2; si no, fallback documentado)
                ├── lockscreen/    # LockScreen (WlSessionLock + PAM)
                ├── switchers/     # ThemePickerView y WallpaperPickerView
                └── settings/      # SettingsWindow (edición en vivo de settings.json y layout)

---

## 4. Planificación Detallada por Módulos y Submódulos

NOTA DE IMPLEMENTACIÓN: Antes de codificar cada servicio nativo de Quickshell, verificar en el sistema los módulos/QML types disponibles en `quickshell 0.3.2` (inspeccionando `/usr/lib/qt6/qml/Quickshell/` o la salida de `qs`). Si una API específica (ej. Bluetooth o Polkit nativo) no existe en esta versión, implementar un wrapper limpio sobre CLI (`bluetoothctl`, `nmcli`) o mantener `hyprpolkitagent` como fallback documentado.

### MÓDULO 0 — Núcleo Reactivo, Estado y Primitivas UI
Objetivo: establecer la base arquitectónica que evita duplicación de código y conflictos entre ventanas.
- **0.1 `config/Config.qml`:** Singleton con `FileView` + `JsonAdapter` sobre `~/.config/quickshell/settings.json` (con valores por defecto seguros si el archivo no existe). Campos: `notchMode`, `collapsedWidth`, `expandedHeight`, `edgeGap`, `innerPadding`, `cornerRadius`, `expandedRadius`, `showStatusIcons`, `alwaysShowMediaPill`, `stageLiftOnHover`, `gameMode`, `reducedMotion`, `launcherWidth`, `launcherRowHeight`, `launcherVisibleRows`, `controlCenterLayout` (orden/visibilidad de bloques) y `activeTheme`.
- **0.2 `config/Theme.qml`:** Extender el singleton actual con tokens completos (`bg`, `bgAlpha`, `surface`, `surfaceHover`, `border`, `fg`, `fgMuted`, `accent`, `accentFg`, `warning`, `urgent`) leyendo `~/.cache/quickshell/colors.json` con hot-reload.
- **0.3 `core/ShellState.qml`:** Máquina de estados central (`activeMode`: `"idle"`, `"clockWeek"`, `"calendar"`, `"media"`, `"controlCenter"`, `"launcher"`, `"powerMenu"`, `"themePicker"`, `"wallpaperPicker"`, `"osd"`, `"toast"`, `"polkit"`). Funciones `open(mode)`, `toggle(mode)`, `close()`, prioridad de interrupciones (ej. `osd`/`toast` no cierran `launcher`, `Esc` o clic en scrim transparente cierra popups abiertos).
- **0.4 `components/`:** Crear controles reutilizables con animaciones controladas por `Config.reducedMotion`: `IslandSurface.qml` (fondo, borde, sombra/radio), `PillSlider.qml` (barra estilo cápsula arrastrable con ícono y porcentaje), `ToggleTile.qml` (tile con botón principal y flecha opcional para abrir submenú), `IconButton.qml` y `SearchInput.qml`.

### MÓDULO 1 — Dynamic Island Shell (Contenedor, Satélites e IPC)
Objetivo: reemplazar la barra fija actual por la Dynamic Island interactiva y exponer comandos IPC a Hyprland.
- **1.1 `modules/island/IslandWindow.qml`:** `PanelWindow` por monitor (`Variants` sobre `Quickshell.screens`) anclado arriba. Maneja un `Item` contenedor central con animaciones suaves de `implicitWidth`, `implicitHeight` y `radius`. Soporta `notchMode` (anclado a `topMargin: 0` con esquinas superiores rectas) y `gameMode` (oculta satélites y reduce tamaño). Gestiona `WlrLayershell.keyboardFocus` dinámicamente (solo captura foco cuando hay vista con input como Launcher, PowerMenu, Switchers o Polkit).
- **1.2 `modules/island/IdlePill.qml`:** Muestra únicamente la hora actual (`HH:mm`) centrada en negro puro sin bordes. Al hacer hover produce una expansión elástica/swell (`92x34` → `112x44`, zoom sutil de la hora con `scale: 1.12` y separación de satélites de `8px` a `12px`, sin cambiar a fecha ni alterar colores/bordes). El 1er clic abre `clockWeek` (reloj + tira semanal de 7 días en español) y el 2do clic expande al calendario mensual (`calendar`).
- **1.3 `modules/island/LeftSatellite.qml`:** Botón circular separado a la izquierda de la píldora. Reacciona a `MediaService` (muestra ícono de música o mini carátula circular cuando hay reproducción activa). Clic hace `ShellState.toggle("media")`.
- **1.4 `modules/island/RightSatellite.qml`:** Botón circular a la derecha. Muestra ícono de sistema/sliders, punto indicador cuando hay notificaciones sin leer y nivel de batería solo si `SystemInfo.isLaptop`. Clic hace `ShellState.toggle("controlCenter")`.
- **1.5 `core/IpcRouter.qml`:** `IpcHandler` con target `"island"` exponiendo `toggleLauncher()`, `togglePower()`, `toggleControlCenter()`, `toggleThemes()`, `toggleWallpapers()`, `lock()`, `openSettings()`, `toggleGameMode()`.

### MÓDULO 2 — Servicios del Sistema (`services/`)
Objetivo: centralizar toda la lógica de hardware/sistema en Singletons desacoplados de la UI.
- **2.1 `AudioService.qml`:** Basado en `Quickshell.Services.Pipewire` (`PwObjectTracker`). Expone default sink/source, volumen (0–100%), mute, lista de salidas, lista de entradas y nodos de aplicaciones activas (streams) para mixer por app, además de métodos `setVolume`, `toggleMute`, `setDefaultSink`, `setDefaultSource`, `setAppVolume`. Emite señal para disparar OSD.
- **2.2 `MediaService.qml`:** Basado en `Quickshell.Services.Mpris`. Selecciona reproductor activo, expone `hasPlayer`, `title`, `artist`, `album`, `artUrl`, `isPlaying`, `position`, `length` (con Timer de sincronización mientras reproduce) y acciones `playPause()`, `next()`, `previous()`, `seek(pos)`.
- **2.3 `NetworkService.qml`:** Usa `Process` sobre `nmcli` (polling ligero + refresh al abrir submenú). Expone `wifiEnabled`, `connectedSsid`, `signalStrength`, `hasWifiDevice`, lista de redes escaneadas y acciones `toggleWifi()`, `scan()`, `connect(ssid)`, `disconnect()`. En VM sin placa Wi-Fi degrada limpio mostrando Ethernet/N/A sin errores.
- **2.4 `BluetoothService.qml`:** Detecta si hay adaptador Bluetooth (`bluetoothctl` o servicio nativo de QS). Expone `available`, `powered`, dispositivos emparejados, dispositivos cercanos en escaneo y acciones `togglePower()`, `scan()`, `connect(mac)`, `disconnect(mac)`, `pair(mac)`.
- **2.5 `DisplayService.qml`:** Lista monitores desde Hyprland (`name`, `width`, `height`, `refreshRate`, `scale`), permite cambiar escala en vivo (`hyprctl keyword monitor ...`). Brillo: usa `brightnessctl` en `laptop`, `ddcutil` opcional en `desktop` y fallback limpio sin error en `vm`. Night Light: controla `hyprsunset` (on/off y temperatura en Kelvin, ej. `2500K–6500K`).
- **2.6 `NotificationService.qml`:** Basado en `Quickshell.Services.Notifications` (`NotificationServer`). Guarda historial en memoria, estado `dnd` (Focus mode), emite toast activo para la isla con auto-cierre configurable (ej. 4s) y acciones `dismiss(id)` y `clearAll()`.
- **2.7 `SystemInfo.qml`:** Extender con `gameMode` (al activarse ejecuta script/comandos `hyprctl` para bajar animaciones/blur y cambiar la isla a modo compacto) y soporte opcional de `powerprofilesctl` en `laptop`.
- **2.8 `ThemeWallpaperService.qml`:** Lee `themes/*.json` del repo y lista imágenes de `~/Pictures/Wallpapers` (creando carpeta con 2–3 wallpapers livianos o instrucciones claras si está vacía). Ejecuta `scripts/apply-theme.sh` para actualizar `~/.cache/quickshell/colors.json`, `~/.cache/quickshell/foot-colors.ini`, bordes de Hyprland y wallpaper vía `hyprpaper` (o `swww` si se instala). Soporta preset `material-you` automático si `matugen` está disponible.

### MÓDULO 3 — Popups Contextuales (Media y Calendario)
- **3.1 `modules/media/MediaPopup.qml`:** Tarjeta redondeada anclada al satélite izquierdo: carátula cuadrada con bordes redondeados, título/artista/álbum, barra de progreso interactiva con tiempos (`0:35` / `3:45`) y botones anterior / play-pausa / siguiente.
- **3.2 `modules/calendar/CalendarPopup.qml`:** Calendario mensual centrado bajo la isla: cabecera `< Mes Año >`, grilla de 7 columnas (`D L M X J V S`), resaltado circular en color `accent` para el día actual y botón rápido para regresar al mes actual.

### MÓDULO 4 — Control Center Modular con Submenús Drill-Down
- **4.1 `modules/controlcenter/ControlCenterPopup.qml`:** Contenedor desplegado desde el satélite derecho con `StackView` o transición horizontal entre la vista principal y los submenús (`< Volver`). Respeta la configuración de layout de `Config.qml`.
- **4.2 Vista Principal:**
  - Grilla de Quick Toggles: `Wi-Fi` (con SSID y flecha `>`), `Bluetooth` (con estado y `>`), `Focus` (DND), `Game Mode` y botón circular `Night Light`.
  - Sliders rápidos: `Sound` (con icono mute + slider + flecha `>`) y `Display` (brillo + flecha `>`).
  - Bloque inferior `Notifications` con encabezado `Clear all` y lista scrolleable (`NotificationList.qml`).
- **4.3 Submenús Internos:**
  - `WifiSubmenu.qml`: toggle Wi-Fi, red actual con botón Disconnect, lista de redes detectadas con nivel de señal y botón Connect.
  - `BluetoothSubmenu.qml`: toggle Bluetooth, sección Paired (Connect/Disconnect) y sección Nearby con escaneo (Pair).
  - `SoundSubmenu.qml`: lista radio de Outputs, slider Master con %, lista radio de Inputs (micrófonos) y sección de volumen por aplicación (streams PipeWire).
  - `DisplaySubmenu.qml`: tarjeta por cada monitor detectado con barra de brillo, píldoras de escala (`1.0x`, `1.25x`, `1.5x`, `1.75x`, `2.0x`), info de resolución/Hz y tarjeta de `Night Light` con toggle y slider de temperatura (`K`).

### MÓDULO 5 — Vistas Morphing en la Isla (Launcher, Power, OSD, Toasts, Polkit)
- **5.1 `modules/launcher/LauncherView.qml`:** Expande la píldora central hacia abajo con campo `Search...` auto-enfocado y lista filtrada en tiempo real desde `DesktopEntries.applications`. Muestra ícono de app, nombre y descripción; navegación con `Up`/`Down`, lanzamiento con `Enter`, cierre con `Esc`. Altura animada según cantidad de coincidencias.
- **5.2 `modules/powermenu/PowerMenuView.qml`:** Expande la isla en una fila horizontal con 5 botones grandes redondeados: `Lock`, `Suspend`, `Log Out`, `Reboot`, `Power Off`. Navegación con `Left`/`Right` + `Enter` y clic directo.
- **5.3 `modules/osd/OsdView.qml`:** Al cambiar volumen (teclas `XF86Audio*` o `AudioService`) o brillo (`XF86MonBrightness*`), la isla muta brevemente a una píldora horizontal con ícono, barra de progreso animada y porcentaje, volviendo a `idle` tras 1.8s.
- **5.4 `modules/notifications/NotificationToastView.qml`:** Cuando llega una notificación (y `Focus`/DND está apagado), la isla se expande mostrando ícono, app, título y cuerpo. Clic abre/descarta; tras timeout se contrae y queda en el historial del Control Center.
- **5.5 `modules/polkit/PolkitView.qml`:** Verificar soporte nativo en Quickshell 0.3.2 (`Quickshell.Services.Polkit` o equivalente). Si existe, implementarlo dentro de la isla (título, comando a elevar, input de contraseña, `Cancel`/`Authenticate`); si no está compilado en 0.3.2, dejar `hyprpolkitagent` activo desde `hyprland.lua` y documentarlo en `README.md`.

### MÓDULO 6 — Lock Screen Nativo
- **6.1 `modules/lockscreen/LockScreen.qml`:** Implementado con `WlSessionLock` y `Quickshell.Services.Pam`. Muestra fondo con wallpaper actual desenfocado (`MultiEffect` / `FastBlur` con fallback liviano en `vm`), mini barra superior derecha (Wi-Fi + batería si es laptop), fecha y reloj grande centrado, avatar/usuario abajo y campo de contraseña que aparece al teclear cualquier tecla, con animación de error si la contraseña falla.
- **6.2 Integración:** Expuesto vía `IpcRouter` (`qs ipc call island lock`), conectado al botón `Lock` del Power Menu y al keybind `Super + L` en `hyprland.lua`.

### MÓDULO 7 — Switchers Visuales (Temas y Wallpapers)
- **7.1 `themes/*.json` + `scripts/apply-theme.sh`:** Incluir al menos 5 presets bien curados en el repo (`catppuccin`, `gruvbox-material`, `everforest`, `kanagawa`, `tokyo-night`) más opción `material-you` (si `matugen` está instalado). El script actualiza `~/.cache/quickshell/colors.json`, `~/.cache/quickshell/foot-colors.ini` y colores de borde activo/inactivo de Hyprland vía `hyprctl`.
- **7.2 `modules/switchers/ThemePickerView.qml`:** Carrusel horizontal en la isla con barra `Search themes...`, tarjetas con nombre del tema y 6 círculos de vista previa de colores. Navegación por teclado (`Left`/`Right` + `Enter` para aplicar).
- **7.3 `modules/switchers/WallpaperPickerView.qml`:** Carrusel horizontal de miniaturas con nombre de archivo y contador (`1/N`), navegación con teclado y aplicación en vivo mediante `hyprpaper` (o `swww` si está disponible).

### MÓDULO 8 — Ventana de Configuración en Vivo (`SettingsWindow`)
- **8.1 `modules/settings/SettingsWindow.qml`:** Ventana flotante dedicada (`FloatingWindow`) con barra lateral de categorías (`Bar & Island`, `Clock & Date`, `Appearance`, `Motion`, `Launcher`, `Notifications`, `Control Center`, `Lock Screen`, `System`) y buscador de opciones.
- **8.2 Controles en vivo:** Sliders y toggles conectados directamente a `Config.qml` (guardar con debounce en `~/.config/quickshell/settings.json` viendo los cambios en la isla en tiempo real).
- **8.3 Editor del Control Center:** Permitir activar/desactivar módulos del Control Center, reordenarlos (arriba/abajo o drag), alternar presets (`Full`, `Compact`) y botón `Reset`.

### MÓDULO 9 — Integración Final del Repositorio, Perfiles y Validación Limpia
- **9.1 `dotfiles/hypr/.config/hypr/hyprland.lua`:**
  - Keybinds IPC: `Super + R` (Launcher), `Super + L` (Lock), `Super + Escape` (Power Menu), `Super + T` (Theme Picker), `Super + W` (Wallpaper Picker), `Super + N` (Control Center), `Super + ,` (Settings).
  - Teclas multimedia (`XF86Audio*`, `XF86MonBrightness*`) sincronizadas con los servicios/OSD.
  - Reglas visuales acordes (bordes redondeados, gaps equilibrados y `foot` con transparencia/colores sincronizados).
- **9.2 `dotfiles/foot/.config/foot/foot.ini`:** Configuración minimalista de `foot` con `JetBrainsMono Nerd Font` e `include=~/.cache/quickshell/foot-colors.ini`.
- **9.3 `packages/*.txt`, `profiles/*.lua` e `install.sh`:**
  - Agregar en `packages/pacman-base.txt` los paquetes oficiales nuevos que se incorporen (`libnotify`, `playerctl`, `hyprsunset`, `wl-clipboard`, etc.) sin romper instalaciones en VM.
  - Asegurar que `install.sh` haga stow de `hypr`, `quickshell` y `foot` con `--no-folding`, inicialice `~/.cache/quickshell/colors.json`, `~/.cache/quickshell/foot-colors.ini` y `~/.config/quickshell/settings.json` si no existen, y aplique el tema por defecto.
  - Pulir `profiles/vm.lua` (con `reducedMotion` opcional si hace falta fluidez bajo software rendering), `profiles/desktop.lua` y `profiles/laptop.lua`.
- **9.4 Documentación y QA:**
  - Actualizar `README.md` con arquitectura, atajos de teclado, requisitos y pasos de instalación por perfil.
  - Verificar ausencia de errores en `hyprctl configerrors`, `bash -n install.sh`, `bash -n scripts/apply-theme.sh` y logs de `qs`.

---

## 5. Metodología de Trabajo para el Agente
1. **Avanzar estrictamente Módulo por Módulo (del 0 al 9).** No saltar a módulos posteriores sin verificar el anterior.
2. **Al terminar cada módulo:**
   - Probar en vivo recargando Quickshell (`env QT_QUICK_BACKEND=software qs`) y revisar el log para asegurar 0 errores de QML/binding.
   - Validar `hyprctl configerrors` si se tocó `hyprland.lua` y `bash -n` si se tocó algún `.sh`.
   - Hacer un **commit de Git limpio y atómico** por módulo (ej. `feat(module-0): reactive config, theme tokens and shell state`).
   - Informar brevemente qué se probó y qué quedó funcionando antes de seguir (o continuar si el usuario indicó ejecución autónoma por fases).
3. **Priorizar estabilidad y rendimiento en VM:** evitar efectos GPU costosos obligatorios cuando `Config.reducedMotion` o el perfil `vm` están activos, manteniendo la misma estética fluida en `desktop` y `laptop`.
