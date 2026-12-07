#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CURRENT_USER="${USER:-$(id -un)}"

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
GTK4_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0"
WALLPAPERS_DIR="$HOME/Pictures/Wallpapers"
SETTINGS_FILE="$CONFIG_DIR/settings.json"
COLORS_FILE="$CACHE_DIR/colors.json"
FOOT_COLORS="$CACHE_DIR/foot-colors.ini"
GTK4_COLORS="$CACHE_DIR/gtk4-colors.css"
WALLPAPER_CACHE="$CACHE_DIR/current-wallpaper"
LOCK_WALLPAPER="$CACHE_DIR/lock-wallpaper.jpg"
HYPRPAPER_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprpaper.conf"

RESTART_QS=0
for arg in "$@"; do
  case "$arg" in
    --restart|--reload) RESTART_QS=1 ;;
    -h|--help)
      echo "Uso: start-shell.sh [--restart]"
      exit 0
      ;;
    *)
      echo "Opción desconocida: $arg" >&2
      exit 1
      ;;
  esac
done

mkdir -p "$CACHE_DIR" "$CONFIG_DIR" "$GTK4_CONFIG_DIR" "$WALLPAPERS_DIR"

# 1. Exportar variables de sesión Wayland / XDG a D-Bus y systemd --user (portales XDG)
if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
  export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-Hyprland}"
  export XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-wayland}"
  export XDG_SESSION_DESKTOP="${XDG_SESSION_DESKTOP:-Hyprland}"
  if command -v dbus-update-activation-environment >/dev/null 2>&1; then
    dbus-update-activation-environment --systemd \
      WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP >/dev/null 2>&1 || true
  fi
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user import-environment \
      WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP >/dev/null 2>&1 || true
  fi
fi

# 2. Inicialización segura de tema y caché antes de levantar Quickshell / foot / Nautilus
theme_id="oled"
if [[ -f "$SETTINGS_FILE" ]] && command -v jq >/dev/null 2>&1; then
  parsed_theme="$(jq -r '.activeTheme // "oled"' "$SETTINGS_FILE" 2>/dev/null || true)"
  if [[ -n "$parsed_theme" && "$parsed_theme" != "null" ]]; then
    theme_id="$parsed_theme"
  fi
fi

if [[ ! -f "$COLORS_FILE" || ! -f "$FOOT_COLORS" || ! -f "$GTK4_COLORS" || ! -L "$GTK4_CONFIG_DIR/gtk4-colors.css" ]]; then
  if [[ -f "$REPO_DIR/scripts/apply-theme.sh" ]]; then
    bash "$REPO_DIR/scripts/apply-theme.sh" --theme "$theme_id" >/dev/null 2>&1 || \
      bash "$REPO_DIR/scripts/apply-theme.sh" --theme oled >/dev/null 2>&1 || true
  fi
fi

# 3. Detección inteligente: solo exportar QT_QUICK_BACKEND=software en VM o renderer por software
is_software_env() {
  if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt --vm --quiet; then
    return 0
  fi
  local drv_link drv_name
  for drv_link in /sys/class/drm/card*/device/driver; do
    [[ -e "$drv_link" ]] || continue
    drv_name="$(basename "$(readlink -f "$drv_link" 2>/dev/null || true)" 2>/dev/null || true)"
    case "$drv_name" in
      vmwgfx|bochs-drm|qxl|vboxvideo|simpledrm|hyperv_drm) return 0 ;;
    esac
  done
  if command -v glxinfo >/dev/null 2>&1; then
    if glxinfo -B 2>/dev/null | grep -qiE "llvmpipe|softpipe|svga|vmware"; then
      return 0
    fi
  fi
  return 1
}

USE_SOFTWARE=0
if is_software_env; then
  USE_SOFTWARE=1
fi

# 4. Wallpaper persistido y pre-renderizado de desenfoque para Lock Screen
wp=""
if [[ -f "$WALLPAPER_CACHE" ]]; then
  wp="$(cat "$WALLPAPER_CACHE" 2>/dev/null || true)"
fi
if [[ -z "$wp" || ! -f "$wp" ]]; then
  first_wp="$(find "$WALLPAPERS_DIR" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | LC_ALL=C sort | head -n 1 || true)"
  if [[ -n "$first_wp" && -f "$first_wp" ]]; then
    wp="$first_wp"
    printf '%s' "$wp" > "$WALLPAPER_CACHE"
  fi
fi

if [[ -n "$wp" && -f "$wp" ]]; then
  mkdir -p "$(dirname "$HYPRPAPER_CONF")"
  printf 'splash = false\n\nwallpaper {\n    monitor =\n    path = %s\n    fit_mode = cover\n}\n' "$wp" > "$HYPRPAPER_CONF"
  if [[ ! -f "$LOCK_WALLPAPER" && -f "$REPO_DIR/scripts/apply-theme.sh" ]]; then
    nohup bash "$REPO_DIR/scripts/apply-theme.sh" --lock-blur "$wp" >/dev/null 2>&1 </dev/null &
  fi
fi

# 5. Servicios de sesión: hyprsunset y hyprpaper (en hardware real; VM usa WallpaperBackground.qml)
if command -v hyprsunset >/dev/null 2>&1 && ! pgrep -u "$CURRENT_USER" -x hyprsunset >/dev/null 2>&1; then
  nohup hyprsunset >/dev/null 2>&1 </dev/null &
fi

if [[ "$USE_SOFTWARE" -eq 0 ]] && command -v hyprpaper >/dev/null 2>&1; then
  if ! pgrep -u "$CURRENT_USER" -x hyprpaper >/dev/null 2>&1; then
    hp_sock="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.hyprpaper.sock"
    [[ -S "$hp_sock" ]] && rm -f "$hp_sock" || true
    nohup hyprpaper >/dev/null 2>&1 </dev/null &
    for _ in $(seq 1 20); do
      [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" && -S "$hp_sock" ]] && break
      pgrep -u "$CURRENT_USER" -x hyprpaper >/dev/null 2>&1 || break
      sleep 0.1
    done
    if [[ -n "$wp" && -f "$wp" ]] && pgrep -u "$CURRENT_USER" -x hyprpaper >/dev/null 2>&1; then
      timeout 2 hyprctl hyprpaper wallpaper ",$wp" >/dev/null 2>&1 || true
    fi
  fi
fi

# 6. Lanzamiento de Quickshell evitando instancias duplicadas (PolkitAgent integrado en QML)
if [[ "$RESTART_QS" -eq 1 ]]; then
  pkill -u "$CURRENT_USER" -x qs >/dev/null 2>&1 || true
  pkill -u "$CURRENT_USER" -x quickshell >/dev/null 2>&1 || true
  for _ in $(seq 1 20); do
    if ! pgrep -u "$CURRENT_USER" -x qs >/dev/null 2>&1 && ! pgrep -u "$CURRENT_USER" -x quickshell >/dev/null 2>&1; then
      break
    fi
    sleep 0.1
  done
fi

if ! pgrep -u "$CURRENT_USER" -x qs >/dev/null 2>&1 && ! pgrep -u "$CURRENT_USER" -x quickshell >/dev/null 2>&1; then
  if [[ "$USE_SOFTWARE" -eq 1 ]]; then
    nohup env QT_QUICK_BACKEND=software qs >/dev/null 2>&1 </dev/null &
  else
    nohup env -u QT_QUICK_BACKEND qs >/dev/null 2>&1 </dev/null &
  fi
fi
