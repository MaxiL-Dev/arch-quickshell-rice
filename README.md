<p align="right"><strong>English</strong> · <a href="./README.es.md">Español</a></p>

# Arch Linux + Hyprland + Quickshell — Modular Desktop Environment

Modular, reproducible Wayland desktop environment for **Arch Linux** built on **Hyprland (>= 0.57, Lua config)** and **Quickshell (Qt6 / QML)** with a minimalist OLED (`#000000`) Dynamic Island interface. Deployed idempotently via `install.sh` and **GNU Stow (`--no-folding`)**, with automatic hardware-profile detection and resilient software fallbacks.

> **Verification:** Deployed and validated against a clean **Arch Linux** VMware snapshot (`git clone` → `./install.sh` → reboot → session startup via `start-hyprland`).
>
> *Screenshots pending (will be added from the Arch host).*

## Engineering Highlights

* **Idempotent deployment (`install.sh` + GNU Stow):** Uses `stow --no-folding --restow` so machine-specific files (`~/.config/hypr/host.lua`, `~/.config/quickshell/settings.json`) and caches never pollute the repository. Existing conflicting files or foreign symlinks are backed up with a timestamp (`.bak-YYYYMMDD-HHMMSS`), and broken symlinks in managed directories are pruned.
* **Two-stage VM & hardware detection:** Detects VMs via `systemd-detect-virt --vm` and falls back to inspecting `/sys/class/drm/card*/device/driver` (`vmwgfx`, `bochs-drm`, `qxl`, `vboxvideo`, `simpledrm`, `hyperv_drm`). Otherwise checks `/sys/class/power_supply/BAT*` for `laptop` and defaults to `desktop`.
* **Graceful fallback cascades:**
  * *Brightness:* `brightnessctl` → `ddcutil` (DDC/CI) → `hyprsunset gamma`.
  * *Night Light (`2500–6000 K`):* `hyprsunset` → `ScreenFilterOverlay.qml` click-through overlay when DRM lacks CTM support (e.g., `vmwgfx` / `Virtual-1`).
  * *Lock screen blur:* `magick` → `ffmpeg` → `python3` + `gdk-pixbuf`.
  * *Wallpaper:* `hyprpaper` (bare metal) → `WallpaperBackground.qml` (VM or when `hyprpaper` is absent).
* **Session & D-Bus hygiene:** `scripts/start-shell.sh` exports Wayland/XDG variables to D-Bus, initializes missing theme caches atomically (`mktemp` + `mv` via `scripts/apply-theme.sh`), and starts `qs` without duplicate instances.
* **Low-overhead architecture:** The 9-page Settings window (`SettingsWindow.qml`) is loaded through `LazyLoader` (0 RAM/CPU when closed); wallpaper pickers use bounded `sourceSize` and `cache: false`; `SysMonService` polls `/proc/stat` and `/proc/meminfo` only while the Control Center is open.
* **System & privilege integration:** Native `Quickshell.Services.Polkit` agent, `WlSessionLock` + `PAM` (`system-auth`), optional Docker toggle (`DockerService.qml` using `systemctl --no-ask-password` with `pkexec` fallback), and a Polkit rule for `docker`/`wheel` group members.

## Hardware Profiles (`profiles/`)

`install.sh` links the detected profile to `~/.config/hypr/host.lua`:

| Profile | Detection | Key Adjustments & Services |
| :--- | :--- | :--- |
| **`vm`** | `systemd-detect-virt --vm` or virtual DRM driver | `QT_QUICK_BACKEND=software`, `GSK_RENDERER=cairo`, `no_hardware_cursors = 1`, `scale = 1` on `Virtual-1`; enables `vmtoolsd` and `vmware-vmblock-fuse` on VMware. |
| **`desktop`** | No VM detected and no battery | Native GPU acceleration, `vrr = 1`, `ddcutil` via `i2c` group + `i2c-dev` module; enables `bluetooth.service` only if `/sys/class/bluetooth/*` exists. |
| **`laptop`** | `/sys/class/power_supply/BAT*` present | Native GPU acceleration, `UPower`, `brightnessctl` via `video` group, touchpad (`natural_scroll` / `tap_to_click`); enables `bluetooth.service` and `power-profiles-daemon.service`. |

## Installation

### Prerequisites

* Base **Arch Linux** installation with `git` and `sudo` access.
* Optional AUR packages (e.g., `matugen` for Material You) are listed in `packages/aur-optional.txt` and **are not installed automatically** by `install.sh`.

### Deploy

```bash
git clone https://github.com/MaxiL-Dev/arch-quickshell-rice.git ~/arch-quickshell-rice
cd ~/arch-quickshell-rice
./install.sh
```

To override automatic hardware detection:

```bash
./install.sh --profile vm|desktop|laptop
```

### What `install.sh` Does

 1. Selects `vm`, `desktop`, or `laptop` (auto-detected or passed via `--profile`).
 2. Installs missing official packages via `sudo pacman -S --needed --noconfirm` from `packages/pacman-base.txt` and `packages/pacman-${PROFILE}.txt`.
 3. Marks repository scripts executable (`install.sh`, `scripts/*.sh`).
 4. Creates target directories, removes broken symlinks, and backs up conflicting files to `*.bak-YYYYMMDD-HHMMSS`.
 5. Symlinks `quickshell`, `hypr`, `foot`, and `gtk` into `$HOME` using `stow --no-folding --restow`.
 6. Symlinks `profiles/${PROFILE}.lua` to `~/.config/hypr/host.lua`.
 7. Initializes `~/.config/quickshell/settings.json` (only if missing), generates theme caches (`colors.json`, `foot-colors.ini`, `gtk4-colors.css`), and sets `color-scheme 'prefer-dark'` via `gsettings`.
 8. Adds the current user to `video` and `i2c` groups (if present), loads `i2c-dev` persistently (`/etc/modules-load.d/i2c-dev.conf`), and installs `/etc/polkit-1/rules.d/50-docker-quickshell.rules` (`0644`) so `docker`/`wheel` members can manage `docker.service` and `docker.socket` without repeated prompts.
 9. Enables `upower.service`, `NetworkManager.service` (skipped if `systemd-networkd` is active), and profile-specific services.
10. Migrates legacy `Hyprland` / `exec Hyprland` entries in shell login profiles to `exec start-hyprland` (with backup), or adds a `tty1` autostart block if no `display-manager.service` is enabled.

> **Notes:**
>
> * If `video` or `i2c` groups were added for the first time, log out and log back in (or reboot) for them to take effect.
> * Always launch manually using `start-hyprland` instead of `Hyprland`.
> * If you do not want passwordless Docker service control via Polkit, remove `/etc/polkit-1/rules.d/50-docker-quickshell.rules` after installation.

### Uninstall (Unstow)

```bash
cd ~/arch-quickshell-rice
stow --dir="$PWD/dotfiles" --target="$HOME" -D quickshell hypr foot gtk
rm -f ~/.config/hypr/host.lua ~/.config/gtk-4.0/gtk4-colors.css
```

## Shell Modules Overview

* **Dynamic Island (`modules/island/`):** Collapsible central clock pill with 2-click expansion (week strip → 6×7 monthly calendar), left media satellite (MPRIS/Spotify/YouTube), right status satellite (battery/workspaces/Wi-Fi), and **Game Mode** (`Super + Ctrl + G`, compact `26px` OLED bar).
* **Control Center (`modules/controlcenter/`):** Modular OLED panel with 4 quick toggles, sliders, Docker service toggle, live CPU/RAM monitor (`SysMonService`), notification list, and drill-down submenus (Wi-Fi, Bluetooth, per-app PipeWire Sound, Display).
* **System Views:** Live `DesktopEntries` launcher (`Super + R`), 2-step Power Menu (`Super + Escape`), OSD & toast notifications, native Polkit dialog (`PolkitView`), and `WlSessionLock` + PAM lock screen.
* **Live Settings (`modules/settings/`):** 9-page master-detail `FloatingWindow` (`Super + ,`) persisting to `~/.config/quickshell/settings.json`, including live `es`/`en` UI language switching (`core/I18n.qml`), drag-and-drop Control Center layout, keybind editor, and custom theme studio.
* **Theming (`themes/` + `scripts/apply-theme.sh`):** 10 built-in presets (`oled`, `catppuccin`, `everforest`, `gruvbox-material`, `horizon`, `industrial`, `kanagawa`, `nord`, `rose-pine`, `tokyo-night`) plus optional `matugen` (`material-you`), syncing Quickshell, `foot` (OLED translucent `#000000`), and GTK4/Libadwaita (`gtk4-colors.css`).

## Repository Layout

```text
.
├── install.sh                    # Idempotent installer (pacman, backups, Stow, Polkit, systemd, tty1)
├── dotfiles/                     # Stow packages (linked with --no-folding)
│   ├── foot/                     # foot terminal config
│   ├── gtk/                      # GTK4 / Libadwaita dark theme + dynamic color import
│   ├── hypr/                     # hyprland.lua (Hyprland >= 0.57)
│   └── quickshell/               # Qt6/QML shell (components/, config/, core/, modules/, services/)
├── packages/                     # pacman-base, pacman-{vm,desktop,laptop}, aur-optional
├── profiles/                     # Host-specific Lua configs (vm.lua, desktop.lua, laptop.lua)
├── scripts/
│   ├── apply-theme.sh            # Atomic theme & wallpaper generator (colors, foot, GTK4, lock blur)
│   └── start-shell.sh            # Session launcher (D-Bus env, hyprsunset, hyprpaper, single qs instance)
└── themes/                       # 10 JSON color presets
```

## Themes, Wallpapers & Reload

```bash
# Apply a built-in preset (updates colors.json, foot-colors.ini, and gtk4-colors.css)
./scripts/apply-theme.sh --theme tokyo-night

# Apply a wallpaper (hyprpaper on bare metal or VM fallback + lock screen blur)
./scripts/apply-theme.sh --wallpaper ~/Pictures/Wallpapers/wallpaper.jpg

# Cleanly restart Quickshell (no duplicates, re-detects VM vs bare metal)
./scripts/start-shell.sh --restart
```

Drop `.png`, `.jpg`, `.jpeg`, or `.webp` files into `~/Pictures/Wallpapers` to browse them with `Super + W`.

## Reference

<details> <summary><strong>Keybindings (<code>dotfiles/hypr/.config/hypr/hyprland.lua</code>)</strong></summary>

| Category | Shortcut | Action |
| :--- | :--- | :--- |
| **Apps / Shell** | `Super + Return` | Open terminal (`foot`) |
|  | `Super + E` | Open file manager (`nautilus`) |
|  | `Super + R` | Toggle Launcher |
|  | `Super + W` | Toggle Wallpaper picker |
|  | `Super + T` | Toggle Theme picker |
|  | `Super + ,` | Open Settings window |
|  | `Super + Ctrl + G` | Toggle Game Mode |
|  | `Super + L` | Lock screen |
|  | `Super + Escape` | Toggle Power Menu |
| **Windows** | `Super + Q` | Close active window |
|  | `Super + V` | Toggle floating |
|  | `Super + P` | Toggle pseudo-tiling |
|  | `Super + J` | Toggle split (`togglesplit`) |
| **Focus / Move / Resize** | `Super + Arrows` | Move focus |
|  | `Super + Shift + Arrows` | Swap window |
|  | `Super + -` / `Super + +` | Resize width (`±100px`) |
|  | `Super + Shift + -` / `+` | Resize height (`±100px`) |
| **Workspaces** | `Super + 1..9`, `Super + 0` | Switch to workspace `1..10` |
|  | `Super + Shift + 1..9`, `0` | Move window to workspace `1..10` |
|  | `Super + S` / `Super + Shift + S` | Toggle / move to special workspace `magic` |
| **Mouse / Touchpad** | `Super + Left` / `Right Click` | Drag / resize window |
|  | `Super + Scroll` / 3-finger swipe | Switch workspace |
| **Screenshots** | `Print` / `Shift + Print` | Full / region screenshot to clipboard (`hyprshot`) |
| **Media & Brightness** | `XF86AudioRaiseVolume` / `Lower` | Volume `±5%` (`wpctl`) |
|  | `XF86AudioMute` / `MicMute` | Toggle sink / mic mute (`wpctl`) |
|  | `XF86MonBrightnessUp` / `Down` | Brightness up / down (`qs ipc` with `brightnessctl` fallback) |
|  | `XF86AudioPlay` / `Pause` / `Next` / `Prev` | Media control (`playerctl`) |

</details>

<details> <summary><strong>IPC Endpoints (<code>core/IpcRouter.qml</code> & <code>DisplayService.qml</code>)</strong></summary>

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