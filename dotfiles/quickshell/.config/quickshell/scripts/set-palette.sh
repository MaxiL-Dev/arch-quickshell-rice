#!/usr/bin/env bash
set -euo pipefail

COLORS_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/colors.json"
mkdir -p "$(dirname "$COLORS_FILE")"

usage() {
  cat <<'EOF'
Uso:
  set-palette.sh --preset <catppuccin|gruvbox|nord|tokyo>
  set-palette.sh --wallpaper <ruta-imagen>
EOF
  exit 1
}

write_json() {
  local bg="$1" surf="$2" surf_alt="$3" fg="$4" sub="$5" acc="$6" ok="$7" warn="$8" urg="$9" brd="${10}"
  local tmp
  tmp="$(mktemp "${COLORS_FILE}.XXXXXX")"
  cat > "$tmp" <<EOF
{
  "background": "$bg",
  "surface": "$surf",
  "surfaceAlt": "$surf_alt",
  "foreground": "$fg",
  "subtext": "$sub",
  "accent": "$acc",
  "success": "$ok",
  "warning": "$warn",
  "urgent": "$urg",
  "border": "$brd"
}
EOF
  mv "$tmp" "$COLORS_FILE"
  echo "Paleta actualizada en $COLORS_FILE"
}

[[ $# -ge 2 ]] || usage

case "$1" in
  --preset)
    case "$2" in
      catppuccin)
        write_json "#1e1e2e" "#313244" "#45475a" "#cdd6f4" "#a6adc8" "#89b4fa" "#a6e3a1" "#f9e2af" "#f38ba8" "#585b70"
        ;;
      gruvbox)
        write_json "#282828" "#3c3836" "#504945" "#ebdbb2" "#a89984" "#83a598" "#b8bb26" "#fabd2f" "#fb4934" "#665c54"
        ;;
      nord)
        write_json "#2e3440" "#3b4252" "#434c5e" "#eceff4" "#d8dee9" "#88c0d0" "#a3be8c" "#ebcb8b" "#bf616a" "#4c566a"
        ;;
      tokyo)
        write_json "#1a1b26" "#24283b" "#3b4261" "#c0caf5" "#9aa5ce" "#7aa2f7" "#9ece6a" "#e0af68" "#f7768e" "#414868"
        ;;
      *)
        echo "Preset desconocido: $2"; usage
        ;;
    esac
    ;;
  --wallpaper)
    img="$2"
    [[ -f "$img" ]] || { echo "No existe la imagen: $img"; exit 1; }
    if command -v matugen >/dev/null 2>&1; then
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
      }' > "${COLORS_FILE}.tmp" && mv "${COLORS_FILE}.tmp" "$COLORS_FILE"
    elif command -v wal >/dev/null 2>&1; then
      wal -n -q -i "$img"
      jq '{
        background: .special.background,
        surface: .colors.color0,
        surfaceAlt: .colors.color8,
        foreground: .special.foreground,
        subtext: .colors.color7,
        accent: .colors.color4,
        success: .colors.color2,
        warning: .colors.color3,
        urgent: .colors.color1,
        border: .colors.color8
      }' "${XDG_CACHE_HOME:-$HOME/.cache}/wal/colors.json" > "${COLORS_FILE}.tmp" && mv "${COLORS_FILE}.tmp" "$COLORS_FILE"
    else
      echo "Instalá matugen o python-pywal para extraer paletas desde imágenes, o usá --preset."
      exit 1
    fi
    ;;
  *)
    usage
    ;;
esac
