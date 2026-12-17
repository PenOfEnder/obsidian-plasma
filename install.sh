#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPLY_LAYOUT=0
BUILD_LOCKSCREEN=0
NO_THEME=0
PALETTE="ice"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --apply-layout) APPLY_LAYOUT=1 ;;
    --build-lockscreen) BUILD_LOCKSCREEN=1 ;;
    --no-theme) NO_THEME=1 ;;
    --palette)
      shift
      PALETTE="${1:-}"
      ;;
    --palette=*)
      PALETTE="${1#*=}"
      ;;
    -h|--help)
      cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Options:
  --palette NAME      Select color palette: ice (default), rose, emerald, amber, ember.
  --apply-layout      Apply the Obsidian Peaks wallpaper, floating docks, and top clock via Plasma scripting.
  --build-lockscreen  Compile and render a static 4K Obsidian Peaks wallpaper and set it for kscreenlocker.
  --no-theme          Skip applying the color scheme and Plasma theme.
  -h, --help          Show this help message.
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

case "$PALETTE" in
  ice)     PAL_RGB="0.557 0.761 1.000" ;;
  rose)    PAL_RGB="0.949 0.612 0.722" ;;
  emerald) PAL_RGB="0.435 0.847 0.659" ;;
  amber)   PAL_RGB="0.957 0.757 0.365" ;;
  ember)   PAL_RGB="0.949 0.549 0.322" ;;
  *)
    echo "Unknown palette '$PALETTE'. Valid: ice, rose, emerald, amber, ember." >&2
    exit 1
    ;;
esac

echo "==> Installing Obsidian Plasma from $REPO_DIR"

# 1. Backup existing Plasma configs
BACKUP_DIR="$HOME/.local/state/obsidian-plasma/backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
for f in plasma-org.kde.plasma.desktop-appletsrc plasmarc kdeglobals kscreenlockerrc; do
  if [ -f "$HOME/.config/$f" ]; then
    cp "$HOME/.config/$f" "$BACKUP_DIR/$f"
  fi
done
echo "    Backed up Plasma configs to $BACKUP_DIR"

# 2. Install wallpapers, plasmoids, themes
mkdir -p \
  "$HOME/.local/share/plasma/wallpapers" \
  "$HOME/.local/share/plasma/plasmoids" \
  "$HOME/.local/share/color-schemes" \
  "$HOME/.local/share/plasma/desktoptheme" \
  "$HOME/.local/bin" \
  "$HOME/.config/systemd/user"

for wp in com.obsidian.peaks com.obsidian.caustics com.obsidian.liquidglass; do
  rm -rf "$HOME/.local/share/plasma/wallpapers/$wp"
  cp -r "$REPO_DIR/wallpapers/$wp" "$HOME/.local/share/plasma/wallpapers/$wp"
done

for pl in com.obsidian.editorialclock com.obsidian.mediadock com.obsidian.sysdock; do
  rm -rf "$HOME/.local/share/plasma/plasmoids/$pl"
  cp -r "$REPO_DIR/plasmoids/$pl" "$HOME/.local/share/plasma/plasmoids/$pl"
done

cp "$REPO_DIR"/themes/color-schemes/Obsidian*Glass.colors "$HOME/.local/share/color-schemes/"
rm -rf "$HOME/.local/share/plasma/desktoptheme/ObsidianGraphite-Plasma"
cp -r "$REPO_DIR/themes/desktoptheme/ObsidianGraphite-Plasma" "$HOME/.local/share/plasma/desktoptheme/"

# 3. Compile Qt6 shaders if qsb is available (precompiled .qsb files are also bundled)
QSB_BIN="$(command -v qsb-qt6 || command -v qsb || command -v /usr/lib64/qt6/bin/qsb || command -v /usr/lib/qt6/bin/qsb || true)"
if [ -n "$QSB_BIN" ]; then
  echo "    Recompiling GLSL shaders with $QSB_BIN"
  for frag in "$HOME"/.local/share/plasma/wallpapers/com.obsidian.*/contents/ui/*.frag; do
    [ -f "$frag" ] || continue
    "$QSB_BIN" --glsl "100es,120,150" --hlsl 50 --msl 12 -o "${frag}.qsb" "$frag"
  done
else
  echo "    Note: qsb not found, using bundled .qsb shader binaries"
fi

# 4. Install & enable telemetry daemon + palette switcher
install -m 0755 "$REPO_DIR/daemon/obsidian-telemetry" "$HOME/.local/bin/obsidian-telemetry"
install -m 0755 "$REPO_DIR/tools/set-palette.sh" "$HOME/.local/bin/obsidian-palette"
install -m 0644 "$REPO_DIR/daemon/obsidian-telemetry.service" "$HOME/.config/systemd/user/obsidian-telemetry.service"

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload
  systemctl --user enable --now obsidian-telemetry.service || echo "    Warning: could not start obsidian-telemetry.service (no user systemd session?)"
fi

# 5. Apply color scheme and Plasma theme
if [ "$NO_THEME" -eq 0 ]; then
  "$HOME/.local/bin/obsidian-palette" "$PALETTE" || true
  if command -v plasma-apply-desktoptheme >/dev/null 2>&1; then
    plasma-apply-desktoptheme ObsidianGraphite-Plasma || true
  fi
fi

# 6. Optional: compile and render 4K lockscreen wallpaper
if [ "$BUILD_LOCKSCREEN" -eq 1 ]; then
  if command -v gcc >/dev/null 2>&1; then
    echo "    Rendering 4K Obsidian Peaks lockscreen wallpaper ($PALETTE)..."
    mkdir -p "$HOME/Pictures/Wallpapers"
    TMP_BIN="$(mktemp /tmp/obsidian-peaks-render.XXXXXX)"
    TMP_PPM="$(mktemp /tmp/obsidian-peaks-4k.XXXXXX.ppm)"
    OUT_PNG="$HOME/Pictures/Wallpapers/ObsidianPeaks4K.png"
    gcc -O3 -o "$TMP_BIN" "$REPO_DIR/tools/render_obsidian_peaks_4k.c" -lm
    # shellcheck disable=SC2086
    "$TMP_BIN" "$TMP_PPM" $PAL_RGB
    if python3 -c "from PIL import Image; Image.open('$TMP_PPM').save('$OUT_PNG', optimize=True)" 2>/dev/null; then
      :
    elif command -v ffmpeg >/dev/null 2>&1; then
      ffmpeg -y -loglevel error -i "$TMP_PPM" "$OUT_PNG"
    else
      mv "$TMP_PPM" "${OUT_PNG%.png}.ppm"
      OUT_PNG="${OUT_PNG%.png}.ppm"
    fi
    rm -f "$TMP_BIN" "$TMP_PPM"
    if command -v kwriteconfig6 >/dev/null 2>&1; then
      kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$OUT_PNG"
    fi
    echo "    Lockscreen updated: $OUT_PNG"
  else
    echo "    Warning: gcc not found, skipping 4K lockscreen render"
  fi
fi

# 7. Optional: apply Plasma wallpaper + docks layout
if [ "$APPLY_LAYOUT" -eq 1 ]; then
  QDBUS_BIN="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
  if [ -n "$QDBUS_BIN" ]; then
    echo "    Applying Plasma 6 desktop layout..."
    "$QDBUS_BIN" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$REPO_DIR/tools/apply-layout.js")" || true
  else
    echo "    Warning: qdbus not found, skipping automatic layout application"
  fi
fi

echo "==> Done! Restart plasmashell if widgets do not appear immediately:"
echo "    systemctl --user restart plasma-plasmashell.service"
