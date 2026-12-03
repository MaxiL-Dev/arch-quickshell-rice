# Contexto del Proyecto: Arch Linux + Hyprland (Lua) + Quickshell Dynamic Island Rice

## 1. Objetivo General y Perfiles de Hardware
Desarrollar un rice completo, modular y reproducible en Arch Linux basado en **Hyprland (>= 0.57 con configuración en Lua)** y **Quickshell (Qt6 / QML)** con interfaz estilo **Dynamic Island** (estética OLED minimalista negro puro `#000000`), desplegado de forma idempotente mediante **GNU Stow** (`--no-folding`) y `./install.sh` con soporte para tres perfiles de hardware:
- `vm`: VM en VMware Workstation Pro (entorno de desarrollo y testing).
- `desktop`: PC de escritorio principal (aceleración GPU completa, VRR, sin batería, soporte opcional `ddcutil`).
- `laptop`: notebook (detección automática de batería vía `UPower`, `brightnessctl`, touchpad, `power-profiles-daemon` y Bluetooth).

---

## 2. Entorno Actual de la VM
- **Host:** Windows corriendo **VMware Workstation Pro** (UEFI, red NAT, aceleración 3D SVGA3D activada).
- **Usuario / IP / Repo:** `mazi@mazi` | IP `192.168.174.128` | Repo en `~/arch-quickshell-rice`.
- **Snapshots existentes en VMware:**
  - `01-arch-clean`: Arch minimal + PipeWire + NetworkManager + SSH + `git` + `base-devel` (base para prueba destructiva de `./install.sh`).
  - `02-hypr-base`: base con Hyprland funcionando.
- **Autostart de sesión:** `~/.bash_profile` inicia `Hyprland` automáticamente en `tty1`.
- **Stack instalado:**
  - `hyprland 0.57.2-2`, `quickshell 0.3.2-1`, `qt6-* 6.12.1-1` (`qt6-declarative`, `qt6-svg`, `qt6-imageformats`, `qt6-5compat`)
  - `pipewire 1.6.12`, `wireplumber 0.5.19`, `upower 1.91.5`, `networkmanager 1.58.1`
  - `open-vm-tools 13.1.10`, `mesa 26.3.1`
  - `foot 1.28.0`, `stow 2.4.1`, `jq`, `curl`, `libnotify`, `playerctl`, `hyprsunset`, `hyprpaper`, `hyprpolkitagent`, `wl-clipboard`
  - Fuentes: `inter-font` (UI), `ttf-jetbrains-mono-nerd` (íconos Nerd Font y terminal `foot`), `noto-fonts-emoji`

---

## 3. Hallazgos Técnicos Críticos y Reglas Operativas (NO romper)
1. **Hyprland 0.57+ usa configuración exclusivamente en Lua (`~/.config/hypr/hyprland.lua`)** — el formato `.conf` y `hyprctl keyword monitor` fueron reemplazados/eliminados:
   - API verificada: `hl.config({ ... })`, `hl.env("VAR", "VAL")`, `hl.bind(...)`, `hl.monitor({ ... })`, `hl.timer(...)`, `hl.on("hyprland.start", ...)`.
   - Stubs oficiales en `/usr/share/hypr/stubs/hl.meta.lua`.
   - Cambios dinámicos desde CLI/QML: usar `hyprctl eval 'hl.monitor(...)'` o `hyprctl dispatch 'hl.dsp....'`.
2. **Workarounds exclusivos de VMware (solo en `profiles/vm.lua`):**
   - Quickshell sin software rendering crashea en VMware con `wl_surface...attach: Invalid argument` por EGL/SVGA3D. Usar **`QT_QUICK_BACKEND=software qs`** y `cursor = { no_hardware_cursors = 1 }` **únicamente en `profiles/vm.lua`** (nunca en `desktop.lua` ni `laptop.lua`).
   - El monitor `Virtual-1` de VMware reporta `physical size (mm): 0x0`, lo que provoca `scale = 2` con `scale = "auto"` y puede quedar desfasado respecto al tamaño de la ventana VMware tras el arranque. `profiles/vm.lua` fija `scale = 1` y lee el modo preferido de `/sys/class/drm/card0-Virtual-1/modes` (con `hl.timer` one-shot a los `2000 ms`).
   - NO agregar `xf86-video-vmware` (no existe en los repos oficiales y no se usa en Wayland). Solo `open-vm-tools` y `mesa` en `packages/pacman-vm.txt`.
3. **Compatibilidad con `QT_QUICK_BACKEND=software` en Quickshell:**
   - Evitar efectos GPU obligatorios (`MultiEffect` / shaders) en componentes siempre visibles de la isla; usar `Canvas` 2D CPU (recorte redondeado de carátula en `LeftSatellite`, anillo y arcos Wi-Fi en `RightSatellite`) y evitar disparar `requestPaint()` durante animaciones de hover (escalar un `Item` contenedor fijo mediante `scale`).
   - En `LockScreen.qml`, `MultiEffect` de fondo queda condicionado a `!Config.reducedMotion`.
4. **GNU Stow y backups seguros:**
   - Usar siempre `stow --no-folding` para no ensuciar el repo con `host.lua` ni `settings.json`.
   - Al crear nuevos archivos en `dotfiles/quickshell/...`, re-ejecutar `stow --no-folding --dir="$HOME/arch-quickshell-rice/dotfiles" --target="$HOME" --restow quickshell`.
   - En `install.sh`, `backup_if_real` verifica con `realpath` que el archivo destino no resuelva dentro de `$REPO_DIR` antes de renombrarlo a `*.bak-*`.
5. **Portabilidad, Git y comandos por SSH:**
   - Nunca hardcodear el usuario `mazi` ni monitores de VM en archivos compartidos; usar `Quickshell.env("HOME")` / `os.getenv("HOME")`.
   - Mantener `.gitattributes` con `eol=lf` en `*.sh`, `*.qml`, `*.lua` y `.gitignore` excluyendo `**/.qmlls.ini`, `dotfiles/hypr/.config/hypr/host.lua` y `*.bak-*`.
   - Para ejecutar `hyprctl` o `qs ipc` desde SSH:
     ```bash
     export XDG_RUNTIME_DIR="/run/user/$(id -u)"
     export WAYLAND_DISPLAY="$(ls -1 "$XDG_RUNTIME_DIR"/wayland-* | head -n 1 | xargs -r basename)"
     export HYPRLAND_INSTANCE_SIGNATURE="$(ls -1 "$XDG_RUNTIME_DIR/hypr" | head -n 1)"
     ```
   - Para lanzar `qs` desde SSH sin que muera al cerrar el subshell, ejecutarlo dentro de la sesión de Hyprland:
     `hyprctl dispatch 'hl.dsp.exec_cmd("env QT_QUICK_BACKEND=software qs")'`
   - Validar siempre scripts Bash con `bash -n`, Hyprland con `hyprctl configerrors` y Quickshell con `qs log`.

---

## 4. Estructura Actual del Repositorio

    ~/arch-quickshell-rice/
    ├── CONTEXT.md                       # Única fuente de verdad del proyecto
    ├── README.md                        # Documentación de instalación y atajos
    ├── install.sh                       # Instalador idempotente por perfiles
    ├── .gitignore
    ├── .gitattributes
    ├── packages/
    │   ├── pacman-base.txt              # Paquetes oficiales comunes (incluye inter-font)
    │   ├── pacman-vm.txt                # open-vm-tools, mesa
    │   ├── pacman-desktop.txt           # Opcionales de escritorio
    │   ├── pacman-laptop.txt            # brightnessctl, power-profiles-daemon, bluez, bluez-utils
    │   └── aur-optional.txt             # Opcionales AUR (matugen, swww)
    ├── profiles/
    │   ├── vm.lua                       # QT_QUICK_BACKEND=software, no_hardware_cursors, Virtual-1 1x
    │   ├── desktop.lua                  # VRR y aceleración GPU completa
    │   └── laptop.lua                   # Touchpad, brillo y Bluetooth
    ├── themes/                          # oled (default), catppuccin, gruvbox-material, everforest, kanagawa, tokyo-night
    ├── scripts/
    │   └── apply-theme.sh               # Sincroniza colors.json, foot-colors.ini, Hyprland y wallpaper
    └── dotfiles/
        ├── hypr/.config/hypr/
        │   └── hyprland.lua             # Keybinds IPC, autostart, carga de host.lua
        ├── foot/.config/foot/
        │   └── foot.ini                 # JetBrainsMono Nerd Font + ~/.cache/quickshell/foot-colors.ini
        └── quickshell/.config/quickshell/
            ├── shell.qml                # Orquestador raíz (Island, LockScreen, Settings, Polkit, IPC)
            ├── config/
            │   ├── Config.qml           # Settings reactivos (~/.config/quickshell/settings.json)
            │   └── Theme.qml            # Paleta OLED, tipografía (Inter / JetBrainsMono NF) + colors.json
            ├── core/
            │   ├── DateUtils.qml        # Localización explícita en español (días, abreviaturas, meses)
            │   ├── ShellState.qml       # Máquina de estados única y exclusividad de popups
            │   └── IpcRouter.qml        # IpcHandler "island" para keybinds de Hyprland
            ├── components/              # IslandSurface, PillSlider, ToggleTile, IconButton, SearchInput
            ├── services/                # SystemInfo, AudioService, MediaService, NetworkService,
            │                            # BluetoothService, DisplayService, NotificationService,
            │                            # PowerProfileAdapter, ThemeWallpaperService
            └── modules/
                ├── island/              # IslandWindow, IdlePill, ClockWeekView, LeftSatellite, RightSatellite
                ├── media/               # MediaPopup
                ├── calendar/            # CalendarPopup (6x7 fijo en español)
                ├── controlcenter/       # ControlCenterPopup, Wifi/Bluetooth/Sound/DisplaySubmenu, NotificationList
                ├── launcher/            # LauncherView (DesktopEntries + búsqueda en vivo)
                ├── powermenu/           # PowerMenuView
                ├── osd/                 # OsdView
                ├── notifications/       # NotificationToastView
                ├── polkit/              # PolkitView (Quickshell.Services.Polkit)
                ├── lockscreen/          # LockScreen (WlSessionLock + PAM)
                ├── switchers/           # ThemePickerView, WallpaperPickerView
                └── settings/            # SettingsWindow (FloatingWindow en vivo)

---

## 5. Estética OLED, Tipografía e Interacción de la Dynamic Island

- **Paleta OLED (`Theme.qml` + `themes/oled.json`):**
  - Fondo puro `#000000` (`opacity: 1.0`) en píldora central, satélites y popups; sin borde exterior en reposo (`border.width: 0`, `border.color: "transparent"`).
  - Controles/tiles internos en `#141416`, hover en `#1F1F23`, divisores/tracks en `#262626`.
  - Texto e íconos principales en `#EAE3D2`, texto secundario en `#9C968B`, acento por defecto `#4FD1A5`, alerta suave `#D96B6B`.
- **Tipografía:**
  - UI y reloj: `Theme.fontFamily` (`"Inter"`).
  - Íconos Nerd Font y terminal `foot`: `Theme.iconFontFamily` (`"JetBrainsMono Nerd Font"`).
- **Proporciones y física de hover (curva `BezierSpline [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]`, `360ms`):**
  - **Estado `idle`:** píldora central `92x34` (`radius: 17`, solo `HH:mm` centrado) + satélites `34x34` (`spacing: 8`, `topMargin: 8`).
  - **Hover en píldora central:** crece a `112x44` (`radius: 22`), baja `5px` (`y: 5`), zoom de la hora (`scale: 1.12`) y empuja los satélites (`spacing: 12`), sin cambiar texto ni color/borde. `MouseArea` fijo en `y: 0` (`49px` de alto) anti-parpadeo.
  - **Hover en satélites (`LeftSatellite` / `RightSatellite`):** crecen de `34x34` a `42x42` (`radius: 21`), bajan `5px`, se separan `±3px` hacia afuera sin mover el reloj central y escalan su contenido interno (`scale: 1.18`) sin repintar `Canvas`. `MouseArea` fijo en `y: 0` (`44x49`).
  - **`LeftSatellite`:** carátula redondeada `18x18` por `Canvas` (`r = 4`) cuando hay `artUrl`, o ícono musical `13px`. Clic abre/cierra `media`.
  - **`RightSatellite`:** anillo interior (`Canvas`, `2px` inset `3px`: completo `100%` en `desktop`/`vm`, porcentaje de batería en `laptop`) + ícono Wi-Fi de 3 arcos (`Canvas` `14x14`) según `signalStrength` / conexión. Clic abre/cierra `controlCenter`.
- **Flujo de dos clics en la isla central (`420ms` `BezierSpline` + `opacity` fade `240ms`, satélites visibles arriba):**
  1. **1er clic (`clockWeek`, `248x112`, `radius: 24`):** reloj `HH:mm` grande + tira semanal de 7 días en español (`hoy - 3` a `hoy + 3`), día actual en cápsula `#141416` con número en `#4FD1A5`, domingos en `#D96B6B` y fade por opacidad hacia los bordes (`1.0`, `0.85`, `0.45`, `0.15`).
  2. **2do clic (`calendar`, `296x274`, `radius: 24`):** calendario mensual en español con botones `←`/`→` (`28x28`, `#121214`), grilla fija `6x7` (`D L M X J V S`) y día actual en círculo `#4FD1A5`. Clic en el título `<Mes> <Año>` regresa al mes actual o cierra a `idle` si ya está en el mes actual; `Esc` o clic en scrim vuelve a `idle`.

---

## 6. Módulos Implementados (0 al 9)
- **Módulo 0:** `Config.qml`, `Theme.qml`, `DateUtils.qml`, `ShellState.qml`, `IpcRouter.qml` y primitivas `components/`.
- **Módulo 1:** `IslandWindow.qml`, `IdlePill.qml`, `ClockWeekView.qml`, `LeftSatellite.qml`, `RightSatellite.qml`.
- **Módulo 2:** Servicios `SystemInfo`, `AudioService` (PipeWire), `MediaService` (MPRIS), `NetworkService` (`nmcli`), `BluetoothService`, `DisplayService` (`hyprctl eval` + `brightnessctl`/`ddcutil` + `hyprsunset`), `NotificationService`, `ThemeWallpaperService`.
- **Módulo 3:** `MediaPopup.qml` y `CalendarPopup.qml`.
- **Módulo 4:** `ControlCenterPopup.qml` con drill-down (`WifiSubmenu`, `BluetoothSubmenu`, `SoundSubmenu`, `DisplaySubmenu`) y `NotificationList.qml`.
- **Módulo 5:** `LauncherView.qml`, `PowerMenuView.qml`, `OsdView.qml`, `NotificationToastView.qml` y `PolkitView.qml`.
- **Módulo 6:** `LockScreen.qml` (`WlSessionLock` + `Pam`).
- **Módulo 7:** `themes/*.json`, `scripts/apply-theme.sh`, `ThemePickerView.qml` y `WallpaperPickerView.qml`.
- **Módulo 8:** `SettingsWindow.qml` con edición en vivo de `settings.json` y orden/visibilidad del Control Center.
- **Módulo 9:** Integración en `hyprland.lua`, `foot.ini`, `packages/*.txt`, `profiles/*.lua`, `install.sh` y `README.md`.
