<p align="right"><a href="https://github.com/MaxiL-Dev/arch-quickshell-rice">English</a> · <strong>Español</strong></p>

# Arch Linux + Hyprland + Quickshell — Entorno de Escritorio Modular

Entorno de escritorio Wayland modular y reproducible para **Arch Linux** basado en **Hyprland (>= 0.57, configuración en Lua)** y **Quickshell (Qt6 / QML)** con interfaz OLED minimalista (`#000000`) estilo Dynamic Island. Desplegado de forma idempotente mediante `install.sh` y **GNU Stow (`--no-folding`)**, con autodetección de perfil de hardware y cascadas de respaldo ante limitaciones del entorno.

> **Verificación:** Desplegado y validado sobre un snapshot limpio de **Arch Linux** en VMware (`git clone` → `./install.sh` → reinicio → inicio de sesión con `start-hyprland`).
>
> *Capturas de pantalla pendientes (se agregarán desde el host Arch).*

## Decisiones de ingeniería

* **Despliegue idempotente (`install.sh` + GNU Stow):** Usa `stow --no-folding --restow` para que los archivos propios de cada máquina (`~/.config/hypr/host.lua`, `~/.config/quickshell/settings.json`) y las cachés no ensucien el repositorio. Los archivos en conflicto o symlinks ajenos se respaldan con timestamp (`.bak-YYYYMMDD-HHMMSS`) y los symlinks rotos en carpetas gestionadas se eliminan automáticamente.
* **Detección de VM y hardware en dos capas:** Detecta máquinas virtuales con `systemd-detect-virt --vm` y, como respaldo, inspecciona `/sys/class/drm/card*/device/driver` (`vmwgfx`, `bochs-drm`, `qxl`, `vboxvideo`, `simpledrm`, `hyperv_drm`). Si no es VM, verifica `/sys/class/power_supply/BAT*` para `laptop` y usa `desktop` por defecto.
* **Cascadas de *fallback* (resiliencia):**
  * *Brillo:* `brightnessctl` → `ddcutil` (DDC/CI) → `hyprsunset gamma`.
  * *Luz Nocturna (`2500–6000 K`):* `hyprsunset` → `ScreenFilterOverlay.qml` (*overlay* click-through cuando DRM carece de soporte CTM, por ejemplo en `vmwgfx` / `Virtual-1`).
  * *Blur de pantalla de bloqueo:* `magick` → `ffmpeg` → `python3` + `gdk-pixbuf`.
  * *Wallpaper:* `hyprpaper` (hardware real) → `WallpaperBackground.qml` (VM o si `hyprpaper` no corre).
* **Higiene de sesión y D-Bus:** `scripts/start-shell.sh` exporta variables Wayland/XDG a D-Bus, inicializa cachés de tema de forma atómica (`mktemp` + `mv` vía `scripts/apply-theme.sh`) y levanta `qs` sin instancias duplicadas.
* **Arquitectura de bajo consumo:** La ventana de Ajustes de 9 páginas (`SettingsWindow.qml`) se instancia con `LazyLoader` (0 RAM/CPU cerrada); los selectores de wallpaper usan `sourceSize` acotado y `cache: false`; `SysMonService` lee `/proc/stat` y `/proc/meminfo` únicamente mientras el Control Center está abierto.
* **Integración con sistema y privilegios:** Agente nativo `Quickshell.Services.Polkit`, `WlSessionLock` + `PAM` (`system-auth`), control de Docker opcional (`DockerService.qml` usando `systemctl --no-ask-password` con fallback a `pkexec`) y regla Polkit para miembros de los grupos `docker` o `wheel`.

## Perfiles de hardware (`profiles/`)

`install.sh` enlaza el perfil detectado en `~/.config/hypr/host.lua`:

| Perfil | Detección | Ajustes y servicios principales |
| :--- | :--- | :--- |
| **`vm`** | `systemd-detect-virt --vm` o driver DRM virtual | `QT_QUICK_BACKEND=software`, `GSK_RENDERER=cairo`, `no_hardware_cursors = 1`, `scale = 1` en `Virtual-1`; habilita `vmtoolsd` y `vmware-vmblock-fuse` en VMware. |
| **`desktop`** | Sin VM ni batería | Aceleración GPU nativa, `vrr = 1`, `ddcutil` vía grupo `i2c` + módulo `i2c-dev`; habilita `bluetooth.service` solo si existe `/sys/class/bluetooth/*`. |
| **`laptop`** | Presencia de `/sys/class/power_supply/BAT*` | Aceleración GPU nativa, `UPower`, `brightnessctl` vía grupo `video`, touchpad (`natural_scroll` / `tap_to_click`); habilita `bluetooth.service` y `power-profiles-daemon.service`. |

## Instalación

### Requisitos previos

* Instalación base de **Arch Linux** con `git` y acceso `sudo`.
* Los paquetes opcionales de AUR (por ejemplo `matugen` para Material You) están listados en `packages/aur-optional.txt` y **no se instalan automáticamente** con `install.sh`.

### Despliegue

```bash
git clone https://github.com/MaxiL-Dev/arch-quickshell-rice.git ~/arch-quickshell-rice
cd ~/arch-quickshell-rice
./install.sh
```

Para forzar un perfil manualmente:

```bash
./install.sh --profile vm|desktop|laptop
```

### Qué hace `install.sh`

 1. Selecciona `vm`, `desktop` o `laptop` (autodetectado o pasado por `--profile`).
 2. Instala los paquetes oficiales faltantes con `sudo pacman -S --needed --noconfirm` desde `packages/pacman-base.txt` y `packages/pacman-${PROFILE}.txt`.
 3. Otorga permisos de ejecución a los scripts del repositorio (`install.sh`, `scripts/*.sh`).
 4. Crea los directorios destino, elimina symlinks rotos y respalda archivos en conflicto como `*.bak-YYYYMMDD-HHMMSS`.
 5. Enlaza `quickshell`, `hypr`, `foot` y `gtk` en `$HOME` mediante `stow --no-folding --restow`.
 6. Enlaza `profiles/${PROFILE}.lua` en `~/.config/hypr/host.lua`.
 7. Inicializa `~/.config/quickshell/settings.json` (solo si no existe), genera las cachés de tema (`colors.json`, `foot-colors.ini`, `gtk4-colors.css`) y fija `color-scheme 'prefer-dark'` con `gsettings`.
 8. Agrega el usuario actual a los grupos `video` e `i2c` (si existen), carga `i2c-dev` de forma persistente (`/etc/modules-load.d/i2c-dev.conf`) e instala `/etc/polkit-1/rules.d/50-docker-quickshell.rules` (`0644`) para que miembros de `docker`/`wheel` puedan iniciar o detener `docker.service` y `docker.socket` sin re-autenticación constante.
 9. Habilita `upower.service`, `NetworkManager.service` (salvo si `systemd-networkd` está activo) y los servicios del perfil correspondiente.
10. Migra entradas previas de `Hyprland` / `exec Hyprland` en perfiles de login a `exec start-hyprland` (con respaldo), o agrega un bloque de autostart en `tty1` si no hay `display-manager.service` habilitado.

> **Notas:**
>
> * Si es la primera vez que se agregan los grupos `video` o `i2c`, cerrá e iniciá sesión nuevamente (o reiniciá) para que tomen efecto.
> * Para arranque manual desde TTY o Display Manager, usá siempre `start-hyprland` en lugar de `Hyprland`.
> * Si no querés control de Docker sin contraseña vía Polkit, eliminá `/etc/polkit-1/rules.d/50-docker-quickshell.rules` después de instalar.

### Desinstalación (Unstow)

```bash
cd ~/arch-quickshell-rice
stow --dir="$PWD/dotfiles" --target="$HOME" -D quickshell hypr foot gtk
rm -f ~/.config/hypr/host.lua ~/.config/gtk-4.0/gtk4-colors.css
```

## Resumen de módulos del shell

* **Dynamic Island (`modules/island/`):** Píldora central de reloj con expansión en 2 clics (tira semanal → calendario mensual 6×7), satélite izquierdo multimedia (MPRIS/Spotify/YouTube), satélite derecho de estado (batería/workspaces/Wi-Fi) y **Modo Juego** (`Super + Ctrl + G`, barra OLED superior compacta de `26px`).
* **Control Center (`modules/controlcenter/`):** Panel OLED modular con 4 toggles rápidos, sliders, botón de Docker, monitor CPU/RAM en vivo (`SysMonService`), lista de notificaciones y submenús drill-down (Wi-Fi, Bluetooth, Sonido por app PipeWire y Pantalla).
* **Vistas de sistema:** Launcher en vivo sobre `DesktopEntries` (`Super + R`), Power Menu con confirmación en 2 pasos (`Super + Escape`), OSD y notificaciones toast, diálogo Polkit nativo (`PolkitView`) y pantalla de bloqueo con `WlSessionLock` + PAM.
* **Ajustes en vivo (`modules/settings/`):** `FloatingWindow` maestro-detalle de 9 páginas (`Super + ,`) persistida en `~/.config/quickshell/settings.json`, con cambio de idioma `es`/`en` en vivo (`core/I18n.qml`), reordenamiento drag-and-drop del Control Center, editor de atajos y estudio de temas personalizados.
* **Temas (`themes/` + `scripts/apply-theme.sh`):** 10 presets incluidos (`oled`, `catppuccin`, `everforest`, `gruvbox-material`, `horizon`, `industrial`, `kanagawa`, `nord`, `rose-pine`, `tokyo-night`) más soporte opcional `matugen` (`material-you`), sincronizando Quickshell, `foot` (OLED translúcido `#000000`) y GTK4/Libadwaita (`gtk4-colors.css`).

## Estructura del repositorio

```text
.
├── install.sh                    # Instalador idempotente (pacman, backups, Stow, Polkit, systemd, tty1)
├── dotfiles/                     # Paquetes Stow (enlazados con --no-folding)
│   ├── foot/                     # Configuración de terminal foot
│   ├── gtk/                      # Tema oscuro GTK4 / Libadwaita + import dinámico de colores
│   ├── hypr/                     # hyprland.lua (Hyprland >= 0.57)
│   └── quickshell/               # Shell Qt6/QML (components/, config/, core/, modules/, services/)
├── packages/                     # pacman-base, pacman-{vm,desktop,laptop}, aur-optional
├── profiles/                     # Configuraciones Lua por host (vm.lua, desktop.lua, laptop.lua)
├── scripts/
│   ├── apply-theme.sh            # Generador atómico de temas y wallpapers (colores, foot, GTK4, blur)
│   └── start-shell.sh            # Lanzador de sesión (env D-Bus, hyprsunset, hyprpaper, qs sin duplicados)
└── themes/                       # 10 presets de color en JSON
```

## Temas, wallpapers y recarga

```bash
# Aplicar un preset incluido (actualiza colors.json, foot-colors.ini y gtk4-colors.css)
./scripts/apply-theme.sh --theme tokyo-night

# Aplicar un wallpaper (hyprpaper en hardware real o fallback en VM + blur para Lock Screen)
./scripts/apply-theme.sh --wallpaper ~/Pictures/Wallpapers/fondo.jpg

# Reiniciar Quickshell de forma limpia (sin duplicados y re-detectando VM vs hardware real)
./scripts/start-shell.sh --restart
```

Colocá imágenes `.png`, `.jpg`, `.jpeg` o `.webp` en `~/Pictures/Wallpapers` para verlas en el selector (`Super + W`).

## Referencia

<details> <summary><strong>Atajos de teclado (<code>dotfiles/hypr/.config/hypr/hyprland.lua</code>)</strong></summary>

| Categoría | Atajo | Acción |
| :--- | :--- | :--- |
| **Apps / Shell** | `Super + Return` | Abrir terminal (`foot`) |
|  | `Super + E` | Abrir gestor de archivos (`nautilus`) |
|  | `Super + R` | Abrir/cerrar Launcher |
|  | `Super + W` | Selector de wallpapers |
|  | `Super + T` | Selector de temas |
|  | `Super + ,` | Abrir ventana de Ajustes |
|  | `Super + Ctrl + G` | Activar/desactivar Modo Juego |
|  | `Super + L` | Bloquear pantalla |
|  | `Super + Escape` | Abrir/cerrar Power Menu |
| **Ventanas** | `Super + Q` | Cerrar ventana activa |
|  | `Super + V` | Alternar ventana flotante |
|  | `Super + P` | Alternar modo pseudo-tiling |
|  | `Super + J` | Alternar división (`togglesplit`) |
| **Foco / Swap / Resize** | `Super + Flechas` | Mover foco |
|  | `Super + Shift + Flechas` | Intercambiar ventana |
|  | `Super + -` / `Super + +` | Redimensionar ancho (`±100px`) |
|  | `Super + Shift + -` / `+` | Redimensionar alto (`±100px`) |
| **Workspaces** | `Super + 1..9`, `Super + 0` | Cambiar al workspace `1..10` |
|  | `Super + Shift + 1..9`, `0` | Mover ventana al workspace `1..10` |
|  | `Super + S` / `Super + Shift + S` | Mostrar/mover a workspace especial `magic` |
| **Mouse / Touchpad** | `Super + Clic Izq.` / `Clic Der.` | Arrastrar / redimensionar ventana |
|  | `Super + Rueda` / Gesto 3 dedos | Cambiar de workspace |
| **Capturas** | `Print` / `Shift + Print` | Captura completa / región al portapapeles (`hyprshot`) |
| **Multimedia y Brillo** | `XF86AudioRaiseVolume` / `Lower` | Volumen `±5%` (`wpctl`) |
|  | `XF86AudioMute` / `MicMute` | Silenciar audio / micrófono (`wpctl`) |
|  | `XF86MonBrightnessUp` / `Down` | Subir / bajar brillo (`qs ipc` con fallback `brightnessctl`) |
|  | `XF86AudioPlay` / `Pause` / `Next` / `Prev` | Control de reproducción (`playerctl`) |

</details>

<details> <summary><strong>Endpoints IPC (<code>core/IpcRouter.qml</code> y <code>DisplayService.qml</code>)</strong></summary>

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

</details>