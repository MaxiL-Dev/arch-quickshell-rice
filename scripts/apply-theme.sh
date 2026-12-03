#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
THEMES_DIR="$REPO_DIR/themes"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
COLORS_FILE="$CACHE_DIR/colors.json"
FOOT_COLORS="$CACHE_DIR/foot-colors.ini"
WALLPAPER_CACHE="$CACHE_DIR/current-wallpaper"

mkdir -p "$CACHE_DIR"

usage() {
  cat <<'EOF'
Uso:
  apply-theme.sh --theme <nombre|material-you>
  apply-theme.sh --wallpaper <ruta-imagen>
EOF
  exit 1
}

strip_hash() {
  echo "${1#\#}"
}

sync_targets_from_colors() {
  local bg surf surf_alt fg sub acc ok warn urg brd
  bg="$(jq -r '.background // "#000000"' "$COLORS_FILE")"
  surf="$(jq -r '.surface // "#141416"' "$COLORS_FILE")"
  surf_alt="$(jq -r '.surfaceAlt // "#1F1F23"' "$COLORS_FILE")"
  fg="$(jq -r '.foreground // "#EAE3D2"' "$COLORS_FILE")"
  sub="$(jq -r '.subtext // "#9C968B"' "$COLORS_FILE")"
  acc="$(jq -r '.accent // "#4FD1A5"' "$COLORS_FILE")"
  ok="$(jq -r '.success // "#4FD1A5"' "$COLORS_FILE")"
  warn="$(jq -r '.warning // "#D8B979"' "$COLORS_FILE")"
  urg="$(jq -r '.urgent // "#D96B6B"' "$COLORS_FILE")"
  brd="$(jq -r '.border // "#262626"' "$COLORS_FILE")"

  local tmp_foot
  tmp_foot="$(mktemp "${FOOT_COLORS}.XXXXXX")"
  cat > "$tmp_foot" <<EOF
[colors-dark]
background=$(strip_hash "$bg")
foreground=$(strip_hash "$fg")
regular0=$(strip_hash "$surf")
regular1=$(strip_hash "$urg")
regular2=$(strip_hash "$ok")
regular3=$(strip_hash "$warn")
regular4=$(strip_hash "$acc")
regular5=$(strip_hash "$acc")
regular6=$(strip_hash "$ok")
regular7=$(strip_hash "$sub")
bright0=$(strip_hash "$surf_alt")
bright1=$(strip_hash "$urg")
bright2=$(strip_hash "$ok")
bright3=$(strip_hash "$warn")
bright4=$(strip_hash "$acc")
bright5=$(strip_hash "$acc")
bright6=$(strip_hash "$ok")
bright7=$(strip_hash "$fg")
EOF
  mv "$tmp_foot" "$FOOT_COLORS"

  if command -v hyprctl >/dev/null 2>&1; then
    local acc_hex brd_hex
    acc_hex="$(strip_hash "$acc")"
    brd_hex="$(strip_hash "$brd")"
    # Hyprland >= 0.57 uses Lua eval; fallback to keyword batch on older versions
    if ! hyprctl eval "hl.config({ general = { col = { active_border = \"rgb(${acc_hex})\", inactive_border = \"rgba(${brd_hex}aa)\" } } })" >/dev/null 2>&1; then
      hyprctl --batch "keyword general:col.active_border rgb(${acc_hex}) ; keyword general:col.inactive_border rgba(${brd_hex}aa)" >/dev/null 2>&1 || true
    fi
  fi
}

apply_wallpaper_img() {
  local img="$1"
  [[ -f "$img" ]] || { echo "No existe la imagen: $img"; exit 1; }
  printf '%s' "$img" > "$WALLPAPER_CACHE"

  if command -v swww >/dev/null 2>&1 && pgrep -x swww-daemon >/dev/null 2>&1; then
    swww img "$img" --transition-type grow --transition-fps 60 >/dev/null 2>&1 || true
  elif command -v hyprpaper >/dev/null 2>&1; then
    if ! pgrep -x hyprpaper >/dev/null 2>&1; then
      if command -v hyprctl >/dev/null 2>&1 && hyprctl instances >/dev/null 2>&1; then
        hyprctl dispatch 'hl.dsp.exec_cmd("hyprpaper")' >/dev/null 2>&1 || true
      else
        nohup hyprpaper >/dev/null 2>&1 &
      fi
      local i
      for i in 1 2 3 4 5 6 7 8 9 10; do
        hyprctl hyprpaper listactive >/dev/null 2>&1 && break
        sleep 0.2
      done
    fi
    # hyprpaper >= 0.8 uses `wallpaper ",<path>"` directly; fallback to preload+wallpaper for older versions
    if ! hyprctl hyprpaper wallpaper ",$img" >/dev/null 2>&1; then
      hyprctl hyprpaper preload "$img" >/dev/null 2>&1 || true
      hyprctl hyprpaper wallpaper ",$img" >/dev/null 2>&1 || true
    fi
  fi
}

[[ $# -ge 1 ]] || usage

if [[ $# -eq 1 && "$1" != -* ]]; then
  set -- --theme "$1"
fi

[[ $# -ge 2 ]] || usage

case "$1" in
  --theme)
    theme_id="$2"
    if [[ "$theme_id" == "material-you" ]]; then
      if ! command -v matugen >/dev/null 2>&1; then
        echo "matugen no está instalado"
        exit 1
      fi
      if [[ -f "$WALLPAPER_CACHE" ]] && [[ -f "$(cat "$WALLPAPER_CACHE")" ]]; then
        img="$(cat "$WALLPAPER_CACHE")"
      else
        echo "No hay wallpaper activo para generar Material You"
        exit 1
      fi
      tmp_json="$(mktemp "${COLORS_FILE}.XXXXXX")"
      matugen image "$img" -j hex | jq '{
        background: .colors.dark.surface,
        surface: .colors.dark.surface_container,
        surfaceAlt: .colors.dark.surface_container_high,
        foreground: .colors.dark.on_surface,
        subtext: .colors.dark.on_surface_variant,
        accent: .colors.dark.primary,
        success: .colors.dark.tertiary,
        warning: .colors.dark.secondary,
        urgent: .colors.dark.error,
        border: .colors.dark.outline
      }' > "$tmp_json"
      mv "$tmp_json" "$COLORS_FILE"
    else
      theme_file="$THEMES_DIR/${theme_id}.json"
      [[ -f "$theme_file" ]] || { echo "Tema no encontrado: $theme_file"; exit 1; }
      tmp_json="$(mktemp "${COLORS_FILE}.XXXXXX")"
      jq 'del(.id, .name)' "$theme_file" > "$tmp_json"
      mv "$tmp_json" "$COLORS_FILE"
    fi
    sync_targets_from_colors
    echo "Tema aplicado: $theme_id"
    ;;
  --wallpaper)
    img="$2"
    apply_wallpaper_img "$img"
    if command -v matugen >/dev/null 2>&1; then
      if [[ -f "$HOME/.config/quickshell/settings.json" ]] && [[ "$(jq -r '.activeTheme // ""' "$HOME/.config/quickshell/settings.json")" == "material-you" ]]; then
        "$0" --theme material-you
      fi
    fi
    echo "Wallpaper aplicado: $img"
    ;;
  *)
    usage
    ;;
esac
