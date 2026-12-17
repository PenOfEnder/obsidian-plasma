#!/usr/bin/env bash
set -euo pipefail

echo "==> Uninstalling Obsidian Plasma..."

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable --now obsidian-telemetry.service 2>/dev/null || true
  systemctl --user disable --now obsidian-kbd-rgb.service 2>/dev/null || true
fi

rm -f "$HOME/.config/systemd/user/obsidian-telemetry.service"
rm -f "$HOME/.config/systemd/user/obsidian-kbd-rgb.service"
rm -f "$HOME/.local/bin/obsidian-telemetry"
rm -f "$HOME/.local/bin/obsidian-kbd-rgb"
rm -f "$HOME/.local/bin/obsidian-palette"
rm -f "$HOME/.local/bin/obsidian-peaks-render"
rm -rf "$HOME/.config/obsidian-plasma"

for wp in com.obsidian.peaks com.obsidian.caustics com.obsidian.liquidglass; do
  rm -rf "$HOME/.local/share/plasma/wallpapers/$wp"
done

for pl in com.obsidian.editorialclock com.obsidian.mediadock com.obsidian.sysdock; do
  rm -rf "$HOME/.local/share/plasma/plasmoids/$pl"
done

rm -f "$HOME"/.local/share/color-schemes/Obsidian*Glass.colors
rm -rf "$HOME/.local/share/plasma/desktoptheme/ObsidianGraphite-Plasma"

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload || true
fi

echo "==> Removed Obsidian Plasma files."
if [ -d "$HOME/.local/state/obsidian-plasma" ]; then
  echo "    Your config backups are preserved in: $HOME/.local/state/obsidian-plasma/"
fi
echo "    To switch back to Breeze: plasma-apply-lookandfeel -a org.kde.breezedark.desktop"
