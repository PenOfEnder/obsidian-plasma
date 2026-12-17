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
    HEX="#8ec2ff"; BRIGHT="#bed4ef"; TOP_RIM="#9ab6da"; SIDE="#4a5872"
    WIN="#0f131c"; WIN_IN="#0d1018"; BASE="#141925"; ALT="#1c2331"; BTN="#232c3e"; SEL="#334866"
    TXT="#f2f6fc"; MUTED="#9fb0c9"; RGB="0.557, 0.761, 1.000"
    ;;
  rose)
    SCHEME="ObsidianRoseGlass"
    HEX="#f29cb8"; BRIGHT="#ffd0e0"; TOP_RIM="#f7bed2"; SIDE="#845572"
    WIN="#1b111a"; WIN_IN="#140c14"; BASE="#241723"; ALT="#2f1e2e"; BTN="#3b263a"; SEL="#783552"
    TXT="#fdf4f7"; MUTED="#cfa8bb"; RGB="0.949, 0.612, 0.722"
    ;;
  emerald)
    SCHEME="ObsidianEmeraldGlass"
    HEX="#6fd8a8"; BRIGHT="#b8f2d6"; TOP_RIM="#ace8cc"; SIDE="#4a7a68"
    WIN="#0e1a16"; WIN_IN="#0a1310"; BASE="#14241f"; ALT="#1c312a"; BTN="#243d34"; SEL="#27664e"
    TXT="#f1faf6"; MUTED="#9cc4b3"; RGB="0.435, 0.847, 0.659"
    ;;
  amber)
    SCHEME="ObsidianAmberGlass"
    HEX="#f4c15d"; BRIGHT="#ffe2a6"; TOP_RIM="#f6d692"; SIDE="#846d46"
    WIN="#1b160d"; WIN_IN="#141009"; BASE="#241e12"; ALT="#302819"; BTN="#3c3220"; SEL="#75551e"
    TXT="#fcf8ef"; MUTED="#c9ba9b"; RGB="0.957, 0.757, 0.365"
    ;;
  ember)
    SCHEME="ObsidianEmberGlass"
    HEX="#f28c52"; BRIGHT="#ffc7a6"; TOP_RIM="#f8b690"; SIDE="#885846"
    WIN="#1d120d"; WIN_IN="#150d09"; BASE="#271812"; ALT="#342119"; BTN="#402920"; SEL="#7a3d20"
    TXT="#fdf5f0"; MUTED="#cca999"; RGB="0.949, 0.549, 0.322"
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

# 1. Write live telemetry palette (instantly updates GLSL wallpaper + floating docks)
mkdir -p "$HOME/.config/obsidian-plasma"
cat > "$HOME/.config/obsidian-plasma/palette.json" <<EOF
{
  "name": "$PALETTE",
  "scheme": "$SCHEME",
  "hex": "$HEX",
  "rgb": [$RGB]
}
EOF

# 2. Apply KDE ColorScheme
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme "$SCHEME" >/dev/null 2>&1 || true
fi

# 3. Retint Plasma panel/dialog SVGs, GTK3/GTK4, Kitty, Konsole, and Kvantum (when present)
python3 - "$PALETTE" "$HEX" "$BRIGHT" "$TOP_RIM" "$SIDE" "$WIN" "$WIN_IN" "$BASE" "$ALT" "$BTN" "$SEL" "$TXT" "$MUTED" <<'PY'
import gzip, re, shutil, sys
from pathlib import Path

_, pal, hx, bright, top_rim, side, win, win_in, base, alt, btn, sel, txt, muted = sys.argv
home = Path.home()

def rgb(c: str) -> tuple[int, int, int]:
    c = c.lstrip("#")
    return int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16)

r_win, g_win, b_win = rgb(win)
r_in, g_in, b_in = rgb(win_in)
r_base, g_base, b_base = rgb(base)
r_alt, g_alt, b_alt = rgb(alt)
r_sb, g_sb, b_sb = rgb(side)

# Plasma panel & dialog SVGs (both open-source ObsidianGraphite-Plasma & local CupertinoGraphite-Plasma)
rim_ids = "rect2|rect4|rect8|rect10|rect16|rect13|rect49|rect52|rect55|path56|path5|path9|path17|path19|path15|path41|path44|path47"
for tname in ("ObsidianGraphite-Plasma", "CupertinoGraphite-Plasma"):
    tdir = home / ".local/share/plasma/desktoptheme" / tname
    if not tdir.is_dir():
        continue
    p_svgz = tdir / "widgets/panel-background.svgz"
    s_svgz = tdir / "solid/widgets/panel-background.svgz"
    if p_svgz.is_file():
        pb = gzip.open(p_svgz, "rt", encoding="utf-8").read()
        pb = re.sub(rf'(<(?:rect|path)\b[^>]*\bid="(?:{rim_ids})"[^>]*style="[^"]*fill:)#[0-9a-fA-F]{{6}}', rf'\g<1>{top_rim}', pb)
        pb = re.sub(rf'(style="[^"]*fill:)#[0-9a-fA-F]{{6}}([^"]*"\s+id="(?:{rim_ids})")', rf'\g<1>{top_rim}\g<2>', pb)
        pb = re.sub(r'(id="stop427[24]"[^>]*style="[^"]*stop-color:)#[0-9a-fA-F]{6}', rf'\g<1>{hx}', pb)
        pb = re.sub(r'(style="[^"]*stop-color:)#[0-9a-fA-F]{6}([^"]*"[^>]*id="stop427[24]")', rf'\g<1>{hx}\g<2>', pb)
        pb = re.sub(r'opacity:0\.74;fill:#[0-9a-fA-F]{6}', f"opacity:0.74;fill:{win}", pb)
        with gzip.open(p_svgz, "wb") as f:
            f.write(pb.encode("utf-8"))
        if s_svgz.parent.is_dir():
            shutil.copy2(p_svgz, s_svgz)

    d_svgz = tdir / "dialogs/background.svgz"
    sd_svgz = tdir / "solid/dialogs/background.svgz"
    if d_svgz.is_file():
        db = gzip.open(d_svgz, "rt", encoding="utf-8").read()
        db = re.sub(r'opacity:0\.(?:32|42|55|88);fill:#[0-9a-fA-F]{6}', f"opacity:0.88;fill:{top_rim}", db)
        db = re.sub(r'(id="stop427[24]"[^>]*style="[^"]*stop-color:)#[0-9a-fA-F]{6}', rf'\g<1>{hx}', db)
        db = re.sub(r'(style="[^"]*stop-color:)#[0-9a-fA-F]{6}([^"]*"[^>]*id="stop427[24]")', rf'\g<1>{hx}\g<2>', db)
        db = re.sub(r'opacity:0\.82;fill:#[0-9a-fA-F]{6}', f"opacity:0.82;fill:{win}", db)
        with gzip.open(d_svgz, "wb") as f:
            f.write(db.encode("utf-8"))
        if sd_svgz.parent.is_dir():
            shutil.copy2(d_svgz, sd_svgz)

    for cp in (home / ".cache").glob(f"plasma*{tname}*"):
        cp.unlink(missing_ok=True)

# GTK3 & GTK4 CSS
gtk3 = home / ".config/gtk-3.0/gtk.css"
if gtk3.parent.is_dir():
    gtk3.write_text(
        f"/* Obsidian Plasma Tactile Glass for GTK3 ({pal}) */\n"
        f"@define-color theme_bg_color {win};\n"
        f"@define-color theme_fg_color {txt};\n"
        f"@define-color theme_base_color {base};\n"
        f"@define-color theme_text_color {txt};\n"
        f"@define-color theme_selected_bg_color {sel};\n"
        f"@define-color theme_selected_fg_color #ffffff;\n"
        f"@define-color borders {side};\n"
        f"@define-color headerbar_bg_color {win_in};\n"
        "@import 'colors.css';\n",
        encoding="utf-8",
    )

gtk4 = home / ".config/gtk-4.0/gtk.css"
if gtk4.parent.is_dir():
    gtk4.write_text(
        f"/* Obsidian Plasma Tactile Glass for GTK4 / libadwaita ({pal}) */\n"
        f"@define-color accent_color {hx};\n"
        f"@define-color accent_bg_color {sel};\n"
        "@define-color accent_fg_color #ffffff;\n"
        f"@define-color window_bg_color rgba({r_win}, {g_win}, {b_win}, 0.88);\n"
        f"@define-color window_fg_color {txt};\n"
        f"@define-color view_bg_color rgba({r_base}, {g_base}, {b_base}, 0.84);\n"
        f"@define-color view_fg_color {txt};\n"
        f"@define-color headerbar_bg_color rgba({r_in}, {g_in}, {b_in}, 0.92);\n"
        f"@define-color headerbar_fg_color {txt};\n"
        f"@define-color headerbar_border_color {side};\n"
        f"@define-color card_bg_color rgba({r_alt}, {g_alt}, {b_alt}, 0.80);\n"
        f"@define-color card_fg_color {txt};\n"
        f"@define-color dialog_bg_color rgba({r_win}, {g_win}, {b_win}, 0.94);\n"
        f"@define-color dialog_fg_color {txt};\n"
        f"@define-color popover_bg_color rgba({r_base}, {g_base}, {b_base}, 0.95);\n"
        f"@define-color popover_fg_color {txt};\n"
        f"@define-color sidebar_bg_color rgba({r_in}, {g_in}, {b_in}, 0.84);\n"
        f"@define-color sidebar_fg_color {txt};\n"
        f"@define-color sidebar_backdrop_color rgba({r_in}, {g_in}, {b_in}, 0.78);\n\n"
        "window.background {\n"
        f"  background-color: rgba({r_win}, {g_win}, {b_win}, 0.88);\n"
        f"  color: {txt};\n"
        f"  border: 1px solid {side};\n"
        "}\n\n"
        ".navigation-sidebar,\nleaflet > box.sidebar,\noverlay-split-view > box.sidebar {\n"
        f"  background-color: rgba({r_in}, {g_in}, {b_in}, 0.82);\n"
        "}\n\n"
        ".card,\nlist.boxed-list > row {\n"
        f"  background-color: rgba({r_alt}, {g_alt}, {b_alt}, 0.78);\n"
        f"  border: 1px solid rgba({r_sb}, {g_sb}, {b_sb}, 0.55);\n"
        "}\n"
        "@import 'colors.css';\n",
        encoding="utf-8",
    )

# Kvantum (if CupertinoGraphiteFlat exists)
kv_dir = home / ".config/Kvantum/CupertinoGraphiteFlat"
kv = kv_dir / "CupertinoGraphiteFlat.kvconfig"
if kv.is_file():
    ktxt = kv.read_text(encoding="utf-8")
    kv_reps = {
        "window.color": f"{win}C7",
        "inactive.window.color": f"{win_in}B8",
        "base.color": f"{base}CC",
        "inactive.base.color": f"{win}BD",
        "alt.base.color": f"{alt}CC",
        "inactive.alt.base.color": f"{base}BD",
        "button.color": f"{btn}E6",
        "light.color": top_rim,
        "mid.light.color": side,
        "dark.color": win_in,
        "mid.color": base,
        "highlight.color": sel,
        "inactive.highlight.color": sel,
        "text.color": txt,
        "window.text.color": txt,
        "button.text.color": txt,
        "disabled.text.color": muted,
        "tooltip.text.color": txt,
        "inactive.highlight.text.color": txt,
        "progress.indicator.text.color": txt,
        "link.color": hx,
    }
    for k, v in kv_reps.items():
        ktxt = re.sub(rf"^{re.escape(k)}=.*$", f"{k}={v}", ktxt, flags=re.M)
    kv.write_text(ktxt, encoding="utf-8")

kv_svg = kv_dir / "CupertinoGraphiteFlat.svg"
kv_tpl = kv_dir / "CupertinoGraphiteFlat.template.svg"
if kv_svg.is_file():
    if not kv_tpl.is_file():
        shutil.copy2(kv_svg, kv_tpl)
    stxt = kv_tpl.read_text(encoding="utf-8")
    for old, new in [
        ("#0f131c", win),
        ("#0d111a", win_in),
        ("#0c1018", win_in),
        ("#07090e", win_in),
        ("#18202e", base),
        ("#232d40", btn),
        ("#3c4a64", sel),
        ("#5a616e", side),
        ("#acb1bc", top_rim),
        ("#4285f4", hx),
        ("#ffd0e0", bright),
        ("#f29cb8", hx),
    ]:
        stxt = re.sub(re.escape(old), new, stxt, flags=re.I)
    kv_svg.write_text(stxt, encoding="utf-8")

# Kitty & Konsole
kitty = home / ".config/kitty/kitty.conf"
if kitty.is_file():
    kt = kitty.read_text(encoding="utf-8")
    for k, v in {
        "background": win, "foreground": txt, "cursor": bright, "cursor_text_color": win,
        "selection_background": sel, "url_color": hx, "tab_bar_background": win_in,
        "active_tab_foreground": txt, "active_tab_background": btn,
        "inactive_tab_foreground": muted, "inactive_tab_background": base,
        "color0": alt, "color4": hx, "color12": bright,
    }.items():
        kt = re.sub(rf"^({re.escape(k)}\s+)#[0-9a-fA-F]{{6}}", rf"\g<1>{v}", kt, flags=re.M)
    kitty.write_text(kt, encoding="utf-8")

konsole = home / ".local/share/konsole/CupertinoGraphite.colorscheme"
if konsole.is_file():
    ks = konsole.read_text(encoding="utf-8")
    for sec, c in [
        ("Background", win), ("BackgroundFaint", win_in), ("BackgroundIntense", alt),
        ("Color0", alt), ("Color0Faint", base), ("Color4", hx), ("Color4Intense", bright),
        ("Foreground", txt), ("ForegroundFaint", muted),
    ]:
        r, g, b = rgb(c)
        ks = re.sub(rf"(\[{re.escape(sec)}\]\nColor=)[0-9,]+", rf"\g<1>{r},{g},{b}", ks)
    konsole.write_text(ks, encoding="utf-8")
PY

# 4. Reload Plasma desktop theme & KWin so docks/menus/borders repaint immediately
if command -v kreadconfig6 >/dev/null 2>&1 && command -v plasma-apply-desktoptheme >/dev/null 2>&1; then
  CUR_THEME="$(kreadconfig6 --file plasmarc --group Theme --key name 2>/dev/null || true)"
  if [ "$CUR_THEME" = "ObsidianGraphite-Plasma" ] || [ "$CUR_THEME" = "CupertinoGraphite-Plasma" ]; then
    plasma-apply-desktoptheme breeze-dark >/dev/null 2>&1 || true
    plasma-apply-desktoptheme "$CUR_THEME" >/dev/null 2>&1 || true
  fi
fi

QDBUS_BIN="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
if [ -n "$QDBUS_BIN" ]; then
  "$QDBUS_BIN" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
fi

echo "Applied Obsidian Plasma palette: $PALETTE ($HEX / $SCHEME)"
