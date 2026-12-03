# Arch + Hyprland (Lua) + Quickshell Dynamic Island Rice

Entorno Wayland modular y reproducible para Arch Linux basado en **Hyprland (>= 0.57 con configuración en Lua)** y **Quickshell (Qt6 / QML)** con interfaz unificada estilo **Dynamic Island**, desplegado de forma idempotente con **GNU Stow** y `./install.sh`.

## Características

- **Dynamic Island (`modules/island/`):**
  - Píldora central flotante (o **Notch Mode** pegada al borde superior) con reloj, workspace activo, micro-estado (DND / batería) y expansión al hacer hover con día/fecha.
  - **Satélite izquierdo (`LeftSatellite`):** Reactivo a MPRIS (`MediaService`), abre [MediaPopup.qml](dotfiles/quickshell/.config/quickshell/modules/media/MediaPopup.qml).
  - **Satélite derecho (`RightSatellite`):** Acceso al Control Center, indicador de notificaciones no leídas y nivel de batería condicional en laptop.
  - **Game Mode:** Oculta satélites, compacta la isla y desactiva animaciones/blur en Hyprland.
- **Vistas Morphing y Popups:**
  - **Calendario (`modules/calendar/`):** Vista mensual interactiva con botón rápido `Hoy`.
  - **Control Center (`modules/controlcenter/`):** Quick Toggles (`Wi-Fi`, `Bluetooth`, `Focus`, `Game Mode`, `Night Light`), sliders rápidos y submenús drill-down (`Wi-Fi`, `Bluetooth`, `Sonido` con mixer por app PipeWire, `Pantalla` con escala por monitor y temperatura de `hyprsunset`).
  - **Launcher (`modules/launcher/`):** Buscador en vivo sobre `DesktopEntries` con altura animada y navegación por teclado.
  - **Power Menu (`modules/powermenu/`):** `Lock`, `Suspend`, `Log Out`, `Reboot` y `Power Off`.
  - **OSD & Toasts (`modules/osd/`, `modules/notifications/`):** OSD integrado de volumen/brillo y notificaciones entrantes sin interrumpir vistas activas.
  - **Polkit UI (`modules/polkit/`):** Agente nativo con `Quickshell.Services.Polkit` (`PolkitAgent` + `AuthFlow`). Si se prefiere usar `hyprpolkitagent` por separado, basta deshabilitarlo o iniciar `qs` antes.
  - **Lock Screen (`modules/lockscreen/`):** `WlSessionLock` + `Quickshell.Services.Pam` (`system-auth`), reloj grande, estado de red/batería y prompt al teclear.
  - **Switchers (`modules/switchers/` + `themes/` + `scripts/apply-theme.sh`):** 5 presets curados (`catppuccin`, `gruvbox-material`, `everforest`, `kanagawa`, `tokyo-night`), soporte opcional de `matugen` (`material-you`) y selector de wallpapers (`hyprpaper` / `swww`) con sincronización de `foot` y bordes de Hyprland.
  - **Settings en vivo (`modules/settings/`):** `FloatingWindow` con edición en tiempo real de `~/.config/quickshell/settings.json` y editor de layout del Control Center.
- **Perfiles de hardware (`profiles/`):**
  - `vm`: VMware Workstation Pro (`QT_QUICK_BACKEND=software`, `no_hardware_cursors = 1`, servicios `open-vm-tools`).
  - `desktop`: Aceleración GPU completa, VRR y soporte opcional `ddcutil`.
  - `laptop`: `UPower`, `brightnessctl`, touchpad, Bluetooth y `power-profiles-daemon`.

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

## Atajos principales (`hyprland.lua`)

| Atajo | Acción |
| --- | --- |
| `Super + Q` | Abrir terminal (`foot`) |
| `Super + R` | Abrir/cerrar Launcher (`qs ipc call island toggleLauncher`) |
| `Super + N` | Abrir/cerrar Control Center (`qs ipc call island toggleControlCenter`) |
| `Super + Shift + N` | Activar/desactivar *Focus / No molestar* |
| `Super + L` | Bloquear pantalla (`qs ipc call island lock`) |
| `Super + Escape` | Abrir/cerrar Power Menu (`qs ipc call island togglePower`) |
| `Super + T` | Selector de temas (`qs ipc call island toggleThemes`) |
| `Super + W` | Selector de wallpapers (`qs ipc call island toggleWallpapers`) |
| `Super + ,` | Ventana de Settings en vivo (`qs ipc call island openSettings`) |
| `Super + C` | Cerrar ventana activa |
| `Super + 1..0` | Cambiar de workspace |
| `Super + M` | Salir de Hyprland |

## Temas y Wallpapers

```bash
# Aplicar un preset incluido (actualiza colors.json, foot-colors.ini y bordes de Hyprland)
./scripts/apply-theme.sh --theme tokyo-night

# Aplicar un wallpaper (hyprpaper o swww)
./scripts/apply-theme.sh --wallpaper ~/Pictures/Wallpapers/fondo.jpg
```

Colocá tus imágenes `.png`, `.jpg` o `.webp` en `~/Pictures/Wallpapers` para verlas en el carrusel (`Super + W`).
