#!/usr/bin/env bash
set -euo pipefail

PALETTE="${1:-}"

usage() {
  cat <<'EOF'
Usage: obsidian-palette <palette>

Available palettes:
  ice       Ice Blue (#8ec2ff) on Nordic Gunmetal (default)
  rose      Rose Quartz (#f29cb8) on Obsidian Plum
  emerald   Emerald Mist (#6fd8a8) on Pine Obsidian
  amber     Amber Gold (#f4c15d) on Warm Charcoal
  ember     Burnt Ember (#f28c52) on Volcanic Obsidian
EOF
}

case "$PALETTE" in
  ice)
    SCHEME="ObsidianGraphiteGlass"
    HEX="#8ec2ff"
    RGB="0.557, 0.761, 1.000"
    ;;
  rose)
    SCHEME="ObsidianRoseGlass"
    HEX="#f29cb8"
    RGB="0.949, 0.612, 0.722"
    ;;
  emerald)
    SCHEME="ObsidianEmeraldGlass"
    HEX="#6fd8a8"
    RGB="0.435, 0.847, 0.659"
    ;;
  amber)
    SCHEME="ObsidianAmberGlass"
    HEX="#f4c15d"
    RGB="0.957, 0.757, 0.365"
    ;;
  ember)
    SCHEME="ObsidianEmberGlass"
    HEX="#f28c52"
    RGB="0.949, 0.549, 0.322"
    ;;
  -h|--help|"")
    usage
    exit 0
    ;;
  *)
    echo "Unknown palette: $PALETTE" >&2
    usage >&2
    exit 1
    ;;
esac

mkdir -p "$HOME/.config/obsidian-plasma"
cat > "$HOME/.config/obsidian-plasma/palette.json" <<EOF
{
  "name": "$PALETTE",
  "scheme": "$SCHEME",
  "hex": "$HEX",
  "rgb": [$RGB]
}
EOF

if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme "$SCHEME" || true
fi

echo "Applied Obsidian Plasma palette: $PALETTE ($HEX / $SCHEME)"
