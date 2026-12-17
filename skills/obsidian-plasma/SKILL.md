---
name: obsidian-plasma
description: Install, configure, and customize the Obsidian Plasma desktop suite on any Linux distribution running KDE Plasma 6 (Wayland or X11). Use when a user asks to install Obsidian Plasma, set up audio/cursor-reactive GLSL wallpapers, floating media/system docks, or customize the Obsidian Graphite theme, shaders, or clock.
---

# Obsidian Plasma Agent Skill

This skill guides an AI coding agent through installing, adapting, and customizing **Obsidian Plasma** on a user's KDE Plasma 6 desktop safely, with automatic hardware/distro detection and clean backups.

## 1. Preflight Environment Detection

Before installing anything, inspect the user's machine with a single read-only command:

```bash
echo "DISTRO: $(grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' ')"
echo "PLASMA: $(plasmashell --version 2>/dev/null || echo missing)"
echo "SESSION: ${XDG_SESSION_TYPE:-unknown}"
echo "TOOLS: qsb=$(command -v qsb-qt6 qsb /usr/lib64/qt6/bin/qsb /usr/lib/qt6/bin/qsb 2>/dev/null | head -n1) qdbus=$(command -v qdbus-qt6 qdbus6 qdbus 2>/dev/null | head -n1) cava=$(command -v cava || true) playerctl=$(command -v playerctl || true) wpctl=$(command -v wpctl || true) gcc=$(command -v gcc || true)"
echo "POWER: asusctl=$(command -v asusctl || true) powerprofilesctl=$(command -v powerprofilesctl || true)"
echo "GPU: nvidia=$(command -v nvidia-smi || true) hwmon=$(grep -H . /sys/class/hwmon/hwmon*/name 2>/dev/null | tr '\n' ' ')"
echo "DM: $(systemctl is-active plasmalogin sddm 2>/dev/null | tr '\n' ' ')"
echo "FONTS: $(fc-list : family | grep -iE '^(Outfit|IBM Plex Mono)$' | sort -u | tr '\n' ' ')"
```

Verify:
- KDE Plasma 6 is installed (`plasmashell --version` >= 6.0). If not, inform the user that this suite targets KDE Plasma 6 and stop.
- Check which optional dependencies are missing:
  - `cava` (required for live audio spectrum reactivity)
  - `playerctl` (recommended for MPRIS album art + accent extraction)
  - `python3-pillow` / `python-pillow` (optional, enables album art color extraction; falls back to `#8ec2ff` if absent)
  - Fonts: `Outfit` and `IBM Plex Mono` (recommended; install via distro packages or Google Fonts if missing)

## 2. Install Missing Dependencies (Ask First if `sudo` is Needed)

Map to the user's distro package manager:
- **Fedora:** `sudo dnf install -y cava playerctl python3-pillow qt6-qtshadertools`
- **Arch / CachyOS / EndeavourOS:** `sudo pacman -S --needed cava playerctl python-pillow qt6-shadertools`
- **Debian / Ubuntu / KDE Neon:** `sudo apt install -y cava playerctl python3-pillow qt6-shader-tools`
- **openSUSE:** `sudo zypper install -y cava playerctl python3-Pillow qt6-shadertools`

## 3. Run the Installer

From the repository root:

```bash
chmod +x install.sh uninstall.sh
./install.sh --apply-layout --build-lockscreen
```

Flags:
- `--apply-layout`: sets `com.obsidian.peaks` wallpaper, adds `com.obsidian.editorialclock`, and creates floating bottom-left (`com.obsidian.sysdock`) and bottom-right (`com.obsidian.mediadock`) docks.
- `--build-lockscreen`: compiles `tools/render_obsidian_peaks_4k.c` and sets `~/Pictures/Wallpapers/ObsidianPeaks4K.png` in `kscreenlockerrc`.
- `--no-theme`: keeps the user's current Plasma color scheme and desktop theme.

Restart Plasma if needed:
```bash
systemctl --user restart plasma-plasmashell.service
```

## 4. Verify Live Health

Check both services and verify zero QML errors:
```bash
systemctl --user is-active obsidian-telemetry.service plasma-plasmashell.service
curl -s http://127.0.0.1:38421/state.json
journalctl --user -u plasma-plasmashell.service -n 25 --no-pager | grep -iE "obsidian|error|ReferenceError" || echo "CLEAN"
```

## 5. Adapting to User Requests (Customization Recipes)

When the user asks for visual tweaks, edit the installed files under `~/.local/share/plasma/` (or edit in the repo and re-run `./install.sh`):

- **Switch between built-in color palettes (`ice`, `rose`, `emerald`, `amber`, `ember`):**
  - Run `obsidian-palette <name>` (or pass `--palette <name>` to `./install.sh`). This updates the KDE color scheme, `~/.config/obsidian-plasma/palette.json`, the live wallpaper default accent, and the floating system dock highlights immediately.
  - To regenerate the 4K lockscreen in the new palette, re-run `./install.sh --palette <name> --build-lockscreen`.
- **Use a custom hex accent color:**
  - Write normalized RGB values into `~/.config/obsidian-plasma/palette.json` (`{"name":"custom","hex":"#...","rgb":[r,g,b]}`).
- **Tune audio reactivity or terrain look:**
  - Edit `wallpapers/com.obsidian.peaks/contents/ui/obsidianpeaks.frag` and recompile with `qsb-qt6 --glsl "100es,120,150" --hlsl 50 --msl 12 -o obsidianpeaks.frag.qsb obsidianpeaks.frag`.
  - Keep `centerDip` >= `0.075` so mountain peaks stay clear of the centered clock.
- **Switch between 24h and 12h clock:**
  - Edit `Qt.formatDateTime(now, "HH:mm")` -> `"hh:mm AP"` in `plasmoids/com.obsidian.editorialclock/contents/ui/main.qml`.
- **Sync login screen wallpaper (optional, requires `sudo`):**
  - On **SDDM**: configure `Background=` in the active SDDM theme `theme.conf.user`.
  - On **Plasma Login Manager** (Fedora 45+): configure `Image=file:///.../ObsidianPeaks4K.png` under `[Greeter][Wallpaper][org.kde.image][General]` in `/etc/plasmalogin.conf` after copying the PNG to `/usr/share/wallpapers/`.

## 6. Safe Rollback

`install.sh` automatically backs up `~/.config/plasma-org.kde.plasma.desktop-appletsrc`, `plasmarc`, `kdeglobals`, and `kscreenlockerrc` into `~/.local/state/obsidian-plasma/backup-<timestamp>/`.
To remove everything cleanly, run `./uninstall.sh`.
