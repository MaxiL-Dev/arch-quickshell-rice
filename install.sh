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

# 3. Backup seguro solo si existe una carpeta/archivo real (no symlink)
backup_if_real() {
  local target="$1"
  [[ -e "$target" && ! -L "$target" ]] || return 0
  case "$(realpath "$target")" in
    "$REPO_DIR"|"$REPO_DIR"/*) return 0 ;;
  esac
  echo "==> Respaldando $target -> ${target}.${BACKUP_SUFFIX}"
  mv "$target" "${target}.${BACKUP_SUFFIX}"
}

mkdir -p "$HOME/.config/hypr" "$HOME/.config/quickshell" "$HOME/.cache/quickshell"
[[ -f "$HOME/.cache/quickshell/colors.json" ]] || echo '{}' > "$HOME/.cache/quickshell/colors.json"

backup_if_real "$HOME/.config/hypr/hyprland.lua"
backup_if_real "$HOME/.config/quickshell/shell.qml"

# 4. Enlazado con GNU Stow (--no-folding evita ensuciar el repo con host.lua)
echo "==> Desplegando dotfiles con Stow..."
stow --no-folding --dir="$REPO_DIR/dotfiles" --target="$HOME" --restow quickshell hypr

# 5. Vincular el perfil de hardware para Hyprland
ln -sfn "$REPO_DIR/profiles/${PROFILE}.lua" "$HOME/.config/hypr/host.lua"

ensure_service() {
  local svc="$1"
  if ! systemctl is-enabled --quiet "$svc" || ! systemctl is-active --quiet "$svc"; then
    sudo systemctl enable --now "$svc"
  fi
}

# 6. Habilitar servicios según perfil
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
