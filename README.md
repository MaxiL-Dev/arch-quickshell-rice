# Arch + Hyprland (Lua) + Quickshell Dynamic Island Rice

Entorno Wayland modular y reproducible para Arch Linux basado en **Hyprland (>= 0.57 con configuración en Lua)** y **Quickshell (Qt6 / QML)** con interfaz OLED minimalista (`#000000`) estilo **Dynamic Island**, desplegado de forma idempotente con **GNU Stow (`--no-folding`)** y `./install.sh`.

## Características

- **Dynamic Island (`modules/island/`):**
  - **Píldora central (`IdlePill`):** Muestra `HH:mm` centrado en `idle` con swell + desplazamiento vertical (`+5px`) en hover.
  - **Expansión en 2 clics de la isla central (`ClockWeekView` → `CalendarPopup`):** 1er clic abre reloj + tira semanal de 7 días en español; 2do clic abre calendario mensual uniforme (`6×7`, botón rápido en el título para volver al mes actual). Clic derecho retrocede un nivel.
  - **Satélite izquierdo (`LeftSatellite`):** Muestra la carátula actual girando estilo vinilo (`22×22` + anillo `34×34` en `Canvas`) o ícono musical; clic izquierdo expande `MediaPopup.qml` (con fondo ambiental difuminado por software, recorte `Canvas` y soporte Spotify/YouTube/MPRIS).
  - **Satélite derecho (`RightSatellite`):** Anillo partido (`Canvas`) con batería superior (completa en desktop/VM, proporcional vía `UPower` en laptop) + hasta 5 workspaces de Hyprland abajo + ícono Wi-Fi de 3 arcos (`WifiArcIcon`). Clic izquierdo abre el Control Center.
  - **Modo Juego (`Super + Ctrl + G`):** Transforma la isla en una barra negra OLED superior de `26px` con los 3 elementos agrupados al centro; al abrir cualquier módulo solo esa isla se desprende suavemente hacia abajo.
- **Control Center y Submenús (`modules/controlcenter/`):**
  - Vista principal OLED (`392×494`) con 4 píldoras (`Wi-Fi`, `No molestar`, `Bluetooth`, `Modo Juego`), botones `Bloquear` y `Luz Nocturna`, sliders `Sonido` y `Pantalla`, y centro de notificaciones (`NotificationList`).
  - 4 submenús drill-down (`WifiSubmenu`, `BluetoothSubmenu`, `SoundSubmenu` por app PipeWire, `DisplaySubmenu` con resolución, escala `1.0×..2.0×`, cascada de brillo `brightnessctl → ddcutil → hyprsunset gamma` y Luz Nocturna `2500–6000 K` con respaldo `ScreenFilterOverlay.qml` si DRM carece de CTM).
- **Vistas Morphing y Sistema:**
  - **Launcher (`modules/launcher/`):** Buscador en vivo sobre `DesktopEntries` (`Super + R`).
  - **Power Menu (`modules/powermenu/`):** `Bloquear`, `Suspender`, `Cerrar sesión`, `Reiniciar` y `Apagar` con confirmación en dos pasos (`Super + Escape`).
  - **OSD & Toasts (`modules/osd/`, `modules/notifications/`):** OSD de volumen/brillo y toasts en cápsula OLED que no interrumpen vistas abiertas.
  - **Polkit UI (`modules/polkit/`):** Agente nativo `Quickshell.Services.Polkit` (`PolkitAgent`).
  - **Lock Screen (`modules/lockscreen/`):** `WlSessionLock` + `Pam` (`system-auth`), desenfoque gaussiano pre-renderizado (`magick`, con fallback a `ffmpeg` / `python3` + `gdk-pixbuf`), píldora superior, reloj/fecha en español y cápsula de contraseña con botón `>`.
  - **Settings en vivo (`modules/settings/`):** `FloatingWindow` para editar `~/.config/quickshell/settings.json` y reordenar el Control Center.
- **Temas, Tipografía y Estética OLED:**
  - **Tipografía:** `Inter` (con fallback explícito a `Adwaita Sans` / `Liberation Sans`) para UI; `JetBrainsMono Nerd Font` para glifos y terminal.
  - **10 presets + Material You (`themes/*.json` + `scripts/apply-theme.sh`):** `oled`, `catppuccin`, `everforest`, `gruvbox-material`, `horizon`, `industrial`, `kanagawa`, `nord`, `rose-pine`, `tokyo-night` y soporte opcional `matugen` (`material-you`).
  - **Integración coherente:** Tokens dinámicos (`Theme.colors.*`) en Quickshell, `foot` con fondo negro OLED `#000000` translúcido (`alpha=0.92`) en todos los temas, Nautilus GTK4/Libadwaita sincronizado vía `gtk4-colors.css`, y ventanas Hyprland con `border_size = 0` y `rounding = 12`.
  - **Switchers optimizados (`modules/switchers/`):** Carga diferida en `WallpaperPickerView` y `WallpaperBackground` con `sourceSize` acotado y `cache: false`.

## Perfiles de Hardware (`profiles/` y `scripts/start-shell.sh`)

`install.sh` autodetecta el perfil y enlaza `~/.config/hypr/host.lua`. Al iniciar sesión, `hyprland.lua` invoca `scripts/start-shell.sh`, que exporta variables Wayland/XDG a D-Bus, inicializa el tema/caché si falta, levanta `hyprsunset`, inicia `hyprpaper` en hardware real (con fallback automático a `WallpaperBackground.qml` en VM o si `hyprpaper` no corre) y arranca `qs` sin duplicados:

- **`vm`:** VMware / entornos virtuales (`QT_QUICK_BACKEND=software` exportado automáticamente solo en VM, `GSK_RENDERER=cairo`, `no_hardware_cursors = 1`, `scale = 1` en `Virtual-1`, servicios `open-vm-tools` en VMware).
- **`desktop`:** PC de escritorio (`qs` con aceleración GPU nativa, `vrr = 1`, `ddcutil` vía grupo `i2c` + módulo `i2c-dev`).
- **`laptop`:** Notebook (`qs` con aceleración GPU nativa, `UPower`, `brightnessctl` vía grupo `video`, touchpad con `natural_scroll` / `tap_to_click`, `bluetooth` y `power-profiles-daemon`).

## Instalación

```bash
git clone <url-del-repo> ~/arch-quickshell-rice
cd ~/arch-quickshell-rice
./install.sh
```

Para forzar un perfil manualmente:

```bash
./install.sh --profile vm|desktop|laptop
```

> Arranque de sesión: `./install.sh` configura el autostart en `tty1` con `exec start-hyprland` (`~/.bash_profile` o `~/.zprofile`) si no hay Display Manager activo y migra configuraciones previas con `exec Hyprland`. Para arranque manual desde TTY o Display Manager, usá siempre `start-hyprland` en lugar de `Hyprland`.
>
> Nota en hardware real: `./install.sh` añade tu usuario a los grupos `video` e `i2c` y configura `/etc/modules-load.d/i2c-dev.conf`. Si es la primera vez que se agregan grupos, cerrá e iniciá sesión nuevamente para que tomen efecto.

## Atajos de Teclado (`dotfiles/hypr/.config/hypr/hyprland.lua`)

| Categoría | Atajo | Acción |
| --- | --- | --- |
| **Apps / Shell** | `Super + Return` | Abrir terminal (`foot`) |
| | `Super + E` | Abrir gestor de archivos (`nautilus`) |
| | `Super + R` | Abrir/cerrar Launcher (`qs ipc call island toggleLauncher`) |
| | `Super + W` | Selector de wallpapers (`qs ipc call island toggleWallpapers`) |
| | `Super + T` | Selector de temas (`qs ipc call island toggleThemes`) |
| | `Super + Ctrl + G` | Activar/desactivar Modo Juego (`qs ipc call island toggleGameMode`) |
| | `Super + L` | Bloquear pantalla (`qs ipc call island lock`) |
| | `Super + Escape` | Abrir/cerrar Power Menu (`qs ipc call island togglePower`) |
| **Ventanas** | `Super + Q` | Cerrar ventana activa |
| | `Super + V` | Alternar ventana flotante |
| | `Super + P` | Alternar modo pseudo-tiling |
| | `Super + J` | Alternar división horizontal/vertical (`togglesplit`) |
| **Foco / Swap / Resize** | `Super + Flechas` | Mover foco (`left/right/up/down`) |
| | `Super + Shift + Flechas` | Intercambiar ventana (`left/right/up/down`) |
| | `Super + -` / `Super + +` | Redimensionar ancho (`±100px`) |
| | `Super + Shift + -` / `+` | Redimensionar alto (`±100px`) |
| **Workspaces** | `Super + 1..9`, `Super + 0` | Cambiar al workspace `1..10` |
| | `Super + Shift + 1..9`, `0` | Mover ventana al workspace `1..10` |
| | `Super + S` / `Super + Shift + S` | Mostrar/mover a workspace especial `magic` |
| **Mouse / Touchpad** | `Super + Clic Izq.` / `Clic Der.` | Arrastrar / redimensionar ventana |
| | `Super + Rueda` / Gesto 3 dedos | Cambiar de workspace |
| **Capturas** | `Print` / `Shift + Print` | Captura de pantalla / región al portapapeles (`hyprshot`) |
| **Multimedia y Brillo** | `XF86AudioRaiseVolume` / `Lower` | Subir / bajar volumen 5% (`wpctl`) |
| | `XF86AudioMute` / `MicMute` | Silenciar audio / micrófono (`wpctl`) |
| | `XF86MonBrightnessUp` / `Down` | Subir / bajar brillo (`qs ipc` con fallback `brightnessctl`) |
| | `XF86AudioPlay` / `Pause` / `Next` / `Prev` | Control de reproducción (`playerctl`) |

## Endpoints IPC (`core/IpcRouter.qml` y `DisplayService.qml`)

```bash
# Target "island"
qs ipc call island toggleLauncher
qs ipc call island togglePower
qs ipc call island toggleControlCenter
qs ipc call island toggleThemes
qs ipc call island toggleWallpapers
qs ipc call island toggleClockWeek
qs ipc call island toggleCalendar
qs ipc call island toggleMedia
qs ipc call island lock
qs ipc call island openSettings
qs ipc call island toggleGameMode
qs ipc call island toggleNightLight
qs ipc call island brightnessUp
qs ipc call island brightnessDown
qs ipc call island close

# Target "brightness"
qs ipc call brightness up | down | set <0-100> | toggleNightLight | refresh
```

## Temas, Wallpapers y Recarga

```bash
# Aplicar un preset incluido (actualiza colors.json, foot-colors.ini OLED y gtk4-colors.css)
./scripts/apply-theme.sh --theme tokyo-night

# Aplicar un wallpaper (hyprpaper en hardware real o fallback en VM + blur para Lock Screen)
./scripts/apply-theme.sh --wallpaper ~/Pictures/Wallpapers/fondo.jpg

# Reiniciar Quickshell de forma limpia (sin duplicados y detectando VM vs hardware real)
./scripts/start-shell.sh --restart
```

Colocá tus imágenes `.png`, `.jpg`, `.jpeg` o `.webp` en `~/Pictures/Wallpapers` para verlas en el carrusel (`Super + W`).
