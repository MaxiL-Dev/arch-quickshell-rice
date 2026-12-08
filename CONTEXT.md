# Contexto del Proyecto: Arch Linux + Hyprland (Lua) + Quickshell Dynamic Island Rice

## 1. Objetivo General y Perfiles de Hardware
Desarrollar un rice completo, modular y reproducible en Arch Linux basado en **Hyprland (>= 0.57 con configuración en Lua)** y **Quickshell (Qt6 / QML)** con interfaz estilo **Dynamic Island** (estética OLED minimalista negro puro `#000000`), desplegado de forma idempotente mediante **GNU Stow (`--no-folding`)** y `./install.sh` con soporte para tres perfiles de hardware:
- `vm`: esta VM en VMware Workstation Pro (entorno de desarrollo y testing).
- `desktop`: PC de escritorio principal (aceleración GPU completa, `vrr = 1`, sin batería, soporte opcional `ddcutil`).
- `laptop`: notebook (detección automática de batería vía `UPower`, `brightnessctl`, touchpad, `power-profiles-daemon` y Bluetooth).

---

## 2. Entorno Actual de la VM (Auditado en Disco)
- **Host:** Windows corriendo **VMware Workstation Pro** (UEFI, red NAT, aceleración 3D SVGA3D activada).
- **Entorno de desarrollo en VM:** VMware Workstation Pro (UEFI, red NAT, aceleración 3D SVGA3D activada), repo en `~/arch-quickshell-rice` (resuelto dinámicamente en scripts vía `$HOME` / `readlink -f`).
- **Snapshots existentes en VMware:**
  - `01-arch-clean`: Arch minimal + PipeWire + NetworkManager + SSH + `git` + `base-devel` (pendiente para prueba destructiva de `./install.sh`).
  - `02-hypr-base`: base con Hyprland funcionando.
- **Autostart de sesión:** `~/.bash_profile` ejecuta `exec start-hyprland` automáticamente en `tty1` (migrado desde `exec Hyprland` para suprimir la advertencia de inicio; `/usr/share/wayland-sessions/hyprland.desktop` ya usa `/usr/bin/start-hyprland`).
- **Versiones reales instaladas actualmente en la VM:**
  - `hyprland 0.57.2-2`, `quickshell 0.3.2-1`, `qt6-declarative / svg / imageformats / 5compat 6.12.1-1` *(nota: `qs` emite aviso de ABI por haberse compilado contra Qt 6.12.0 y correr sobre 6.12.1)*.
  - `pipewire 1:1.6.12-1`, `wireplumber 0.5.19-1`, `upower 1.91.5-1`, `networkmanager 1.58.1-3`.
  - `open-vm-tools 6:13.1.10-1`, `mesa 1:26.3.1-3`.
  - `foot 1.28.0-2`, `stow 2.4.1-1`, `jq 1.8.2-1`, `curl 8.23.0-2`, `hyprpaper 0.8.5-5`, `hyprsunset 0.4.0-3`, `hyprpolkitagent 0.2.0-4`, `brightnessctl`, `ddcutil`.
  - `ttf-jetbrains-mono-nerd 3.5.1-2`, `noto-fonts-emoji 1:20260924-1`, `adwaita-fonts`, `libnotify 0.8.9-1`, `grim 1.5.0-2`, `nautilus 51.2-1`, `gvfs 1.62.0-3`, `adwaita-icon-theme 51.0-1`, `hyprshot 1.3.0-4`, `playerctl 2.4.1-5`, `wl-clipboard 1:2.3.0-1`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk`, `xdg-utils`.
  - **En `packages/pacman-base.txt` pendientes de instalar en esta VM (cuando tenga red o al correr `./install.sh`):** `inter-font` (el shell cae limpiamente a `Adwaita Sans`) e `imagemagick` (`apply-theme.sh --lock-blur` cae limpiamente a `python3` + `libgdk_pixbuf-2.0.so.0`).

---

## 3. Hallazgos Técnicos Críticos (NO romper ni revertir)
1. **Hyprland 0.57+ usa configuración exclusivamente en Lua (`~/.config/hypr/hyprland.lua`)** — el formato `.conf` y `hyprctl keyword monitor` fueron eliminados (`unknown request`):
   - API verificada: `hl.config({ ... })`, `hl.env("VAR", "VAL")`, `hl.bind(...)`, `hl.monitor({ ... })`, `hl.timer(...)`, `hl.on("hyprland.start", function() ... end)`.
   - Stubs oficiales en `/usr/share/hypr/stubs/hl.meta.lua`.
   - Comandos dinámicos desde CLI/QML: `hyprctl eval 'hl.monitor(...)'` o `hyprctl dispatch 'hl.dsp....'`.
   - Terminal configurada: `foot`. La tecla `Super` funciona en VMware.
2. **Workarounds exclusivos de VMware (solo en `profiles/vm.lua`):**
   - Correr `qs` sin variables en VMware crashea con `wl_surface...attach: Invalid argument` por EGL/SVGA3D. `scripts/start-shell.sh` detecta automáticamente entornos virtuales/software (`systemd-detect-virt --vm`, drivers DRM `vmwgfx`/`bochs-drm`/`qxl`/`vboxvideo`/`simpledrm`/`hyperv_drm` o renderer `llvmpipe`/`svga`) y exporta **`QT_QUICK_BACKEND=software`** solo en ese caso, manteniendo aceleración GPU nativa en `desktop` y `laptop`. Por su parte, `profiles/vm.lua` mantiene `cursor = { no_hardware_cursors = 1 }` y **`hl.env("GSK_RENDERER", "cairo")`** exclusivamente en VM (para que GTK4/Libadwaita y `nautilus` no fallen con `Error 22` en SVGA3D).
   - `Virtual-1` reporta `physical size (mm): 0x0` (Hyprland elegía `scale = 2` con `scale = "auto"`) y suele actualizar el modo preferido en DRM después del boot. `profiles/vm.lua` fija `scale = 1` y lee `/sys/class/drm/card0-Virtual-1/modes` al cargar y con un `hl.timer` one-shot (`2000 ms`).
   - **NO agregar `xf86-video-vmware`** (no existe en repos oficiales ni aplica a Wayland). Solo `open-vm-tools` y `mesa` en `packages/pacman-vm.txt`.
3. **Compatibilidad con software rendering (`QT_QUICK_BACKEND=software`):**
   - No usar `MultiEffect` ni shaders GPU obligatorios en elementos siempre activos de la isla.
   - Resolver recortes redondeados, anillos e íconos vectoriales dinámicos con `Canvas` 2D CPU (`LeftSatellite` carátula `18x18` y `RightSatellite` anillo + Wi-Fi 3 arcos).
   - Evitar disparar `Canvas.requestPaint()` durante animaciones de hover: mantener tamaño fijo del `Canvas` y escalar un `Item` contenedor padre mediante `scale`.
   - En `MediaPopup.qml`, el fondo ambiental desenfocado se resuelve sin `MultiEffect` mediante `Image` de baja resolución (`sourceSize: 24x24`) + velo OLED + máscara `Canvas` de 4 esquinas; en `LockScreen.qml`, mediante desenfoque gaussiano pre-renderizado en `~/.cache/quickshell/lock-wallpaper.jpg` (`magick` con fallback a `ffmpeg` o `python3` + `libgdk_pixbuf-2.0.so.0`) + velo OLED.
4. **GNU Stow y backups seguros:**
   - Usar siempre `stow --no-folding` para no ensuciar el repo con `host.lua` o `settings.json`.
   - Al agregar archivos nuevos en `dotfiles/`, re-ejecutar `stow --no-folding --dir="$HOME/arch-quickshell-rice/dotfiles" --target="$HOME" --restow quickshell`.
   - En `install.sh`, `backup_if_real` verifica con `realpath` que el destino no resuelva dentro de `$REPO_DIR` antes de moverlo a `*.bak-*`.
5. **Portabilidad y Git:**
   - Nunca hardcodear un nombre de usuario fijo ni monitores de VM en archivos compartidos; usar `Quickshell.env("HOME")` / `os.getenv("HOME")` / `$HOME`.
   - Mantener `.gitattributes` con `eol=lf` en `*.sh`, `*.qml`, `*.lua` y `.gitignore` excluyendo `**/.qmlls.ini`, `dotfiles/hypr/.config/hypr/host.lua` y `*.bak-*`.

---

## 4. Estado Actual Implementado (Auditado contra el Código)

### Infraestructura base
- `install.sh` operativo e idempotente: autodetecta perfil (`vm`/`desktop`/`laptop`), instala listas de `packages/`, respalda archivos reales y limpia symlinks rotos antes de desplegar con `stow --no-folding`, aplica `chmod +x` a scripts, enlaza `~/.config/hypr/host.lua`, inicializa `~/.config/quickshell/settings.json` (con `reducedMotion: false`), ejecuta `scripts/apply-theme.sh --theme oled`, configura esquema oscuro GTK4 (`gsettings` + `gtk-4.0/settings.ini`), permisos de brillo (`video`, `i2c`, `/etc/modules-load.d/i2c-dev.conf`), habilita servicios `systemd` y configura/migra el arranque automático en `tty1` (`~/.bash_profile` / `~/.zprofile`) usando `exec start-hyprland` cuando no hay Display Manager activo.
- `hyprland.lua` carga `~/.config/hypr/host.lua` y en `hl.on("hyprland.start", ...)` invoca `scripts/start-shell.sh`, que exporta variables Wayland/XDG a D-Bus (`dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP ...`), inicializa tema/caché si falta (`colors.json`, `foot-colors.ini`, `gtk4-colors.css`), lanza `hyprsunset`, inicia `hyprpaper` solo en hardware real (dejando que `WallpaperBackground.qml` actúe de fallback limpio en VM o si `hyprpaper` no corre) y arranca `qs` sin duplicados (con `QT_QUICK_BACKEND=software` solo en VM). Quickshell registra el agente Polkit nativo (`PolkitView.qml`), por lo que no se lanzan daemons conflictivos (`dunst`, `mako`, `waybar`, `hyprlock`, ni `hyprpolkitagent` en paralelo).

### Estética OLED y tipografía
- **Paleta OLED (`Theme.qml` + `themes/oled.json`):** fondo `#000000` opaco (`opacity: 1.0`), sin borde exterior en reposo (`border.width: 0`, `border.color: "transparent"`), tiles internos `#141416`, hover `#1F1F23`, divisores/tracks `#262626`, texto/íconos principales `#EAE3D2`, texto secundario `#9C968B`, acento por defecto `#4FD1A5`, alerta `#D96B6B`.
- **Tipografía:** `Theme.fontFamily: "Inter"` para reloj y textos de UI; `Theme.iconFontFamily: "JetBrainsMono Nerd Font"` exclusivo para íconos Nerd Font y `foot`.
- **Geometría base (`Config.qml` + `IslandWindow.qml`):** altura unificada `34px`, píldora central `92x34` (`radius: 17`) mostrando únicamente `HH:mm` centrado en `idle`, separación de `8px` entre satélites y margen superior `8px`.
- **Satélites:**
  - `LeftSatellite.qml` (`satSize × satSize`, `radius: satSize / 2.0`, `#000000` sin borde, `clip: false` en reposo; al hacer clic izquierdo se expande vía morphing hacia la izquierda/abajo hasta `396x206`, `radius: 26`, `#000000` sin borde, albergando `MediaPopup.qml` mientras la píldora central del reloj y `RightSatellite` permanecen visibles a la derecha alineados arriba): `surface` anclada con `anchors.right: parent.right` sobre animación única en `implicitWidth`/`implicitHeight` (`420ms`/`360ms` `BezierSpline`) manteniendo los `8px` de separación sin hueco ni recorte vertical en `PanelWindow` al colapsar; colapsado muestra la carátula girando estilo vinilo pre-renderizada en un `Canvas` circular (`vinylCanvas`, `visualDiam × visualDiam`, `anchors.centerIn: parent`, `transformOrigin: Item.Center`, `Image` auxiliar oculto `cache: false` para dimensiones reales `implicitWidth`/`implicitHeight` con recorte circular centrado aspect-fill `~82%` del diámetro + borde anular suave `#000000` `1.6px` + orificio central `#000000` `Math.max(2.5, satDim * 0.11)`, repintado únicamente al cambiar `artUrl` o tamaño y rotado entero vía `RotationAnimation` de `13000 ms` pausada al pausar y detenida al expandir) o el glifo musical `"󰎈"` cuando no hay carátula/pista.
  - `RightSatellite.qml` (`34x34`, `#000000` sin borde; al hacer clic izquierdo se expande vía morphing rápido `260ms`/`220ms` al tamaño exacto de `Config.ccWidth × desiredHeight`, `radius: 26`, `#000000` sin borde, albergando `ControlCenterPopup.qml` + `ControlCenterSubmenuCard.qml` paralela para submenús mientras `LeftSatellite` y la píldora central del reloj permanecen visibles arriba a la izquierda):
    - **Mitad superior (`194°` → `346°`, `152°`):** indicador de batería (`152°` completo en `#EAE3D2` en `desktop`/`vm`, y track `#262626` + carga `#EAE3D2` proporcional a `animatedBatteryPercent` en `laptop` con `Behavior` `360ms` `OutQuint`).
    - **Mitad inferior (`166°` → `14°`, `152°`):** hasta 5 workspaces de Hyprland (excluye `id <= 0`, incluye ocupados + enfocado ordenados por `id`) distribuidos proporcionalmente con `gap = 16°` (`segAngle = (152 - 16 * (N - 1)) / N`): `#4FD1A5` para el actual y `#EAE3D2` para ocupados. Animados sobre `Canvas` mediante modelo reactivo (`wsModel` + `Repeater` oculto): `startAngle`/`sweepAngle` (`360ms` `BezierSpline`), `arcOpacity` (`280ms` `OutCubic`), `arcColor` (`300ms` `OutCubic`) y salida diferida (`exiting: true`, remoción a `~380ms`) sin repintar en reposo ni durante el hover.
    - Centro: ícono Wi-Fi de 3 arcos (`WifiArcIcon.qml`, `Canvas` `14x14` colapsado / `16x16` en la píldora Wi-Fi de `ControlCenterPopup.qml`) según `NetworkService.wifiBars` / conexión. Repinta `Canvas` solo ante cambios de batería/workspaces/red (nunca durante el hover).

### Interacciones construidas
- **Hover homogéneo en un solo paso (`scale: 1.0 → 1.16` + desplazamiento vertical `+5px`) anti-parpadeo:**
  - `IslandSurface.qml` elimina `Behavior on radius` encadenado: en expansiones/colapsos el radio (`cornerRadius`) se interpola en lockstep con `width`/`height` (`morphT`), y las coordenadas horizontales de `stageSlot`, `leftSat` y `rightSat` se redondean a píxeles enteros (`Math.round`) para alinear `Rectangle` y `Canvas` sin desfases de medio píxel (`L === R`, `T === B`).
  - En estado colapsado las 3 islas (`LeftSatellite.qml`, píldora central `stageContainer` + `IdlePill.qml`, `RightSatellite.qml`) animan únicamente `scale: 1.0 → 1.16` (`1.08` en Game Mode) junto con desplazamiento vertical `y: 0 → Math.round(5 * uiScale)` (`0` en `notchMode` y Game Mode) con una única curva sincronizada (`200ms` `Easing.OutCubic`, `90ms` en `reducedMotion`) y `transformOrigin` en `Item.Center` (`Item.Top` en `notchMode`), sin mutar `width`/`height`, `satGap`, bordes ni repintar `Canvas`, absorbida por márgenes transparentes seguros (`clusterHitRegion` / `islandWin.implicitHeight`) sin recortes entre `28–44px` y `85%–120%`.
- **Convención global de clics en todas las islas y módulos (`ShellState.expand(island)` / `ShellState.collapse(island)`):**
  - **Regla heredada para cualquier módulo presente y futuro:** **clic izquierdo = expandir / abrir / avanzar un nivel** (nunca cierra un módulo ya abierto); **clic derecho = reducir / retroceder un nivel / cerrar a `"idle"`** (disponible en cualquier zona de la superficie expandida vía `TapHandler` en `stageContainer`, con botones/controles internos aceptando únicamente `Qt.LeftButton`).
  - **Isla central (`"center"`):** clic izquierdo `"idle"` (o cualquier otro popup) → `"clockWeek"` → `"calendar"` (en `"calendar"` permanece abierto; clic izquierdo en `<Mes> <Año>` solo vuelve al mes actual si estabas en otro mes). Clic derecho `"calendar"` → `"clockWeek"` → `"idle"`.
  - **Satélite izquierdo (`"left"` / Media):** clic izquierdo abre `"media"` (si ya está abierto permanece abierto). Clic derecho retrocede subniveles futuros o cierra `"media"` a `"idle"`.
  - **Satélite derecho (`"right"` / Control Center):** clic izquierdo abre `"controlCenter"` (si ya está abierto permanece abierto; los submenús internos se abren con clic izquierdo). Clic derecho dentro de un submenú retrocede a la vista principal de `"controlCenter"`; en la vista principal cierra a `"idle"`.
  - **Patrón de submenús y apertura del Control Center (`ControlCenterPopup.qml` + `ControlCenterSubmenuCard.qml` + `RightSatellite.qml` + `ShellState.qml`):** apertura en animación única sobre `RightSatellite.implicitWidth`/`implicitHeight` + `IslandSurface.radius` (`260ms` abrir / `220ms` cerrar, `100ms`/`80ms` en `reducedMotion`, sin `Behavior` encadenados en `surface.width`/`height`), con `ControlCenterPopup` maquetado siempre a su ancho objetivo fijo (`targetWidth = Config.ccWidth`) y altura calculada de forma directa desde el frame 0 (`desiredHeight`) sin tamaño base intermedio ni relayout por frame; los submenús (`"wifi"`, `"bluetooth"`, `"sound"`, `"display"`) se despliegan en una segunda card OLED paralela independiente (`ControlCenterSubmenuCard.qml`) hacia la derecha o hacia abajo según `Config.ccSubmenuPlacement` (`"right"` | `"bottom"`, deslizando suavemente el clúster hacia la izquierda si hace falta en `"right"` en pantallas como `1280×800` y con fallback automático cuando no cabe en el ancho/alto del monitor, más `rightSubCardHitRegion` registrado en `IslandWindow.qml`), manteniendo ambas cards visibles y operables en simultáneo; tocar el mismo submódulo actúa como toggle, `backRequested()` desde `<` o clic derecho (`TapHandler` en ambas cards vía `ShellState.collapse("right")`) cierra primero la card secundaria y luego el panel principal, y la cadena `FocusScope` (`RightSatellite` → `ControlCenterSubmenuCard` → `subLoader` → `WifiSubmenu` → `pwInput`) conserva el foco automático para contraseñas inline sin clic previo.
  - **Foco de teclado inmediato y detección de clic externo (`IslandWindow.qml` + `ShellState.qml`):** `ShellState.needsKeyboardFocus` es `true` en `"launcher"`, `"wallpaperPicker"`, `"themePicker"`, `"powerMenu"`, `"polkit"` y en `"controlCenter"` únicamente cuando `ShellState.textInputFocused` es `true` (en `"idle"` y vistas de solo lectura como `clockWeek`/`calendar`/`media`/`controlCenter` sin input es `false`). Para garantizar que el scrim (`scrimWin`) nunca tape las islas ni intercepte clics internos, `scrimWin` permanece siempre en `WlrLayer.Top` con `WlrKeyboardFocus.None` mientras `islandWin` (con `mask: Region { item: clusterHitRegion }`) sube a `WlrLayer.Overlay` siempre que `Core.ShellState.isInteractive || Core.ShellState.needsKeyboardFocus`, y cada vista expandida (`ControlCenterPopup`, `MediaPopup`, `CalendarPopup`, `LauncherView`, `PowerMenuView`, `ThemePickerView`, `WallpaperPickerView`) absorbe clics izquierdos sobre zonas vacías con un `MouseArea` base (`z: -1`, `acceptedButtons: Qt.LeftButton`) dejando pasar el clic derecho a su `TapHandler`. `IslandWindow` controla únicamente `WlrLayershell.keyboardFocus` (`WlrKeyboardFocus.Exclusive` cuando `needsKeyboardFocus` es `true` y `WlrKeyboardFocus.None` cuando es `false`, sin enlazar `PanelWindow.focusable` ya que `focusable: true` fuerza `OnDemand`/`2` y exige clic previo). En `Hyprland 0.57`, alternar dinámicamente `None ↔ Exclusive` sobre el `PanelWindow` ya mapeado entrega `wl_keyboard.enter` al instante (~8 ms) y al volver a `None` restaura `wl_keyboard.enter` a la ventana previa del escritorio. La cadena `FocusScope` + `restoreFocusForMode()` en `Window.onActiveChanged` (`winActive`), `onVisibleChanged` y `onEnabledChanged` (`Qt.callLater` + `forceActiveFocus()`) elimina race conditions de foco durante el fade-in y el `Loader`.
  - **Cierre rápido universal:** clic fuera de las islas (scrim transparente) o tecla `Esc` cierran directo a `"idle"`.
- **Expansión en dos clics de la isla central en español (`420ms` `BezierSpline` + fade `240ms`, satélites siempre visibles arriba):**
  1. **1er clic (`clockWeek`, `248x112`, `radius: 24`):** reloj `HH:mm` (`23px`) + tira semanal de 7 días (`hoy - 3` .. `hoy + 3`, hoy en cápsula `#141416` con día en `#4FD1A5`, domingos en `#D96B6B`, fade por opacidad `1.0 / 0.85 / 0.45 / 0.15`).
  2. **2do clic (`calendar`, `294x322`, `radius: 24`):** bloque centrado de `262px` con cabecera `󰅁 <Mes> <Año> 󰅂` (`28x28`, `Theme.navButtonBg`), cabeceras fijas `34x24` (`D L M X J V S`) y grilla fija `6x7` de 42 celdas `34x34` (`#EAE3D2` en el mes, `Theme.dayOutOfMonth` fuera del mes, círculo `30x30` `Theme.colors.accent` en hoy).

### Endpoints IPC reales (`IpcRouter.qml` + `DisplayService.qml`)
- **Target `"island"` (`core/IpcRouter.qml`):**
  - `qs ipc call island toggleLauncher`
  - `qs ipc call island togglePower`
  - `qs ipc call island toggleControlCenter`
  - `qs ipc call island toggleThemes`
  - `qs ipc call island toggleWallpapers`
  - `qs ipc call island toggleClockWeek`
  - `qs ipc call island toggleCalendar`
  - `qs ipc call island toggleMedia`
  - `qs ipc call island lock`
  - `qs ipc call island openSettings`
  - `qs ipc call island toggleGameMode`
  - `qs ipc call island toggleNightLight`
  - `qs ipc call island brightnessUp`
  - `qs ipc call island brightnessDown`
  - `qs ipc call island close`
- **Target `"brightness"` (`services/DisplayService.qml`):**
  - `qs ipc call brightness up` / `down` / `set <percent>` / `toggleNightLight` / `refresh`

---

## 5. Estructura Actual del Repositorio

    ~/arch-quickshell-rice/
    ├── CONTEXT.md
    ├── README.md
    ├── install.sh
    ├── .gitignore
    ├── .gitattributes
    ├── packages/
    │   ├── pacman-base.txt
    │   ├── pacman-vm.txt
    │   ├── pacman-desktop.txt
    │   ├── pacman-laptop.txt
    │   └── aur-optional.txt
    ├── profiles/
    │   ├── vm.lua
    │   ├── desktop.lua
    │   └── laptop.lua
    ├── themes/
    │   ├── catppuccin.json
    │   ├── everforest.json
    │   ├── gruvbox-material.json
    │   ├── horizon.json
    │   ├── industrial.json
    │   ├── kanagawa.json
    │   ├── nord.json
    │   ├── oled.json
    │   ├── rose-pine.json
    │   └── tokyo-night.json
    ├── scripts/
    │   ├── apply-theme.sh
    │   └── start-shell.sh
    └── dotfiles/
        ├── hypr/.config/hypr/
        │   └── hyprland.lua
        ├── foot/.config/foot/
        │   └── foot.ini
        ├── gtk/.config/gtk-4.0/
        │   ├── gtk.css
        │   └── settings.ini
        └── quickshell/.config/quickshell/
            ├── shell.qml
            ├── config/
            │   ├── Config.qml
            │   └── Theme.qml
            ├── core/
            │   ├── DateUtils.qml
            │   ├── IpcRouter.qml
            │   └── ShellState.qml
            ├── components/
            │   ├── IconButton.qml
            │   ├── IslandSurface.qml
            │   ├── PillSlider.qml
            │   ├── SearchInput.qml
            │   ├── ToggleTile.qml
            │   └── WifiArcIcon.qml
            ├── services/
            │   ├── AudioService.qml
            │   ├── BluetoothService.qml
            │   ├── ClockService.qml
            │   ├── DisplayService.qml
            │   ├── DockerService.qml
            │   ├── LauncherService.qml
            │   ├── MediaService.qml
            │   ├── NetworkService.qml
            │   ├── NotificationService.qml
            │   ├── PowerProfileAdapter.qml
            │   ├── SysMonService.qml
            │   ├── SystemInfo.qml
            │   └── ThemeWallpaperService.qml
            └── modules/
                ├── island/
                │   ├── ClockWeekView.qml
                │   ├── IdlePill.qml
                │   ├── IslandWindow.qml
                │   ├── LeftSatellite.qml
                │   ├── RightSatellite.qml
                │   └── ScreenFilterOverlay.qml
                ├── calendar/CalendarPopup.qml
                ├── controlcenter/
                │   ├── BluetoothSubmenu.qml
                │   ├── ControlCenterCatalog.js
                │   ├── ControlCenterPopup.qml
                │   ├── ControlCenterSubmenuCard.qml
                │   ├── DisplaySubmenu.qml
                │   ├── NotificationList.qml
                │   ├── SoundSubmenu.qml
                │   └── WifiSubmenu.qml
                ├── launcher/LauncherView.qml
                ├── lockscreen/LockScreen.qml
                ├── media/MediaPopup.qml
                ├── notifications/NotificationToastView.qml
                ├── osd/OsdView.qml
                ├── polkit/PolkitView.qml (`420px × desiredHeight`, `#000000`, `border.width: 0`, `radius: Config.islandExpandedRadius`)
                ├── powermenu/PowerMenuView.qml
                ├── settings/
                │   ├── SettingsWindow.qml
                │   ├── components/
                │   │   ├── SettingsActionRow.qml
                │   │   ├── SettingsChoiceRow.qml
                │   │   ├── SettingsGroup.qml
                │   │   ├── SettingsHeroCard.qml
                │   │   ├── SettingsSliderRow.qml
                │   │   ├── SettingsToggleRow.qml
                │   │   └── qmldir
                │   └── pages/
                │       ├── AppearancePage.qml
                │       ├── BarIslandPage.qml
                │       ├── ClockDatePage.qml
                │       ├── ControlCenterPage.qml
                │       ├── LauncherPage.qml
                │       ├── LockScreenPage.qml
                │       ├── MotionPage.qml
                │       ├── NotificationsPage.qml
                │       └── SystemPage.qml
                └── switchers/
                    ├── ThemePickerView.qml
                    ├── WallpaperBackground.qml
                    └── WallpaperPickerView.qml

---

## 6. Estado de Módulos, APIs de Quickshell 0.3.2 y Hoja de Ruta Restante

### Relevamiento de APIs nativas en `quickshell 0.3.2` (`/usr/lib/qt6/qml/Quickshell/`)
- Disponibles y en uso directo: `Quickshell.Services.Pipewire`, `Quickshell.Services.Mpris`, `Quickshell.Bluetooth`, `Quickshell.Services.Notifications`, `Quickshell.Services.UPower`, `Quickshell.Services.Pam`, `Quickshell.Services.Polkit`, `Quickshell.Hyprland`, `Quickshell.Wayland` (`WlSessionLock`, `_WlrLayerShell`), `Quickshell.Io` (`FileView`, `Process`, `IpcHandler`), `Quickshell.Widgets`.
- Disponibles en 0.3.2 con alternativa actual: `Quickshell.Networking` existe, aunque `NetworkService.qml` usa `Process` sobre `nmcli` (probado y estable). `PolkitView.qml` usa `Quickshell.Services.Polkit` (`PolkitAgent`), manteniendo `hyprpolkitagent` en `pacman-base.txt` como fallback opcional si no se registra el agente en QML.

### Checklist por Módulos (0 al 9)
- [x] **Módulo 0 — Núcleo Reactivo (`Config`, `Theme`, `DateUtils`, `ClockService`, `ShellState`, `IpcRouter`, `components/`).** (`Theme.fontFamily` / `Theme.fonts.ui` prioriza `"Inter"` si está instalada y cae de forma explícita a `"Adwaita Sans"` —paquete `adwaita-fonts` incluido en `packages/pacman-base.txt`— o `"Liberation Sans"`, evitando que `gsfonts`/`69-urw-fallback-generics.conf` resuelva `sans-serif` a `Nimbus Sans` y provoque cursivas accidentales en pesos `Medium`/`DemiBold`. `DateUtils.qml` centraliza el formateo bilingüe `"es"`/`"en"` independiente del locale del sistema y `services/ClockService.qml` mantiene un único `Timer` compartido sincronizado al cambio exacto de minuto cuando `clockShowSeconds === false` —0.00% CPU en reposo— o cada 1000 ms cuando `clockShowSeconds === true`).
- [x] **Módulo 1 — Dynamic Island Shell (`IslandWindow`, `IdlePill`, `ClockWeekView`, `LeftSatellite`, `RightSatellite`) con estética OLED y hover swell/drop.** (`ShellState.gameModeActive` expone el estado de `Config.gameMode`; `IdlePill` consume `Services.ClockService.pillText` con tamaño `Config.clockFontSize` [11–16 px] y peso `Config.clockFontWeight` sin `letterSpacing`, y `IslandWindow` calcula el ancho colapsado efectivo como `Math.max(Config.islandCollapsedWidth, Math.ceil(clockImplicitWidth) + 24)` tanto en modo normal como en la barra de Modo Juego desplazando los satélites suavemente sin recortes ni solapamientos; clic izquierdo abre `"clockWeek"` o directo `"calendar"` según `Config.clockClickAction`; `ClockWeekView` muestra la semana ordenada desde `Config.calendarFirstDay`, oculta opcionalmente el reloj grande ajustando la altura `112 ↔ 72` vía `Config.clockWeekShowBigClock`, respeta `Config.calendarLocale`, `Config.calendarHighlightWeekends` y `Config.calendarShowAdjacentDays`; `LeftSatellite` y `RightSatellite` usan exactamente la misma altura efectiva circular `effectiveHeight = Math.round(Config.islandHeight * uiScale)` (`radius: satSize / 2.0` con `real cornerRadius` y `antialiasing: true` en `IslandSurface.qml`, `clip: false` en reposo y `+8px` de margen en `clusterHitRegion`), escalando en `RightSatellite` el radio (`0.36 × visualDiam` con margen `>= 2px`), trazo (`Math.max(1.5, 0.065 × visualDiam)`) e ícono Wi-Fi (`0.36 × visualDiam`) de forma nativa proporcional; `LeftSatellite` colapsado pre-renderiza la carátula circular a `~82%` del diámetro en `vinylCanvas` (`visualDiam + 8`, `Image` auxiliar oculto `cache: false`, `ctx.clip()` + borde anular suave `#000000` + punto central `Math.max(2.5, satDim * 0.11)`, rotando todo el `Canvas` vía `RotationAnimation` de `13s` con `0.00%` CPU en pausa), con fallback suave a `"󰎈"` cuando no hay pista/carátula o falla la carga; en Modo Juego `Config.gameMode`, un `Rectangle` dedicado de barra superior `gameTopBar` `#000000` de `26px` a todo lo ancho (`z: 1`, `exclusiveZone: 26`) se desliza suavemente desde arriba (`y: -26 ↔ 0`, `opacity: 0 ↔ 1`, `380ms BezierSpline/OutQuint`) detrás de las 3 islas, manteniendo los 3 elementos (`LeftSatellite`, reloj centrado y `RightSatellite`, escalados a `0.72` / `0.75` con hover `Theme.colors.surface` `radius: 11`) agrupados juntos en el centro; al abrir cualquier elemento o cambiar directamente entre módulos, solo la isla activa se desprende hacia abajo (`y: 0 → 34`, `scale: 0.72 → 1.0`, `radius: 26`) mientras los demás elementos quedan estables arriba en la barra negra, usando doble `Region` en la máscara de `PanelWindow` para preservar clics externos en el `scrim`).
- [x] **Módulo 2 — Servicios del Sistema:** implementados `AudioService`, `MediaService`, `NetworkService`, `BluetoothService`, `DisplayService` (con `hyprctl eval` en 0.57.2, cascada de brillo en 3 niveles `brightnessctl` [5%–100%, `-c backlight`] → `ddcutil` [`--bus <N>`, debounce `300ms`] → `hyprsunset gamma` [20%–100%, debounce `80ms`] y Luz Nocturna vía `hyprsunset` `2500–6000 K` persistida en `~/.cache/quickshell/display-state.json` preservando `gamma` al apagar; sobre `Virtual-1`/`vmwgfx`, donde `aquamarine` reporta `no ctm prop support` por ausencia de propiedad DRM `CTM`, `ScreenFilterOverlay.qml` aplica el respaldo visual click-through `WlrLayer.Overlay` sin shaders manteniendo el estado sincronizado), `NotificationService`, `SystemInfo`, `PowerProfileAdapter`, `ThemeWallpaperService`, `MotionService` (sincronización reactiva con Hyprland vía `hyprctl eval` en Lua o `hyprctl --batch` en `.conf` con debounce `120ms`, respetando `hyprAnimationsEnabled`, `hyprAnimPreset`, `hyprWindowStyle` [`"popin"` | `"slide"` | `"none"`], `hyprWorkspaceStyle` y desactivación automática en Modo Juego vía `motionDisableHyprInGameMode`), `SystemService` (información del equipo bajo demanda sin polling en reposo + `wl-copy`, sincronización en vivo de entrada Hyprland y atajos dinámicos vía `hyprctl eval`/`--batch`, exportación/importación validada de `settings.json`, `powerprofilesctl` opcional y mantenimiento: recargar Hyprland, reiniciar Quickshell y limpiar caché).
  - [ ] **Pendiente Módulo 2:** probar en hardware real `laptop` (`brightnessctl`, `powerprofilesctl`, `BluetoothService`) y `desktop` (`ddcutil` y CTM nativo de `hyprsunset`). *(Validado en VM `Virtual-1`: `hyprsunset 0.4.0`, persistencia en `~/.cache/quickshell/display-state.json`, límite `20%–100%` y preservación de brillo al apagar Luz Nocturna).*
- [x] **Módulo 3 — Popups Contextuales (`MediaPopup`, `CalendarPopup`) y `MediaService`:** reproductor OLED con morphing desde `LeftSatellite` (`396×206` en `LeftSatellite` e `IslandWindow`, marco `#000000` sin tarjeta gris interna cuando no hay carátula/reproducción; con carátula activa renderiza fondo ambiental difuminado por software `sourceSize: 24x24` + velo `#0B0E0E` recortado en 4 esquinas por `Canvas`), `MediaPopup` (`keepLoaded: enabled || visible`, `cache: false` y limpieza de `source` + `Canvas.unloadImage()` al cerrar o sin reproductor activo), carátula frontal `116×116` centrada verticalmente mediante `Image` oculto (`coverSource`, `sourceSize: 160×160`, `asynchronous`, `cache: false`) dibujado en `Canvas` con `ctx.clearRect`, path `radius: 12`, `ctx.clip()` y recorte centrado (`PreserveAspectCrop`) para mantener esquinas transparentes sobre el fondo difuminado sin puntas negras bajo `QT_QUICK_BACKEND=software`, columna derecha `spacing: 6` con metadatos (`spacing: 2`, `Theme.fonts.ui`, `font.italic: false`) + selector de reproductor `cyclePlayer()`, barra seek `4px` / indicador `En vivo`, controles `Anterior`/`Play-Pausa` (`38×38`)/`Siguiente` con margen inferior limpio, detección y priorización MPRIS de `Spotify` y `YouTube` en navegador limpiando `" - YouTube"`, sincronización real de `position` contra D-Bus (`busctl --user get-property ... Position`) al abrir `"media"`, en `_posTimer` cada 1s y con refresco diferido `150ms`/`450ms` tras `previous()`/`next()`/`togglePlayPause()`/`seek()` para evitar desfasaje al reiniciar pistas en Spotify, y estado vacío OLED puro centrado directamente sobre `#000000` cuando `!MediaService.hasActivePlayer` con botón circular `48×48` de Spotify (`Theme.colors.accent`, lanzamiento desacoplado nativo/Flatpak/`xdg-open`) + `TapHandler` de clic derecho. `CalendarPopup` (`294×322` en `IslandWindow`) usa un bloque centrado de `262px` con margen simétrico de `16px`, navegación de mes consistente con chevrones `"󰅁"` / `"󰅂"` (`Theme.iconFontFamily`, `15px`), cabeceras fijas de `34×24` y grilla fija de 42 celdas `34×34` (`columnSpacing: 4`, `rowSpacing: 4`) con el círculo de día actual `30×30` (`radius: 15`) centrado sin alterar el alineamiento, respetando en vivo `Config.calendarFirstDay` (`1` Lunes / `0` Domingo), `Config.calendarLocale` (`"es"` / `"en"`), `Config.calendarHighlightWeekends` (sábados y domingos) y `Config.calendarShowAdjacentDays` (ocultando el texto de días fuera del mes sin romper la grilla cuadrada).
- [x] **Módulo 4 — Control Center y Submenús (`ControlCenterCatalog.js`, `ControlCenterPopup`, `ControlCenterSubmenuCard`, `WifiSubmenu`, `BluetoothSubmenu`, `SoundSubmenu`, `DisplaySubmenu`, `NotificationList`, `DockerService`, `SysMonService`):** vista principal OLED dinámica con morphing rápido desde `RightSatellite` (`260ms`/`220ms` sin `Behavior` encadenados, 15 submódulos persistentes reutilizados mediante layout JS `_relayoutModules()` sin `Repeater`/`Loader` anidados en cada apertura, renderizados a escala nativa `1:1` usando `uiScale` + `antialiasing: true` en todos los círculos/píldoras/`PillSlider` para evitar bordes poligonales bajo `QT_QUICK_BACKEND=software`, alto exacto `desiredHeight` calculado desde el frame 0 sin salto desde tamaño base y refresco asíncrono escalonado post-apertura `openRefreshTimer`/`displayRefreshTimer`), empaquetando filas (`packRows` con `maxUnits = 5`) desde `Config.ccNormalModules` y `Config.ccGameModeModules` (cuando `Config.ccSeparateGameMode` está activo) con soporte para los 15 submódulos reales: píldoras `span: 2` (`wifi`, `bluetooth`, `dnd`, `gameMode`), botones rápidos `span: 1` (`docker` vía `DockerService.qml` con secuencia en 2 pasos `systemctl --no-ask-password` → fallback `pkexec systemctl` con argumentos separados y verificación inmediata `systemctl is-active --quiet docker.service`, 4 estados visuales, tooltip dinámico y cero polling en reposo más regla polkit opcional `/etc/polkit-1/rules.d/50-docker-quickshell.rules` con `chmod 0644` en `install.sh`, `lock`, `nightLight`, `settings`, `power`, `screenshot` vía `hyprshot -m region/output --clipboard-only` tras esperar 250 ms al cierre) y bloques `span: 5` (`audio`, `display`, `media` con carátula redondeada `Canvas` `cache: false` descargada al cerrar, `sysmon` vía `SysMonService.qml` leyendo `/proc/stat` + `/proc/meminfo` cada 1500 ms solo con el panel abierto, `notifications`); **bloque completo de submenús OLED en card paralela simultánea (`ControlCenterSubmenuCard.qml`)** (`WifiSubmenu`, `BluetoothSubmenu`, `SoundSubmenu` y `DisplaySubmenu` en español desplegados en una segunda card OLED hacia la derecha o hacia abajo según `Config.ccSubmenuPlacement` con deslizamiento adaptativo del clúster y fallback automático por espacio en pantalla, `rightSubCardHitRegion` en `IslandWindow.qml` y toggle/resaltado en la card principal, `DisplayService` sobre `hyprctl monitors -j` + `hyprctl eval 'hl.monitor(...)'`, brillo por monitor con cascada `brightnessctl` → `ddcutil` → `hyprsunset gamma` sincronizado entre Control Center y `DisplaySubmenu`, selector inline de `availableModes`, escala `1.0×..2.0×` y `Luz Nocturna` con `hyprsunset` `2500–6000 K` sincronizada), `TapHandler` de clic derecho en ambas cards y `SystemInfo.applyGameModeHypr` actualizado a `hyprctl eval`.
  - [ ] **Pendiente Módulo 4:** probar `WifiSubmenu`, `BluetoothSubmenu` y brillo/Night Light de `DisplaySubmenu` con hardware real en laptop/desktop, y `SoundSubmenu` con múltiples streams de audio.
- [x] **Módulo 5 — Vistas Morphing (`LauncherView`, `PowerMenuView`, `OsdView`, `NotificationToastView`, `PolkitView`):**
  - [x] **Módulo 5.1 (`LauncherView` + `LauncherService`):** launcher OLED (`#000000`, `radius: 26`, `border.width: 0`, `Config.launcherWidth: 440` [`380–580`], `Config.launcherMaxVisible: 6` [`4–9`], `Config.launcherIconSize: 26` [`20–36`], altura dinámica de fila según `Config.launcherShowDescriptions` / `launcherShowIcons`) con morphing desde la isla central manteniendo visibles ambos satélites y desprendido limpio en Modo Juego, barra `Buscar...`, divisor `#1F1E1C`, fila seleccionada `#21201E` + barra vertical `#4FD1A5`, ícono con `IconImage` (`asynchronous: true`, `backer.cache: false`, `sourceSize` acotado) + descripción opcional, historial persistido en `~/.local/share/quickshell/launcher-usage.json` (`{ "<appId>": { "count": N, "lastUsed": <epochMs> } }`, escritura atómica solo al lanzar o al ejecutar `clearUsageHistory()`, 0% CPU en reposo), ordenamiento reactivo por `Config.launcherSortMode` (`"frecency"` / `"recent"` / `"alpha"`), búsqueda normal/difusa (`Config.launcherFuzzySearch`), inclusión opcional de `genericName`/`comment`/`keywords` (`Config.launcherSearchDescriptions`), priorización de coincidencia en nombre (`Config.launcherPrioritizeNameMatch`), apps `Terminal=true` filtradas por `Config.launcherShowTerminalApps` y ejecutadas vía `foot -e <cmd>` sin códigos de campo `%u/%U/%f/%F`, `reloadApps()`, navegación `Up`/`Down`/`Ctrl+P`/`Ctrl+N`/`Enter`/`Esc`/clic derecho y `SUPER + R` vía `qs ipc call island toggleLauncher` respetando `Config.launcherClearOnClose`.
  - [x] **Módulo 5.2 (`PowerMenuView`):** menú de energía OLED minimalista (`392×160`, `#000000` sin borde exterior, `radius: 26`, satélites visibles arriba, desprendido bajo la barra de `26px` en Modo Juego, foco `Exclusive`, fade `220ms OutCubic`) con bloque superior de uptime (`Activo ...`, `Theme.fonts.ui` `12px` `Theme.fgMuted`, leído desde `/proc/uptime` vía `Process` + `StdioCollector` únicamente al abrir, sin timers en reposo), 5 botones circulares `52×52` en fila (`Suspender`/`Cerrar sesión`/`Bloquear`/`Reiniciar`/`Apagar`, ícono `21px` `Theme.fonts.icon`; normal `Theme.surface` + `Theme.fg`, seleccionado/activo con tinte `Qt.rgba(..., 0.18)` + color de acción en `Theme.accent` para `Suspender`/`Bloquear` y `Theme.urgent` para `Cerrar sesión`/`Reiniciar`/`Apagar`), etiqueta inferior de altura fija (`20px`, `13px Font.DemiBold`) con el nombre de la acción o `"Mantené presionado para ..."` al mantener, y confirmación obligatoria hold-to-execute (`1000ms` lineal, retroceso `200ms OutCubic`, guard `actionTriggered`, soporte de mouse + `Left`/`Right`/`Enter`/`Space` filtrando `isAutoRepeat`, y `Esc`/clic derecho para cancelar y cerrar a `"idle"`) mediante anillo radial `Canvas` 2D (`64×64`, trazo `3px` separado `3px` del círculo, `visible: holdProgress > 0`, 100% compatible con `QT_QUICK_BACKEND=software` sin shaders ni `MultiEffect`), con ejecución desacoplada (`Quickshell.execDetached`).
  - [x] **Módulo 5.3 (`NotificationToastView` + `NotificationService`):** cápsula OLED pura (`Config.notifToastWidth` [`320–500`, default `380`] × alto dinámico según `Config.notifMaxBodyLines` [`1–4`] y `Config.notifShowProgressBar`, `radius` respetando `Config.islandExpandedRadius`, `#000000`, `border.width: 0`, fade `220ms OutCubic`, `QT_QUICK_BACKEND=software` sin shaders) manteniendo visibles `LeftSatellite` y `RightSatellite` arriba (`Qt.AlignTop`, `spacing: 8`, morphing `420ms BezierSpline`) y sin interrumpir vistas interactivas abiertas; reglas unificadas en `NotificationService.qml` (`dnd` compartida en vivo con `ControlCenterPopup`, `silenced = dnd || (Config.notifAutoDndGameMode && gameModeActive)`, `Config.notifAllowCriticalInDnd`, `Config.notifShowPopups`, timeout app vs `Config.notifTimeoutSec` / `Config.notifOverrideAppTimeout`, `pauseCurrentToast()` / `resumeCurrentToast()` según `Config.notifPauseOnHover`, `sendTestNotification()`, lista de aplicaciones silenciadas persistente (`Config.notifMutedApps`, `Config.notifMutedSkipHistory`, `seenApps`, `isAppMuted()`, `muteApp()`, `unmuteApp()` insensible a mayúsculas/espacios) y atajo rápido de silenciado en las tarjetas de `NotificationList.qml`, historial recortado en vivo a `Config.notifMaxHistory` [`5–50`] cuando `Config.notifSaveHistory` es `true`); layout `RowLayout` (`16px` horizontal, `spacing: 12`) con avatar circular `38×38` opcional (`Config.notifShowIcons`, `#1E1D1B` sin borde: `bitmapProbe` con `sourceSize: Qt.size(48, 48)`, `cache: false`, `asynchronous: true` / `IconImage` / inicial en `Theme.colors.accent` o `Theme.colors.urgent` si es crítica), bloque de texto `Theme.fonts.ui` (`font.italic: false`, `appName`, `summary`, `body` con `Config.notifHidePreview` mostrando `"Contenido oculto"`), barra inferior de `2px` (`Config.notifShowProgressBar`) sincronizada por `NumberAnimation` pausable en hover (0% CPU en reposo), clic izquierdo respetando `Config.notifClickToDismiss`, clic derecho para descartar siempre y estado `"Historial desactivado"` en `NotificationList.qml` cuando `!Config.notifSaveHistory`.
  - [x] **Módulo 5.4 (`PolkitView` + `DockerService`):** diálogo OLED sin bordes (`420 × desiredHeight`, `#000000`, `border.width: 0`, `elevated: false` en `IslandWindow`, `radius: Config.islandExpandedRadius`, padding `24px`, fade `220ms OutCubic`, 100% compatible con `QT_QUICK_BACKEND=software` sin shaders ni `MultiEffect`), 100% localizado al español mediante `localizePolkitMessage()`, `localizePolkitError()` y `localizeInputPrompt()`, cabecera limpia con círculo `40×40` (`Theme.colors.accent` al `16%`, `border.width: 0`, `"󰒃"`), título `"Autenticación requerida"` (`16px Font.DemiBold`) y subtítulo `"Usuario: <identity>"` (`flow.selectedIdentity.displayName` sin prefijo `unix-user:` / `SystemInfo.username`, sin exponer `actionId` técnico crudo), mensaje descriptivo `WordWrap`, campo de contraseña sin borde (`44px`, `radius: 12`, `Theme.colors.surface`, foco inmediato `Exclusive`, `"Contraseña..."`, toggle mostrar/ocultar `"󰈈"`/`"󰈉"`, `Enter`/`Esc`), mensaje de error en `Theme.colors.urgent` ante fallo y botones `Cancelar` / `Autenticar` (`"Verificando..."`) de `36px` (`radius: 18`, `border.width: 0`); `DockerService.qml` ejecuta una secuencia en 2 pasos (`systemctl --no-ask-password` → fallback `pkexec systemctl` con argumentos separados y chequeo inmediato `systemctl is-active --quiet docker.service`) para integrarse con `/etc/polkit-1/rules.d/50-docker-quickshell.rules` o abrir este diálogo si falta la regla.
  - [ ] **Pendiente Módulo 5:** verificar flujo interactivo completo de `PolkitView` con contraseña incorrecta y correcta en sesión interactiva.
- [x] **Módulo 6 — Lock Screen Nativo (`LockScreen.qml` con `WlSessionLock` + `Pam`):** rediseño OLED configurable en vivo desde `LockScreenPage.qml` y compatible con `QT_QUICK_BACKEND=software` (sin `MultiEffect` ni shaders, `0%` CPU y `0 RAM` retenida al desbloquear): soporta 3 modos de fondo (`lockBgMode`: `"blurred"` pre-renderizado atómicamente en `~/.cache/quickshell/lock-wallpaper.jpg` vía `scripts/apply-theme.sh --lock-blur` leyendo `lockBlurRadius` [`2–24`] con `magick -blur 0x<r>` / `ffmpeg gblur=sigma=<r>` / `python3` + regeneración debounced `500ms` en `ThemeWallpaperService.qml`, `"wallpaper"` original y `"oled"` negro puro `#000000`) + velo configurable `lockDimOpacity` (`0.0–0.80`); reloj y fecha configurables (`lockShowClock`, `lockClockSize` [`56–120`], `lockShowDate`, `lockShowSeconds` con `Timer` `1000ms` activo solo al bloquear, `lockClockPosition`: `"top"` | `"center"`, formatos de `ClockService`/`DateUtils`); autenticación fluida con `lockShowGreeting` + `lockCustomGreeting`, `lockInputWidth` [`220–360`], `lockShowSubmitButton`, `lockHideInputUntilTyping` (foco persistente en `pwInput` sin perder la primera tecla y ocultado tras `8s` vacío), aviso `lockShowCapsLock` (`/sys/class/leds/*::capslock/brightness` + `Qt.Key_CapsLock` sin polling continuo), `lockClearOnFail` + shake horizontal, período de gracia `lockGraceSeconds` (`0–15s`, desbloqueo sin PAM al mover mouse o presionar tecla) y widgets OLED discretos (`lockShowStatus` red/batería, `lockShowKeyboardLayout` vía `hyprctl devices -j` + evento `activelayout`, `lockShowMedia` mini reproductor sin caché de imágenes y `lockShowPowerButtons` suspender/reiniciar/apagar con confirmación radial `Canvas` de `900ms`).
  - [ ] **Pendiente Módulo 6:** probar desbloqueo real (`Super + L` / candado / IPC) en sesión interactiva con contraseña incorrecta y contraseña real, más un wallpaper presente en `~/Pictures/Wallpapers/`.
- [x] **Módulo 7 — Switchers Visuales (`themes/*.json`, `apply-theme.sh`, `ThemePickerView`, `WallpaperPickerView`):**
  - [x] **Módulo 7.1 y 7.2 (`themes/*.json`, `apply-theme.sh`, `ThemePickerView`):** 10 presets curados (`oled`, `gruvbox-material`, `catppuccin`, `everforest`, `horizon`, `industrial`, `kanagawa`, `tokyo-night`, `rose-pine`, `nord`) + hook `material-you`; `apply-theme.sh` atómico (`colors.json`, `foot-colors.ini` incluido en `foot.ini` manteniendo siempre `background=000000` OLED y `alpha=0.92` en todos los temas mientras actualiza `foreground`, `cursor`, `selection-*` y paleta ANSI de 16 colores, sin modificar `border_size` ni `col.*_border` en Hyprland); `Theme.qml` preserva `#000000` exterior (`Theme.bg`) y actualiza todos los tokens internos en vivo (`surface`, `surfaceHover`, `cardNested`, `trackBg`, `navButtonBg`, `border`, `fg`, `fgMuted`, `weekdayMuted`, `dayOutOfMonth`, `accent`, `accentFg`, `success`, `warning`, `urgent`) consumidos reactivamente por todas las vistas (`IslandWindow`, `IdlePill`, `ClockWeekView`, `CalendarPopup`, `LeftSatellite`, `RightSatellite` con `Connections` sobre `Theme` para repintar su `Canvas` al instante, `ControlCenterPopup`, submenús, `NotificationList`, `MediaPopup`, `LauncherView`, `PowerMenuView`, `NotificationToastView`, `LockScreen`, `ThemePickerView`, `WallpaperPickerView` y `components/*`); carrusel OLED (`Math.min(780, width - 140) × 224`, `radius: 26`, buscador `Buscar temas...`, contador `N/M`, tarjetas `166×102` con `cardBg` + 6 círculos `13×13` + punto activo, `scale: 1.06/0.94`, `Left`/`Right`/`Tab`/`Shift+Tab`/rueda/`Enter`/`Esc`/clic derecho, `SUPER + T` y restauración al inicio en `hyprland.lua`).
  - [x] **Módulo 7.3 (`WallpaperPickerView` + `WallpaperBackground`):** carga/descarga diferida en `IslandWindow.qml` vía `Loader` (`active` durante apertura, fade-out y colapso con `wallpaperUnloadTimer` de `380 ms` antes de destruir la vista, sus `Canvas` y foco inmediato preservado con `Super + W`); carrusel horizontal OLED (`Math.min(780, width - 140) × 224`, `radius: 26`, `#000000` sin borde, satélites visibles si caben), miniaturas `156×96` con `sourceSize: 280×175`, `cache: false`, `asynchronous: true`, `smooth: true` y URL segura `fileUrl()` (`encodeURI` + `Qt.resolvedUrl` para espacios/`#`/`?` en `.png`/`.jpg`/`.jpeg`/`.webp`), recorte redondeado por `Canvas` de 4 esquinas exteriores `#000000` (`arcTo` sin `evenodd`, compatible con Qt6 `Context2D` en `QT_QUICK_BACKEND=software`), gradientes laterales `#000000`, `scale: 1.06/0.94`, punto indicador en el fondo activo, navegación `Left`/`Right`/`H`/`L`/rueda/`Enter`/`Esc`/clic derecho, `ThemeWallpaperService` + `apply-theme.sh` compatible con `hyprpaper 0.8.5` (espera de `.hyprpaper.sock` en `$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.hyprpaper.sock` sin `listactive`/`listloaded` inexistentes en 0.8.5, aplicación por cada monitor activo vía `hyprctl hyprpaper wallpaper "<mon>,<ruta>"` / `",<ruta>"` segura ante espacios, limpieza de socket huérfano y persistencia en `~/.config/hypr/hyprpaper.conf` con bloque `wallpaper { monitor = ... path = ... fit_mode = cover }` + `splash = false`), persistencia en `~/.cache/quickshell/current-wallpaper` y restauración/autostart en `hyprland.lua` (`SUPER + W`). *(Nota VMware: `hyprpaper 0.8.5` vía `hyprtoolkit`/`aquamarine` falla en SVGA3D con `wl_surface#23.attach: invalid arguments` al asignar formato dmabuf `AB4H`; cuando `QT_QUICK_BACKEND=software` o `hyprpaper` cae, `ThemeWallpaperService.fallbackWallpaperActive` activa `WallpaperBackground.qml` en `WlrLayer.Background` vía `wl_shm` para mostrar el fondo en vivo sobre `Virtual-1` con `cache: false`, `asynchronous: true` y `sourceSize` acotado a la resolución del monitor escalada por `devicePixelRatio`, quedando desactivado en hardware real `laptop`/`desktop` donde `hyprpaper` corre nativo).*
  - [ ] **Pendiente Módulo 7:** probar cambio visual de wallpaper en hardware real con `hyprpaper 0.8.5`.
- [x] **Módulo 8 — Panel de Configuraciones OLED (`modules/settings/`):** arquitectura maestro-detalle en dos columnas (`FloatingWindow` `920×640`, `radius: 18`, fondo `#000000`, `border.width: 0`, regla `float + center` en `hyprland.lua`) instanciada mediante `LazyLoader` en `shell.qml` (`active: Core.ShellState.settingsOpen`, `0 RAM` y `0% CPU` al permanecer cerrado; `ShellState.openSettings()` cierra cualquier popup activo de la isla). `Theme.qml` expone `Theme.colors.*` como `QtObject` de colores reactivos (`bg`, `surface`, `surfaceAlt`, `surfaceHover`, `border`, `fg`, `fgMuted`, `accent`, `accentFg`, `success`, `warning`, `urgent`) consumidos en el sidebar fijo `220px` (buscador `"Buscar ajustes..."` con `Ctrl+F`/`Esc` y filtrado por categorías/etiquetas, 9 categorías en español con círculo `26×26`), divisor vertical `1px` `Qt.rgba(fg, 0.08)`, barra superior `44px` con historial real `←`/`→` y botón cerrar, área derecha `Flickable` + `Loader` de página única con fade `140ms`, biblioteca reutilizable (`SettingsHeroCard`, `SettingsGroup` con divisores automáticos `1px`, `SettingsToggleRow`, `SettingsSliderRow`, `SettingsChoiceRow`, `SettingsActionRow`) y 9 páginas (`BarIslandPage.qml` conectada en vivo a `config/Config.qml` con 15 propiedades persistentes en `~/.config/quickshell/settings.json`: `notchMode`, `islandScale` [`0.85–1.20`], `islandHeight` [`28–44`], `islandCollapsedWidth` [`76–140`], `islandTopGap` [`0–24`], `islandSatelliteGap` [`2–24`], `islandCollapsedRadius` [`6–22`], `islandExpandedRadius` [`14–34`], `showLeftSatellite`, `showVinylCover`, `showRightSatellite`, `gameModeBarHeight` [`22–36`], `gameModeClusterGap` [`2–20`], `gameModeIconScale` [`0.60–0.95`], `gameModePopupGap` [`4–20`] y `resetBarIslandDefaults()`; `ClockDatePage.qml` conectada en vivo con 13 propiedades persistentes: `clockUse24h`, `clockShowAmPm`, `clockShowSeconds`, `clockLeadingZero`, `clockPillDateMode`, `clockFontSize` [`11–16`], `clockFontWeight`, `clockClickAction`, `calendarFirstDay`, `calendarLocale`, `calendarHighlightWeekends`, `calendarShowAdjacentDays`, `clockWeekShowBigClock` y `resetClockDateDefaults()`, reflejadas al instante en `ClockService.qml`, `DateUtils.qml`, `IdlePill.qml`, `IslandWindow.qml`, `ShellState.qml`, `ClockWeekView.qml`, `CalendarPopup.qml` y `LockScreen.qml`; `LauncherPage.qml` conectada en vivo con 11 propiedades persistentes: `launcherSortMode`, `launcherPrioritizeNameMatch`, `launcherFuzzySearch`, `launcherSearchDescriptions`, `launcherShowTerminalApps`, `launcherClearOnClose`, `launcherWidth` [`380–580`], `launcherMaxVisible` [`4–9`], `launcherShowIcons`, `launcherIconSize` [`20–36`], `launcherShowDescriptions` y `resetLauncherDefaults()`, conectadas a `LauncherService.qml` + `~/.local/share/quickshell/launcher-usage.json`, `LauncherView.qml` e `IslandWindow.qml`; `NotificationsPage.qml` conectada en vivo con 16 propiedades persistentes: `notifAutoDndGameMode`, `notifAllowCriticalInDnd`, `notifPauseOnHover`, `notifClickToDismiss`, `notifShowPopups`, `notifTimeoutSec` [`2–15`], `notifOverrideAppTimeout`, `notifToastWidth` [`320–500`], `notifMaxBodyLines` [`1–4`], `notifShowIcons`, `notifHidePreview`, `notifShowProgressBar`, `notifMutedApps`, `notifMutedSkipHistory`, `notifSaveHistory`, `notifMaxHistory` [`5–50`] y `resetNotificationsDefaults()` (preservando `notifMutedApps`), conectadas a `NotificationService.qml`, `NotificationToastView.qml`, `IslandWindow.qml`, `ControlCenterPopup.qml` y `NotificationList.qml`; `ControlCenterPage.qml` con constructor visual drag-and-drop (`MouseArea` + fantasma `z: 999` compatible con `QT_QUICK_BACKEND=software`, sin `Drag.Automatic`) para Modo Normal y Modo Juego sobre el catálogo de 15 submódulos (`ControlCenterCatalog.js`), conectado en vivo a 10 propiedades persistentes con validación segura en carga (`ccSeparateGameMode`, `ccNormalModules`, `ccGameModeModules`, `ccWidth` [`350–460`], `ccModuleSpacing` [`6–16`], `ccCompactInGameMode`, `ccShowSliderPercent`, `ccAutoCloseOnAction`, `ccResetSubmenuOnClose`, `ccSubmenuPlacement` [`"right"` | `"bottom"`], `resetControlCenterLayout()`, `resetControlCenterDefaults()`), reflejadas en `ControlCenterPopup.qml`, `ControlCenterSubmenuCard.qml`, `RightSatellite.qml`, `IslandWindow.qml`, `DockerService.qml` y `SysMonService.qml`, e indexadas en `SettingsWindow.qml` —más alias de compatibilidad `collapsedWidth`/`collapsedHeight`/`edgeGap`/`cornerRadius`/`expandedRadius`/`alwaysShowMediaPill`/`launcherVisibleRows`— bajo `QT_QUICK_BACKEND=software` sin shaders ni `MultiEffect`; `LockScreenPage.qml` conectada en vivo a `config/Config.qml` con 20 propiedades persistentes (`lockBgMode`, `lockBlurRadius`, `lockDimOpacity`, `lockShowClock`, `lockClockSize`, `lockShowDate`, `lockShowSeconds`, `lockClockPosition`, `lockShowGreeting`, `lockCustomGreeting`, `lockInputWidth`, `lockShowSubmitButton`, `lockHideInputUntilTyping`, `lockShowCapsLock`, `lockClearOnFail`, `lockGraceSeconds`, `lockShowStatus`, `lockShowKeyboardLayout`, `lockShowMedia`, `lockShowPowerButtons` y `resetLockScreenDefaults()`), regeneración debounced `500ms` en `ThemeWallpaperService.qml` + `scripts/apply-theme.sh --lock-blur`, botón `"Bloquear ahora"` conectado a `SettingsWindow.lockRequested()` e indexación completa en `SettingsWindow.qml`; `MotionPage.qml` conectada en vivo a `config/Config.qml` con 14 propiedades persistentes (`reducedMotion`, `motionSpeed` [`0.5–2.0`], `motionCurve` [`"smooth"` | `"snappy"` | `"bouncy"` | `"linear"`], `motionIslandHover`, `motionHoverScale` [`1.02–1.10`], `motionVinylSpin`, `motionVinylDurationSec` [`6–24`], `motionPageFade`, `motionPowerHoldMs` [`500–2000`], `hyprAnimationsEnabled`, `hyprAnimPreset` [`"fast"` | `"balanced"` | `"fluid"`], `hyprWindowStyle` [`"popin"` | `"slide"` | `"none"`], `hyprWorkspaceStyle` [`"slide"` | `"fade"` | `"none"`], `motionDisableHyprInGameMode`, `motionReduceShellInGameMode`, helpers `effectiveReducedMotion` / `animDuration()` / `animEasingType()` / `animOvershoot()` y `resetMotionDefaults()`), vista previa interactiva de curva/velocidad (`0%` CPU en reposo), sincronización en vivo con Hyprland vía `MotionService.qml` e integración en `IslandWindow.qml`, `LeftSatellite.qml`, `RightSatellite.qml`, `ControlCenterSubmenuCard.qml`, `PowerMenuView.qml`, `LockScreen.qml` y `SettingsWindow.qml`; `SystemPage.qml` conectada en vivo a `config/Config.qml` y `services/SystemService.qml` con 12 propiedades persistentes (`sysUiLanguage` [`"es"` | `"en"`] consumido reactivamente en tiempo real vía `core/I18n.qml` en todos los menús, diálogos y páginas de Ajustes sin afectar la distribución de teclado, `sysKbLayout`, `sysMouseSensitivity`, `sysMouseAccelProfile`, `sysTouchpadNaturalScroll`, `sysTouchpadTapToClick`, `sysFollowMouse`, `sysTerminalApp`, `sysScreenshotMode`, `sysScreenshotDir`, `sysScreenshotDelaySec`, `sysKeybinds`, además de `importSettingsObject()`, `resetSystemDefaults()`, `resetKeybindDefaults()` y `resetAllDefaults()`), información del equipo bajo demanda + `wl-copy`, editor interactivo de atajos de Hyprland (modo captura + `Esc` + detección de duplicados + restauración individual), integración con `LauncherService.qml` (terminal con fallback a `foot`) y `ControlCenterPopup.qml` (capturas con `mkdir -p`, modo y retraso), exportación/importación con chips de backups `~/quickshell-settings-*.json`, confirmación en 2 pasos de `"Restablecer todos los ajustes"` e indexación en `SettingsWindow.qml`; más 1 página base `"Opciones en preparación"`). Disparadores: `qs ipc call island openSettings`, módulo arrastrable `settings` en `ControlCenterPopup.qml` (sin botón fijo de engranaje en la cabecera) y `SUPER + comma` en `hyprland.lua`; persistencia reactiva auditada en `config/Config.qml` (`~/.config/quickshell/settings.json` con debounce `250ms`).
  - [ ] **Pendiente Módulo 8:** conectar la lógica interna de las 4 páginas restantes contra `Config.*` / servicios y verificar visualmente bajo sesión Hyprland en vivo.
- [x] **Módulo 9 — Integración Repo y Perfiles (`hyprland.lua`, `foot.ini`, `gtk-4.0/`, `packages/`, `profiles/`, `install.sh`, `README.md`):**
  - **Estética de ventanas y terminal (`hyprland.lua`, `foot.ini`, `apply-theme.sh`):** Hyprland configurado con `general.border_size = 0` y colores de borde transparentes (`rgba(00000000)`) manteniendo `decoration.rounding = 12` (`rounding_power = 2`); `foot.ini` + `apply-theme.sh` fijan `background=000000` y `alpha=0.92` en `[colors-dark]` para conservar el negro OLED translúcido en todos los temas.
  - **Integración GTK4/Libadwaita de Nautilus (estética OLED + temas dinámicos):** `packages/pacman-base.txt` incluye `nautilus`, `gvfs`, `adwaita-icon-theme`, `hyprshot`, `playerctl` y `wl-clipboard`. `dotfiles/gtk/.config/gtk-4.0/settings.ini` (`gtk-application-prefer-dark-theme=1`) y `install.sh` (`gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'`) aseguran el esquema oscuro global. `scripts/apply-theme.sh` genera atómicamente (`mktemp` + `mv`) `~/.cache/quickshell/gtk4-colors.css` con base OLED `#000000` (`--window-bg-color`, `--view-bg-color`, `--headerbar-bg-color`, `--headerbar-backdrop-color`), sidebars oscurecidas (`--sidebar-bg-color`, `--secondary-sidebar-bg-color`), tarjetas/popovers/diálogos en `surface`, acentos/textos dinámicos y equivalentes `@define-color`, enlazado en `~/.config/gtk-4.0/gtk4-colors.css`. `dotfiles/gtk/.config/gtk-4.0/gtk.css` importa `@import url("gtk4-colors.css");` (verificado en VM que GTK4 rechaza `file://~` con `Operation not supported` y sí resuelve el import relativo al directorio `~/.config/gtk-4.0/`) y remueve bordes/sombras del `headerbar`.
  - **IPC Modo Juego (`IpcRouter.qml`):** `qs ipc call island toggleGameMode` delega en `Services.SystemInfo.toggleGameMode()`, manteniendo sincronizados `Config.gameMode`, `hyprctl eval` (`animations`, `blur`, `general.border_size = 0` y restauración de `decoration.rounding = 12`), la píldora del Control Center y la transformación continua de la isla en barra OLED superior de `26px` con ambos satélites integrados.
  - **Tabla definitiva de atajos de Hyprland (`dotfiles/hypr/.config/hypr/hyprland.lua`):**

| Categoría | Atajo | Acción |
| :--- | :--- | :--- |
| **Apps / Shell** | `SUPER + Return` | `foot` |
| | `SUPER + E` | `nautilus` |
| | `SUPER + R` | `qs ipc call island toggleLauncher` |
| | `SUPER + W` | `qs ipc call island toggleWallpapers` |
| | `SUPER + T` | `qs ipc call island toggleThemes` |
| | `SUPER + CTRL + G` | `qs ipc call island toggleGameMode` |
| | `SUPER + L` | `qs ipc call island lock` |
| | `SUPER + comma` | `qs ipc call island openSettings` |
| | `SUPER + Escape` | `qs ipc call island togglePower` |
| **Ventanas** | `SUPER + Q` | `hl.dsp.window.close()` (`killactive`) |
| | `SUPER + V` | `hl.dsp.window.float({ action = "toggle" })` |
| | `SUPER + P` | `hl.dsp.window.pseudo()` |
| | `SUPER + J` | `hl.dsp.layout("togglesplit")` |
| **Foco / Swap / Resize** | `SUPER + left/right/up/down` | `hl.dsp.focus({ direction = ... })` |
| | `SUPER + SHIFT + left/right/up/down` | `hl.dsp.window.swap({ direction = ... })` |
| | `SUPER + minus` / `SUPER + plus` | `hl.dsp.window.resize({ x = -100/100, y = 0, relative = true })` |
| | `SUPER + SHIFT + minus` / `plus` | `hl.dsp.window.resize({ x = 0, y = -100/100, relative = true })` |
| **Workspaces** | `SUPER + 1..9`, `SUPER + 0` | `hl.dsp.focus({ workspace = 1..10 })` |
| | `SUPER + SHIFT + 1..9`, `0` | `hl.dsp.window.move({ workspace = 1..10 })` |
| | `SUPER + S` / `SUPER + SHIFT + S` | `toggle_special("magic")` / `move({ workspace = "special:magic" })` |
| **Mouse / Touchpad** | `SUPER + mouse:272` / `273` (`mouse = true`) | `hl.dsp.window.drag()` / `hl.dsp.window.resize()` |
| | `SUPER + mouse_down` / `mouse_up` | `hl.dsp.focus({ workspace = "e+1" / "e-1" })` |
| | Gesto 3 dedos horizontal | `hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })` |
| **Capturas** | `Print` / `SHIFT + Print` | `hyprshot -m output --clipboard-only` / `-m region --clipboard-only` |
| **Multimedia / Brillo** | `XF86AudioRaiseVolume` / `LowerVolume` (`locked`, `repeating`) | `wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+` / `5%-` |
| | `XF86AudioMute` / `XF86AudioMicMute` (`locked`) | `wpctl set-mute @DEFAULT_AUDIO_SINK@` / `SOURCE@ toggle` |
| | `XF86MonBrightnessUp` / `Down` (`locked`, `repeating`) | `qs ipc call island brightnessUp` / `brightnessDown` (fallback `brightnessctl -c backlight`) |
| | `XF86AudioPlay` / `Pause` / `Next` / `Prev` (`locked`) | `playerctl play-pause` / `next` / `previous` |

  - [ ] **Pendiente Módulo 9:** probar en hardware real (`laptop`/`desktop`) y ejecutar prueba destructiva limpia de `./install.sh` desde el snapshot `01-arch-clean` (instalando también `inter-font` e `imagemagick` en línea).

---

## 7. Reglas Operativas de Trabajo
1. **Avanzar de forma incremental y verificable**, validando cada ajuste en la VM antes de pasar al siguiente punto.
2. **Comandos SSH para interactuar con Hyprland y Quickshell:**
   ```bash
   export XDG_RUNTIME_DIR="/run/user/$(id -u)"
   export WAYLAND_DISPLAY="$(ls -1 "$XDG_RUNTIME_DIR"/wayland-* | head -n 1 | xargs -r basename)"
   export HYPRLAND_INSTANCE_SIGNATURE="$(ls -1 "$XDG_RUNTIME_DIR/hypr" | head -n 1)"
   ```
   Para relanzar Quickshell persistente dentro de la sesión:
   `./scripts/start-shell.sh --restart`
3. **Validaciones obligatorias antes de cada commit:**
   - `bash -n install.sh scripts/*.sh` si se tocaron scripts.
   - `jq empty themes/*.json` si se tocaron temas.
   - `hyprctl configerrors` vacío si se tocó `hyprland.lua` o `profiles/*.lua`.
   - `qs log` sin errores ni warnings de QML/bindings tras recargar `qs`.
   - Commits limpios y atómicos con formato convencional (`feat(...)`, `fix(...)`, `style(...)`, `polish(...)`, `docs(...)`).
