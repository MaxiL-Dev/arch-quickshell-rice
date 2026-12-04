#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_SUFFIX="bak-$(date +%Y%m%d-%H%M%S)"
PROFILE=""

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

# 1. Autodetección de entorno
if [[ -z "$PROFILE" ]]; then
  if systemd-detect-virt --quiet; then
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

# 3. Backup seguro solo si existe una carpeta/archivo real (no symlink al repo)
backup_if_real() {
  local target="$1"
  [[ -e "$target" && ! -L "$target" ]] || return 0
  case "$(realpath "$target")" in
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

backup_if_real "$HOME/.config/hypr/hyprland.lua"
backup_if_real "$HOME/.config/quickshell/shell.qml"
backup_if_real "$HOME/.config/foot/foot.ini"
backup_if_real "$HOME/.config/gtk-4.0/settings.ini"
backup_if_real "$HOME/.config/gtk-4.0/gtk.css"

# 4. Enlazado con GNU Stow (--no-folding evita ensuciar el repo con host.lua/settings.json)
echo "==> Desplegando dotfiles con Stow..."
stow --no-folding --dir="$REPO_DIR/dotfiles" --target="$HOME" --restow quickshell hypr foot gtk

# 5. Vincular el perfil de hardware para Hyprland
ln -sfn "$REPO_DIR/profiles/${PROFILE}.lua" "$HOME/.config/hypr/host.lua"

# 6. Inicializar configuración y paleta por defecto si no existen
if [[ ! -f "$HOME/.config/quickshell/settings.json" ]]; then
  reduced="false"
  cat > "$HOME/.config/quickshell/settings.json" <<EOF
{
  "activeTheme": "oled",
  "alwaysShowMediaPill": true,
  "collapsedHeight": 34,
  "collapsedWidth": 92,
  "cornerRadius": 17,
  "edgeGap": 8,
  "expandedHeight": 380,
  "expandedRadius": 24,
  "gameMode": false,
  "innerPadding": 12,
  "launcherRowHeight": 54,
  "launcherVisibleRows": 6,
  "launcherWidth": 460,
  "notchMode": false,
  "reducedMotion": ${reduced},
  "showStatusIcons": true,
  "stageLiftOnHover": true
}
EOF
fi

if [[ ! -f "$HOME/.cache/quickshell/colors.json" ]] || [[ ! -f "$HOME/.cache/quickshell/foot-colors.ini" ]] || [[ ! -f "$HOME/.cache/quickshell/gtk4-colors.css" ]]; then
  bash "$REPO_DIR/scripts/apply-theme.sh" --theme oled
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

ensure_service() {
  local svc="$1"
  if ! systemctl is-enabled --quiet "$svc" || ! systemctl is-active --quiet "$svc"; then
    sudo systemctl enable --now "$svc"
  fi
}

# 7. Permisos no destructivos para brillo (video para brightnessctl, i2c-dev / i2c para ddcutil)
echo "==> Configurando permisos de brillo y DDC/CI..."
add_group_if_exists() {
  local grp="$1"
  if getent group "$grp" >/dev/null 2>&1 && ! id -nG "$USER" | grep -qw "$grp"; then
    sudo usermod -aG "$grp" "$USER" || true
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

# 8. Habilitar servicios según perfil
echo "==> Habilitando servicios..."
ensure_service upower.service

if [[ "$PROFILE" == "vm" ]]; then
  ensure_service vmtoolsd.service
  ensure_service vmware-vmblock-fuse.service
elif [[ "$PROFILE" == "laptop" ]]; then
  ensure_service bluetooth.service
  ensure_service power-profiles-daemon.service
fi

echo "==> Listo. Iniciá Hyprland (o ejecutá 'hyprctl reload') para levantar Quickshell."
