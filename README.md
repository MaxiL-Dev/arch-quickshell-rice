# Arch + Hyprland (Lua) + Quickshell Rice

Entorno Wayland modular y reproducible para Arch Linux basado en **Hyprland (>= 0.57 con configuración en Lua)** y **Quickshell (Qt6 / QML)**, desplegado de forma idempotente con **GNU Stow** y `./install.sh`.

## Características

- **Perfiles de hardware (`profiles/`):**
  - `vm`: VMware Workstation Pro (`QT_QUICK_BACKEND=software`, `no_hardware_cursors = 1`, servicios `open-vm-tools`).
  - `desktop`: PC de escritorio con aceleración GPU completa y VRR.
  - `laptop`: Detección automática de batería (`UPower`), brillo (`brightnessctl`), touchpad, Bluetooth y perfiles de energía (`power-profiles-daemon`).
- **Barra superior (`modules/bar/`):**
  - Workspaces interactivos compatibles con Hyprland Lua (`hl.dsp.focus`).
  - Reloj, bandeja del sistema (`StatusNotifierItem`), estado de red (`Quickshell.Networking`), volumen (`Quickshell.Services.Pipewire`), brillo/batería condicionales para laptop y botón del Centro de Control.
- **Módulos nativos en QML:**
  - **OSD (`modules/osd/Osd.qml`):** Indicador flotante al cambiar volumen, silencio o brillo.
  - **Launcher (`modules/launcher/Launcher.qml`):** Lanzador de aplicaciones sobre `DesktopEntries` con `IpcHandler` (`qs ipc call launcher toggle`).
  - **Notificaciones (`modules/notifications/` + `services/Notifications.qml`):** Servidor `NotificationServer` nativo con toasts emergentes, historial y modo *No molestar*.
  - **Centro de Control (`modules/controlcenter/ControlCenter.qml`):** Controles rápidos de audio, brillo, red/Wi-Fi, perfil de energía e historial de notificaciones (`qs ipc call controlCenter toggle`).
- **Paletas dinámicas (`config/Theme.qml` + `scripts/set-palette.sh`):**
  - Hot-reload automático desde `~/.cache/quickshell/colors.json` compatible con `matugen`, `pywal` o presets incluidos (`catppuccin`, `gruvbox`, `nord`, `tokyo`).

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
| `Super + R` | Abrir/cerrar Launcher de aplicaciones |
| `Super + N` | Abrir/cerrar Centro de Control y Notificaciones |
| `Super + Shift + N` | Activar/desactivar *No molestar* |
| `Super + C` | Cerrar ventana activa |
| `Super + 1..0` | Cambiar de workspace |
| `Super + M` | Salir de Hyprland |

## Temas dinámicos

```bash
# Aplicar un preset incluido
~/.config/quickshell/scripts/set-palette.sh --preset gruvbox

# O extraer paleta desde un wallpaper (requiere matugen o python-pywal)
~/.config/quickshell/scripts/set-palette.sh --wallpaper ~/Pictures/wall.png
```
