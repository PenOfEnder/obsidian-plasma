# Obsidian Plasma

A lightweight, agent-ready KDE Plasma 6 desktop suite built around a dark Nordic Gunmetal & Obsidian aesthetic (`#8ec2ff` ice-blue accent + live MPRIS album-art tinting), procedural GLSL wallpapers, and floating glass docks.

Designed to work both via a standard `./install.sh` script and through any AI coding agent (Antigravity, Claude Code, Codex, Cursor, Gemini CLI) using the bundled [SKILL.md](skills/obsidian-plasma/SKILL.md).

## Showcase

### Ice Blue (Default)

![Obsidian Plasma Desktop - Ice](assets/desktop-full.png)

### Rose Quartz (`obsidian-palette rose`)

![Obsidian Plasma Desktop - Rose](assets/desktop-rose.png)

### Floating Docks (System Telemetry, Launcher, Media Controls)

![Obsidian Floating Docks](assets/docks-bar.png)

### Static 4K Lockscreen & Login Render (`render_obsidian_peaks_4k.c`)

![Obsidian Peaks 4K Lockscreen Preview](assets/lockscreen-preview.png)

## What is Included

* **Procedural GLSL Wallpapers (`wallpapers/`)**
  * `com.obsidian.peaks`: Ridged-multifractal alpine mountains reacting to live audio (`cava`), cursor movement, MPRIS accent color, CPU load, and power profile. Automatically pauses when windows are maximized or fullscreen.
  * `com.obsidian.caustics`: Liquid obsidian surface with optical caustics and chromatic dispersion.
  * `com.obsidian.liquidglass`: Subtle Nordic Gunmetal glass waves.
* **Plasma 6 Widgets (`plasmoids/`)**
  * `com.obsidian.editorialclock`: Minimal centered clock and date in `Outfit Light`.
  * `com.obsidian.mediadock`: Floating bottom-right MPRIS2 dock with album art, transport controls, multi-player switcher, accent progress bar, and scroll-wheel volume.
  * `com.obsidian.sysdock`: Floating bottom-left telemetry dock with clickable power profile switcher (`asusctl` or `powerprofilesctl`), GPU/CPU temperatures (NVIDIA, AMD, Intel), and battery status. Automatically hides unsupported sections on desktops.
* **Telemetry Daemon (`daemon/`)**
  * `obsidian-telemetry`: Lightweight Python daemon (~40 MB RAM) serving `http://127.0.0.1:38421/state.json` for audio spectrum, MPRIS accent color, temps, battery, and power profile switching.
* **Color Palettes & Full-Stack Sync (`themes/`, `tools/`, `daemon/`)**
  * 5 curated dark obsidian palettes switchable live via `obsidian-palette <name>` or `./install.sh --palette <name>`:
    * `ice`: Ice Blue (`#8ec2ff`) on Nordic Gunmetal (`ObsidianGraphiteGlass`)
    * `rose`: Rose Quartz (`#f29cb8`) on Obsidian Plum (`ObsidianRoseGlass`)
    * `emerald`: Emerald Mist (`#6fd8a8`) on Pine Obsidian (`ObsidianEmeraldGlass`)
    * `amber`: Amber Gold (`#f4c15d`) on Warm Charcoal (`ObsidianAmberGlass`)
    * `ember`: Burnt Ember (`#f28c52`) on Volcanic Obsidian (`ObsidianEmberGlass`)
  * Switching palette automatically adapts all 3 GLSL shaders, Plasma docks/menus, Kvantum/Qt apps (including Dolphin), GTK3/GTK4 apps, Kitty, Konsole, Starship prompt, Obsidian note vaults, 4K lockscreen wallpaper, and (on ASUS TUF/ROG laptops) the smooth keyboard RGB gradient (`daemon/obsidian-kbd-rgb`).
  * `ObsidianGraphite-Plasma` desktop theme.
  * `tools/render_obsidian_peaks_4k.c`: Fast C renderer that generates a static 4K (`3840x2160`) PNG matching the live shader and chosen palette for `kscreenlocker` and login screens.

## Quick Install (With an AI Agent)

Clone the repository and tell your agent:

> "Read `skills/obsidian-plasma/SKILL.md` and install Obsidian Plasma on my system."

The agent will detect your distro, GPU, laptop power backend, and display manager, install missing dependencies, apply the suite with automatic backups, and customize colors or layout on request.

## Manual Install

### 1. Dependencies

Install `cava`, `playerctl`, and `python-pillow` (optional, for album-art accent colors). Recommended fonts: `Outfit` and `IBM Plex Mono`.

```bash
# Fedora
sudo dnf install -y cava playerctl python3-pillow qt6-qtshadertools

# Arch / CachyOS / EndeavourOS
sudo pacman -S --needed cava playerctl python-pillow qt6-shadertools

# Debian / Ubuntu / KDE Neon
sudo apt install -y cava playerctl python3-pillow qt6-shader-tools
```

### 2. Run Installer

```bash
chmod +x install.sh uninstall.sh
./install.sh --palette ice --apply-layout --build-lockscreen
systemctl --user restart plasma-plasmashell.service
```

Switch palettes anytime without reinstalling:

```bash
obsidian-palette rose     # or: ice, emerald, amber, ember
```

Run `./install.sh --help` for flags (`--palette`, `--no-theme`, `--apply-layout`, `--build-lockscreen`).

### 3. Uninstall

```bash
./uninstall.sh
```

Config backups created before installation are preserved in `~/.local/state/obsidian-plasma/`.

## Credits & License

* Licensed under **GPL-3.0** (see `LICENSE`).
* `ObsidianGraphite-Plasma` desktop theme is derived from the **WhiteSur / Graphite** Plasma theme by [Vince Liuice](https://github.com/vinceliuice) (GPL-3.0).
