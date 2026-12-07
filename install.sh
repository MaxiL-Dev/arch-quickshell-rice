#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_SUFFIX="bak-$(date +%Y%m%d-%H%M%S)"
PROFILE=""
GROUPS_CHANGED=0

usage() {
  echo "Uso: ./install.sh [--profile vm|desktop|laptop]"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)
      [[ $# -ge 2 ]] || usage
      PROFILE="$2"
      shift 2
      ;;
    -h|--help) usage ;;
    *) echo "Opción desconocida: $1"; usage ;;
  esac
done

is_vm_host() {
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
  return 1
}

# 1. Autodetección de entorno
if [[ -z "$PROFILE" ]]; then
  if is_vm_host; then
    PROFILE="vm"
  elif compgen -G "/sys/class/power_supply/BAT*" > /dev/null; then
    PROFILE="laptop"
  else
    PROFILE="desktop"
  fi
fi
echo "==> Perfil seleccionado: $PROFILE"
case "$PROFILE" in
  vm|desktop|laptop) ;;
  *) echo "Perfil inválido: $PROFILE"; usage ;;
esac

# 2. Instalación idempotente de paquetes
install_pkg_list() {
  local file="$1"
  [[ -f "$file" ]] || return 0
  mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$file" || true)
  local missing=()
  local pkg
  for pkg in "${pkgs[@]}"; do
    pacman -Qq "$pkg" &>/dev/null || missing+=("$pkg")
  done
  if (( ${#missing[@]} > 0 )); then
    sudo pacman -S --needed --noconfirm "${missing[@]}"
  fi
}

echo "==> Instalando paquetes base y de perfil..."
install_pkg_list "$REPO_DIR/packages/pacman-base.txt"
install_pkg_list "$REPO_DIR/packages/pacman-${PROFILE}.txt"

# 3. Permisos ejecutables en scripts del repositorio
chmod +x "$REPO_DIR/install.sh" "$REPO_DIR/scripts/"*.sh

# 4. Backup seguro (real o symlink ajeno) y limpieza de symlinks rotos
backup_if_conflict() {
  local target="$1"
  if [[ -L "$target" && ! -e "$target" ]]; then
    echo "==> Eliminando symlink roto: $target"
    rm -f "$target"
    return 0
  fi
  [[ -e "$target" || -L "$target" ]] || return 0
  case "$(realpath "$target" 2>/dev/null || true)" in
    "$REPO_DIR"|"$REPO_DIR"/*) return 0 ;;
  esac
  echo "==> Respaldando $target -> ${target}.${BACKUP_SUFFIX}"
  mv "$target" "${target}.${BACKUP_SUFFIX}"
}

mkdir -p \
  "$HOME/.config/hypr" \
  "$HOME/.config/quickshell" \
  "$HOME/.config/foot" \
  "$HOME/.config/gtk-4.0" \
  "$HOME/.cache/quickshell" \
  "$HOME/Pictures/Wallpapers"

for pkg in quickshell hypr foot gtk; do
  [[ -d "$REPO_DIR/dotfiles/$pkg" ]] || continue
  while IFS= read -r -d '' src_file; do
    rel_path="${src_file#"$REPO_DIR/dotfiles/$pkg/"}"
    dest_path="$HOME/$rel_path"
    mkdir -p "$(dirname "$dest_path")"
    backup_if_conflict "$dest_path"
  done < <(find "$REPO_DIR/dotfiles/$pkg" -type f -print0)
done

# Limpiar cualquier symlink roto remanente en carpetas gestionadas
for dir in "$HOME/.config/hypr" "$HOME/.config/quickshell" "$HOME/.config/foot" "$HOME/.config/gtk-4.0"; do
  [[ -d "$dir" ]] && find "$dir" -xtype l -delete || true
done

# 5. Enlazado con GNU Stow (--no-folding evita ensuciar el repo con host.lua/settings.json)
echo "==> Desplegando dotfiles con Stow..."
stow --no-folding --dir="$REPO_DIR/dotfiles" --target="$HOME" --restow quickshell hypr foot gtk

# 6. Vincular el perfil de hardware para Hyprland
ln -sfn "$REPO_DIR/profiles/${PROFILE}.lua" "$HOME/.config/hypr/host.lua"

# 7. Inicializar configuración y paleta por defecto si no existen
if [[ ! -f "$HOME/.config/quickshell/settings.json" ]]; then
  cat > "$HOME/.config/quickshell/settings.json" <<'EOF'
{
  "activeTheme": "oled",
  "expandedHeight": 380,
  "gameMode": false,
  "gameModeBarHeight": 26,
  "gameModeClusterGap": 6,
  "gameModeIconScale": 0.74,
  "gameModePopupGap": 8,
  "innerPadding": 12,
  "islandCollapsedRadius": 17,
  "islandCollapsedWidth": 96,
  "islandExpandedRadius": 26,
  "islandHeight": 34,
  "islandSatelliteGap": 8,
  "islandScale": 1.0,
  "islandTopGap": 10,
  "launcherRowHeight": 54,
  "launcherVisibleRows": 6,
  "launcherWidth": 460,
  "notchMode": false,
  "reducedMotion": false,
  "showLeftSatellite": true,
  "showRightSatellite": true,
  "showStatusIcons": true,
  "showVinylCover": true,
  "stageLiftOnHover": true
}
EOF
fi

active_theme="oled"
if [[ -f "$HOME/.config/quickshell/settings.json" ]] && command -v jq >/dev/null 2>&1; then
  parsed_theme="$(jq -r '.activeTheme // "oled"' "$HOME/.config/quickshell/settings.json" 2>/dev/null || true)"
  if [[ -n "$parsed_theme" && "$parsed_theme" != "null" ]]; then
    active_theme="$parsed_theme"
  fi
fi

if [[ ! -f "$HOME/.cache/quickshell/colors.json" ]] || [[ ! -f "$HOME/.cache/quickshell/foot-colors.ini" ]] || [[ ! -f "$HOME/.cache/quickshell/gtk4-colors.css" ]]; then
  bash "$REPO_DIR/scripts/apply-theme.sh" --theme "$active_theme" || bash "$REPO_DIR/scripts/apply-theme.sh" --theme oled
fi
ln -sfn "$HOME/.cache/quickshell/gtk4-colors.css" "$HOME/.config/gtk-4.0/gtk4-colors.css"

# Persistir esquema oscuro global para GTK4 / Libadwaita
if command -v gsettings >/dev/null 2>&1; then
  if [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
  elif command -v dbus-run-session >/dev/null 2>&1; then
    dbus-run-session -- gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
  fi
fi

if [[ -f "$REPO_DIR/wallpapers/default-oled.jpg" ]] && [[ -z "$(find "$HOME/Pictures/Wallpapers" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print -quit)" ]]; then
  cp "$REPO_DIR/wallpapers/default-oled.jpg" "$HOME/Pictures/Wallpapers/default-oled.jpg"
fi

if [[ ! -f "$HOME/.cache/quickshell/current-wallpaper" ]] || [[ ! -f "$(cat "$HOME/.cache/quickshell/current-wallpaper" 2>/dev/null || true)" ]]; then
  if [[ -f "$HOME/Pictures/Wallpapers/default-oled.jpg" ]]; then
    bash "$REPO_DIR/scripts/apply-theme.sh" --wallpaper "$HOME/Pictures/Wallpapers/default-oled.jpg"
  fi
fi

# 8. Permisos no destructivos para brillo (video para brightnessctl, i2c-dev / i2c para ddcutil)
echo "==> Configurando permisos de brillo y DDC/CI..."
add_group_if_exists() {
  local grp="$1"
  local current_user="${USER:-$(id -un)}"
  if getent group "$grp" >/dev/null 2>&1 && ! id -nG "$current_user" | grep -qw "$grp"; then
    sudo usermod -aG "$grp" "$current_user" && GROUPS_CHANGED=1 || true
  fi
}

add_group_if_exists video
add_group_if_exists i2c

if [[ ! -f /etc/modules-load.d/i2c-dev.conf ]] || ! grep -qxF "i2c-dev" /etc/modules-load.d/i2c-dev.conf; then
  echo "i2c-dev" | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null || true
fi
if ! lsmod | grep -qw "i2c_dev"; then
  sudo modprobe i2c-dev >/dev/null 2>&1 || true
fi

# 9. Habilitar servicios según perfil
ensure_service() {
  local svc="$1"
  systemctl list-unit-files "$svc" &>/dev/null || return 0
  if ! systemctl is-enabled --quiet "$svc" || ! systemctl is-active --quiet "$svc"; then
    sudo systemctl enable --now "$svc" || true
  fi
}

echo "==> Habilitando servicios..."
ensure_service upower.service
if ! systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
  ensure_service NetworkManager.service
fi

if [[ "$PROFILE" == "vm" ]]; then
  if [[ "$(systemd-detect-virt 2>/dev/null || true)" == "vmware" ]]; then
    ensure_service vmtoolsd.service
    ensure_service vmware-vmblock-fuse.service
  fi
elif [[ "$PROFILE" == "laptop" ]]; then
  ensure_service bluetooth.service
  ensure_service power-profiles-daemon.service
elif [[ "$PROFILE" == "desktop" ]] && compgen -G "/sys/class/bluetooth/*" > /dev/null; then
  ensure_service bluetooth.service
fi

if (( GROUPS_CHANGED == 1 )); then
  echo "==> Se agregaron grupos (video/i2c). Cerrá e iniciá sesión nuevamente para aplicarlos."
fi
echo "==> Listo. Iniciá Hyprland (o ejecutá 'scripts/start-shell.sh --restart') para levantar Quickshell."
