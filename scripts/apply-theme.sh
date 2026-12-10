#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
THEMES_DIR="$REPO_DIR/themes"
USER_THEMES_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/themes"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
HYPR_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
GTK4_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0"
COLORS_FILE="$CACHE_DIR/colors.json"
FOOT_COLORS="$CACHE_DIR/foot-colors.ini"
GTK4_COLORS="$CACHE_DIR/gtk4-colors.css"
WALLPAPER_CACHE="$CACHE_DIR/current-wallpaper"
LOCK_WALLPAPER="$CACHE_DIR/lock-wallpaper.jpg"
HYPRPAPER_CONF="$HYPR_CONFIG_DIR/hyprpaper.conf"

mkdir -p "$CACHE_DIR" "$HYPR_CONFIG_DIR" "$GTK4_CONFIG_DIR"

usage() {
  cat <<'EOF'
Uso:
  apply-theme.sh --theme <nombre|material-you>
  apply-theme.sh --wallpaper <ruta-imagen> [--no-blur]
  apply-theme.sh --lock-blur <ruta-imagen>
EOF
  exit 1
}

strip_hash() {
  echo "${1#\#}"
}

darken_hex() {
  local hex="${1#\#}"
  if [[ ! "$hex" =~ ^[0-9a-fA-F]{6}$ ]]; then
    echo "#0A0A0A"
    return
  fi
  local r=$(( 16#${hex:0:2} / 2 ))
  local g=$(( 16#${hex:2:2} / 2 ))
  local b=$(( 16#${hex:4:2} / 2 ))
  printf '#%02x%02x%02x\n' "$r" "$g" "$b"
}

sync_targets_from_colors() {
  local surf surf_alt fg sub acc acc_fg ok warn urg sidebar_bg
  surf="$(jq -r '.surface // "#141416"' "$COLORS_FILE")"
  surf_alt="$(jq -r '.surfaceAlt // "#1F1F23"' "$COLORS_FILE")"
  fg="$(jq -r '.fg // .foreground // "#EAE3D2"' "$COLORS_FILE")"
  sub="$(jq -r '.fgMuted // .subtext // "#9C968B"' "$COLORS_FILE")"
  acc="$(jq -r '.accent // "#4FD1A5"' "$COLORS_FILE")"
  acc_fg="$(jq -r '.accentFg // "#000000"' "$COLORS_FILE")"
  ok="$(jq -r '.success // "#4FD1A5"' "$COLORS_FILE")"
  warn="$(jq -r '.warning // "#D8B979"' "$COLORS_FILE")"
  urg="$(jq -r '.urgent // "#D96B6B"' "$COLORS_FILE")"
  sidebar_bg="$(darken_hex "$surf")"

  local tmp_foot
  tmp_foot="$(mktemp "${FOOT_COLORS}.XXXXXX")"
  cat > "$tmp_foot" <<EOF
[colors-dark]
background=000000
foreground=$(strip_hash "$fg")
cursor=$(strip_hash "$acc_fg") $(strip_hash "$acc")
selection-foreground=$(strip_hash "$fg")
selection-background=$(strip_hash "$surf_alt")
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

  local tmp_gtk4
  tmp_gtk4="$(mktemp "${GTK4_COLORS}.XXXXXX")"
  cat > "$tmp_gtk4" <<EOF
/* Generado automáticamente por scripts/apply-theme.sh - no editar manualmente */
:root {
  --window-bg-color: #000000;
  --view-bg-color: #000000;
  --headerbar-bg-color: #000000;
  --headerbar-backdrop-color: #000000;

  --sidebar-bg-color: ${sidebar_bg};
  --secondary-sidebar-bg-color: ${sidebar_bg};
  --sidebar-backdrop-color: ${sidebar_bg};
  --secondary-sidebar-backdrop-color: ${sidebar_bg};

  --card-bg-color: ${surf};
  --popover-bg-color: ${surf};
  --dialog-bg-color: ${surf};

  --window-fg-color: ${fg};
  --view-fg-color: ${fg};
  --headerbar-fg-color: ${fg};
  --sidebar-fg-color: ${fg};
  --secondary-sidebar-fg-color: ${fg};
  --card-fg-color: ${fg};
  --popover-fg-color: ${fg};
  --dialog-fg-color: ${fg};

  --accent-bg-color: ${acc};
  --accent-color: ${acc};
  --accent-fg-color: ${acc_fg};

  --destructive-bg-color: ${urg};
  --destructive-color: ${urg};
  --destructive-fg-color: ${acc_fg};
  --error-color: ${urg};
  --warning-color: ${warn};
  --success-color: ${ok};

  --shade-color: rgba(0, 0, 0, 0.35);
  --card-shade-color: rgba(0, 0, 0, 0);
  --headerbar-shade-color: rgba(0, 0, 0, 0);
  --sidebar-shade-color: rgba(0, 0, 0, 0);
  --border-opacity: 0;
}

@define-color window_bg_color #000000;
@define-color view_bg_color #000000;
@define-color headerbar_bg_color #000000;
@define-color headerbar_backdrop_color #000000;
@define-color sidebar_bg_color ${sidebar_bg};
@define-color secondary_sidebar_bg_color ${sidebar_bg};
@define-color card_bg_color ${surf};
@define-color popover_bg_color ${surf};
@define-color dialog_bg_color ${surf};
@define-color window_fg_color ${fg};
@define-color view_fg_color ${fg};
@define-color headerbar_fg_color ${fg};
@define-color sidebar_fg_color ${fg};
@define-color accent_bg_color ${acc};
@define-color accent_color ${acc};
@define-color accent_fg_color ${acc_fg};
@define-color destructive_bg_color ${urg};
@define-color error_color ${urg};
@define-color warning_color ${warn};
@define-color success_color ${ok};
EOF
  mv "$tmp_gtk4" "$GTK4_COLORS"
  ln -sfn "$GTK4_COLORS" "$GTK4_CONFIG_DIR/gtk4-colors.css"
}

write_hyprpaper_conf() {
  local img="$1"
  local tmp_conf
  tmp_conf="$(mktemp "${HYPRPAPER_CONF}.XXXXXX")"
  cat > "$tmp_conf" <<EOF
splash = false

wallpaper {
    monitor =
    path = $img
    fit_mode = cover
}
EOF
  mv "$tmp_conf" "$HYPRPAPER_CONF"
}

generate_lock_blur() {
  local img="$1"
  local radius_arg="${2:-}"
  [[ -f "$img" ]] || { echo "No existe la imagen para desenfoque: $img"; return 1; }

  local blur_radius="12"
  if [[ -n "$radius_arg" && "$radius_arg" =~ ^[0-9]+$ ]]; then
    blur_radius="$radius_arg"
  elif [[ -f "$HOME/.config/quickshell/settings.json" ]] && command -v jq >/dev/null 2>&1; then
    local cfg_r
    cfg_r="$(jq -r '.lockBlurRadius // 12 | floor' "$HOME/.config/quickshell/settings.json" 2>/dev/null || echo 12)"
    if [[ "$cfg_r" =~ ^[0-9]+$ ]]; then
      blur_radius="$cfg_r"
    fi
  fi
  (( blur_radius < 2 )) && blur_radius=2
  (( blur_radius > 24 )) && blur_radius=24

  local tmp_blur
  tmp_blur="$(mktemp "${LOCK_WALLPAPER}.XXXXXX.jpg")"

  if command -v magick >/dev/null 2>&1; then
    if magick "$img" -auto-orient -resize 1600x900^ -gravity center -extent 1600x900 -blur "0x${blur_radius}" -quality 90 "$tmp_blur" 2>/dev/null; then
      mv "$tmp_blur" "$LOCK_WALLPAPER"
      return 0
    fi
  elif command -v ffmpeg >/dev/null 2>&1; then
    if ffmpeg -y -loglevel error -i "$img" -vf "scale=1600:900:force_original_aspect_ratio=increase,crop=1600:900,gblur=sigma=${blur_radius}" -frames:v 1 -q:v 2 "$tmp_blur" 2>/dev/null; then
      mv "$tmp_blur" "$LOCK_WALLPAPER"
      return 0
    fi
  elif command -v python3 >/dev/null 2>&1; then
    if python3 - "$img" "$tmp_blur" "$blur_radius" <<'PY'
import ctypes, sys

src_path, dst_path = sys.argv[1].encode("utf-8"), sys.argv[2].encode("utf-8")
gdk = ctypes.CDLL("libgdk_pixbuf-2.0.so.0")
gobj = ctypes.CDLL("libgobject-2.0.so.0")

gdk.gdk_pixbuf_new_from_file.restype = ctypes.c_void_p
gdk.gdk_pixbuf_new_from_file.argtypes = [ctypes.c_char_p, ctypes.POINTER(ctypes.c_void_p)]
gdk.gdk_pixbuf_apply_embedded_orientation.restype = ctypes.c_void_p
gdk.gdk_pixbuf_apply_embedded_orientation.argtypes = [ctypes.c_void_p]
gdk.gdk_pixbuf_get_width.argtypes = [ctypes.c_void_p]
gdk.gdk_pixbuf_get_height.argtypes = [ctypes.c_void_p]
gdk.gdk_pixbuf_get_rowstride.argtypes = [ctypes.c_void_p]
gdk.gdk_pixbuf_get_n_channels.argtypes = [ctypes.c_void_p]
gdk.gdk_pixbuf_get_pixels.argtypes = [ctypes.c_void_p]
gdk.gdk_pixbuf_get_pixels.restype = ctypes.POINTER(ctypes.c_ubyte)
gdk.gdk_pixbuf_scale_simple.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int]
gdk.gdk_pixbuf_scale_simple.restype = ctypes.c_void_p
gdk.gdk_pixbuf_new_subpixbuf.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int]
gdk.gdk_pixbuf_new_subpixbuf.restype = ctypes.c_void_p
gdk.gdk_pixbuf_new_from_data.argtypes = [ctypes.c_char_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p]
gdk.gdk_pixbuf_new_from_data.restype = ctypes.c_void_p
gdk.gdk_pixbuf_save.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_char_p, ctypes.POINTER(ctypes.c_void_p), ctypes.c_char_p, ctypes.c_char_p, ctypes.c_void_p]
gdk.gdk_pixbuf_save.restype = ctypes.c_int
gobj.g_object_unref.argtypes = [ctypes.c_void_p]

err = ctypes.c_void_p(None)
raw_pb = gdk.gdk_pixbuf_new_from_file(src_path, ctypes.byref(err))
if not raw_pb:
    sys.exit(1)
pb = gdk.gdk_pixbuf_apply_embedded_orientation(raw_pb)
gobj.g_object_unref(raw_pb)

sw, sh = gdk.gdk_pixbuf_get_width(pb), gdk.gdk_pixbuf_get_height(pb)
tw, th = 480, 270
scale = max(tw / max(1, sw), th / max(1, sh))
nw, nh = max(tw, int(round(sw * scale))), max(th, int(round(sh * scale)))
scaled = gdk.gdk_pixbuf_scale_simple(pb, nw, nh, 2)
gobj.g_object_unref(pb)

ox, oy = max(0, (nw - tw) // 2), max(0, (nh - th) // 2)
sub = gdk.gdk_pixbuf_new_subpixbuf(scaled, ox, oy, tw, th)
rs = gdk.gdk_pixbuf_get_rowstride(sub)
ch = gdk.gdk_pixbuf_get_n_channels(sub)
ptr = gdk.gdk_pixbuf_get_pixels(sub)

buf = bytearray(tw * th * 3)
base_addr = ctypes.addressof(ptr.contents)
for y in range(th):
    row_bytes = ctypes.string_at(base_addr + y * rs, tw * ch)
    if ch == 3:
        buf[y * tw * 3:(y + 1) * tw * 3] = row_bytes
    else:
        for x in range(tw):
            off = (y * tw + x) * 3
            buf[off:off + 3] = row_bytes[x * ch:x * ch + 3]

gobj.g_object_unref(sub)
gobj.g_object_unref(scaled)

def box_blur_h(src_b, dst_b, w, h, r):
    d = 2 * r + 1
    for y in range(h):
        row = y * w * 3
        acc0 = acc1 = acc2 = 0
        for dx in range(-r, r + 1):
            cx = 0 if dx < 0 else (w - 1 if dx >= w else dx)
            idx = row + cx * 3
            acc0 += src_b[idx]
            acc1 += src_b[idx + 1]
            acc2 += src_b[idx + 2]
        for x in range(w):
            oi = row + x * 3
            dst_b[oi] = acc0 // d
            dst_b[oi + 1] = acc1 // d
            dst_b[oi + 2] = acc2 // d
            lx = 0 if x - r < 0 else x - r
            rx = w - 1 if x + r + 1 >= w else x + r + 1
            li = row + lx * 3
            ri = row + rx * 3
            acc0 += src_b[ri] - src_b[li]
            acc1 += src_b[ri + 1] - src_b[li + 1]
            acc2 += src_b[ri + 2] - src_b[li + 2]

def box_blur_v(src_b, dst_b, w, h, r):
    d = 2 * r + 1
    stride = w * 3
    for x in range(w):
        col = x * 3
        acc0 = acc1 = acc2 = 0
        for dy in range(-r, r + 1):
            cy = 0 if dy < 0 else (h - 1 if dy >= h else dy)
            idx = cy * stride + col
            acc0 += src_b[idx]
            acc1 += src_b[idx + 1]
            acc2 += src_b[idx + 2]
        for y in range(h):
            oi = y * stride + col
            dst_b[oi] = acc0 // d
            dst_b[oi + 1] = acc1 // d
            dst_b[oi + 2] = acc2 // d
            ty = 0 if y - r < 0 else y - r
            by = h - 1 if y + r + 1 >= h else y + r + 1
            ti = ty * stride + col
            bi = by * stride + col
            acc0 += src_b[bi] - src_b[ti]
            acc1 += src_b[bi + 1] - src_b[ti + 1]
            acc2 += src_b[bi + 2] - src_b[ti + 2]

box_r = max(1, min(14, int(round(int(sys.argv[3]) * 0.45)))) if len(sys.argv) > 3 else 6
tmp = bytearray(len(buf))
for _ in range(3):
    box_blur_h(buf, tmp, tw, th, box_r)
    box_blur_v(tmp, buf, tw, th, box_r)

raw_out = bytes(buf)
out_pb = gdk.gdk_pixbuf_new_from_data(raw_out, 0, 0, 8, tw, th, tw * 3, None, None)
up_pb = gdk.gdk_pixbuf_scale_simple(out_pb, 1600, 900, 3)
err2 = ctypes.c_void_p(None)
ok = gdk.gdk_pixbuf_save(up_pb, dst_path, b"jpeg", ctypes.byref(err2), b"quality", b"90", None)
gobj.g_object_unref(up_pb)
gobj.g_object_unref(out_pb)
sys.exit(0 if ok else 1)
PY
    then
      mv "$tmp_blur" "$LOCK_WALLPAPER"
      return 0
    fi
  fi

  rm -f "$tmp_blur"
  return 1
}

apply_wallpaper_img() {
  local img="$1"
  local trans_type="${2:-fade}"
  local trans_ms="${3:-550}"
  [[ -f "$img" ]] || { echo "No existe la imagen: $img"; exit 1; }

  local tmp_cache
  tmp_cache="$(mktemp "${WALLPAPER_CACHE}.XXXXXX")"
  printf '%s' "$img" > "$tmp_cache"
  mv "$tmp_cache" "$WALLPAPER_CACHE"

  write_hyprpaper_conf "$img"

  if command -v swww >/dev/null 2>&1 && pgrep -x swww-daemon >/dev/null 2>&1; then
    local swww_dur
    swww_dur="$(awk -v ms="$trans_ms" 'BEGIN { d = ms / 1000.0; if (d < 0.1) d = 0.1; printf "%.2f", d }')"
    local -a swww_args=(img "$img" --transition-fps 60 --transition-duration "$swww_dur")
    case "$trans_type" in
      none)       swww_args+=(--transition-type none) ;;
      fade)       swww_args+=(--transition-type simple) ;;
      wipe)       swww_args+=(--transition-type wipe --transition-angle 0) ;;
      slideLeft)  swww_args+=(--transition-type left) ;;
      slideRight) swww_args+=(--transition-type right) ;;
      slideDown)  swww_args+=(--transition-type top) ;;
      zoom)       swww_args+=(--transition-type grow --transition-pos center) ;;
      *)          swww_args+=(--transition-type simple) ;;
    esac
    swww "${swww_args[@]}" >/dev/null 2>&1 || true
    echo "WALLPAPER_RENDERER:swww"
    return 0
  fi

  if [[ "${QT_QUICK_BACKEND:-}" == "software" ]]; then
    echo "WALLPAPER_RENDERER:fallback"
    return 0
  fi

  local drv_link drv_name
  for drv_link in /sys/class/drm/card*/device/driver; do
    [[ -e "$drv_link" ]] || continue
    drv_name="$(basename "$(readlink -f "$drv_link" 2>/dev/null || true)" 2>/dev/null || true)"
    case "$drv_name" in
      vmwgfx|bochs-drm|qxl|vboxvideo|simpledrm|hyperv_drm)
        echo "WALLPAPER_RENDERER:fallback"
        return 0
        ;;
    esac
  done

  if command -v hyprpaper >/dev/null 2>&1; then
    local xdg_rt="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    local hypr_sig="${HYPRLAND_INSTANCE_SIGNATURE:-}"
    if [[ -z "$hypr_sig" && -d "$xdg_rt/hypr" ]]; then
      hypr_sig="$(ls -1 "$xdg_rt/hypr" 2>/dev/null | head -n 1 || true)"
    fi
    local hp_sock="${xdg_rt}/hypr/${hypr_sig}/.hyprpaper.sock"

    if ! pgrep -x hyprpaper >/dev/null 2>&1; then
      [[ -S "$hp_sock" ]] && rm -f "$hp_sock" || true
      nohup hyprpaper >/dev/null 2>&1 </dev/null &
      local i
      for i in $(seq 1 20); do
        if [[ -n "$hypr_sig" && -S "$hp_sock" ]]; then
          break
        fi
        pgrep -x hyprpaper >/dev/null 2>&1 || break
        sleep 0.1
      done
    fi

    if pgrep -x hyprpaper >/dev/null 2>&1; then
      local applied_mon=0
      if command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
        while IFS= read -r mon; do
          [[ -n "$mon" ]] || continue
          pgrep -x hyprpaper >/dev/null 2>&1 || break
          timeout 2 hyprctl hyprpaper wallpaper "${mon},${img}" >/dev/null 2>&1 && applied_mon=1 || true
        done < <(hyprctl monitors -j 2>/dev/null | jq -r '.[].name // empty' 2>/dev/null || true)
      fi
      if [[ "$applied_mon" -eq 0 ]] && pgrep -x hyprpaper >/dev/null 2>&1; then
        timeout 2 hyprctl hyprpaper wallpaper ",${img}" >/dev/null 2>&1 || true
      fi
      sleep 0.2
    fi

    if pgrep -x hyprpaper >/dev/null 2>&1; then
      echo "WALLPAPER_RENDERER:hyprpaper"
    else
      [[ -S "$hp_sock" ]] && rm -f "$hp_sock" || true
      echo "WALLPAPER_RENDERER:fallback"
    fi
    return 0
  fi

  echo "WALLPAPER_RENDERER:fallback"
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
      if [[ ! -f "$theme_file" && -f "$USER_THEMES_DIR/${theme_id}.json" ]]; then
        theme_file="$USER_THEMES_DIR/${theme_id}.json"
      fi
      [[ -f "$theme_file" ]] || { echo "Tema no encontrado: $theme_file"; exit 1; }
      tmp_json="$(mktemp "${COLORS_FILE}.XXXXXX")"
      jq 'del(.id, .name, .custom, .wallpaper, .preview)' "$theme_file" > "$tmp_json"
      mv "$tmp_json" "$COLORS_FILE"
    fi
    sync_targets_from_colors
    echo "Tema aplicado: $theme_id"
    ;;
  --wallpaper)
    img="$2"
    shift 2
    no_blur=""
    trans_type=""
    trans_ms=""
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --no-blur) no_blur="--no-blur"; shift ;;
        --transition) trans_type="${2:-}"; shift 2 ;;
        --transition-ms) trans_ms="${2:-}"; shift 2 ;;
        *) shift ;;
      esac
    done
    if [[ -z "$trans_type" && -f "$HOME/.config/quickshell/settings.json" ]] && command -v jq >/dev/null 2>&1; then
      trans_type="$(jq -r '.appearanceWallpaperTransition // "fade"' "$HOME/.config/quickshell/settings.json" 2>/dev/null || echo fade)"
    fi
    if [[ -z "$trans_ms" && -f "$HOME/.config/quickshell/settings.json" ]] && command -v jq >/dev/null 2>&1; then
      trans_ms="$(jq -r '.appearanceWallpaperTransitionMs // 550' "$HOME/.config/quickshell/settings.json" 2>/dev/null || echo 550)"
    fi
    [[ -n "$trans_type" ]] || trans_type="fade"
    [[ "$trans_ms" =~ ^[0-9]+$ ]] || trans_ms="550"

    apply_wallpaper_img "$img" "$trans_type" "$trans_ms"
    if [[ "$no_blur" != "--no-blur" ]]; then
      generate_lock_blur "$img" || true
    fi
    if command -v matugen >/dev/null 2>&1; then
      if [[ -f "$HOME/.config/quickshell/settings.json" ]] && [[ "$(jq -r '.activeTheme // ""' "$HOME/.config/quickshell/settings.json")" == "material-you" ]]; then
        "$0" --theme material-you
      fi
    fi
    echo "Wallpaper aplicado: $img"
    ;;
  --lock-blur)
    img="$2"
    radius_override="${3:-}"
    generate_lock_blur "$img" "$radius_override"
    echo "Lock blur generado: $LOCK_WALLPAPER"
    ;;
  *)
    usage
    ;;
esac
