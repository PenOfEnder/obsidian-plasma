# Customization Guide

Reference for users and AI agents tuning Obsidian Plasma after installation.

## Palette & Accent Color

Built-in palettes (switch anytime via `obsidian-palette <name>` or `./install.sh --palette <name>`):

| Palette | Accent Hex | Normalized RGB | KDE Color Scheme |
| :--- | :--- | :--- | :--- |
| `ice` (default) | `#8ec2ff` | `0.557, 0.761, 1.000` | `ObsidianGraphiteGlass` |
| `rose` | `#f29cb8` | `0.949, 0.612, 0.722` | `ObsidianRoseGlass` |
| `emerald` | `#6fd8a8` | `0.435, 0.847, 0.659` | `ObsidianEmeraldGlass` |
| `amber` | `#f4c15d` | `0.957, 0.757, 0.365` | `ObsidianAmberGlass` |
| `ember` | `#f28c52` | `0.949, 0.549, 0.322` | `ObsidianEmberGlass` |

* Active palette config: `~/.config/obsidian-plasma/palette.json` (read live by `obsidian-telemetry` without restarting).
* When MPRIS media is playing, the wallpaper and media dock dynamically tint to the album art's vibrant accent color and smoothly return to the active palette accent when paused.

## Shader Tuning (`Obsidian Peaks`)

Edit `wallpapers/com.obsidian.peaks/contents/ui/obsidianpeaks.frag` and recompile:

```bash
QSB="$(command -v qsb-qt6 || command -v qsb)"
"$QSB" --glsl "100es,120,150" --hlsl 50 --msl 12 \
  -o wallpapers/com.obsidian.peaks/contents/ui/obsidianpeaks.frag.qsb \
     wallpapers/com.obsidian.peaks/contents/ui/obsidianpeaks.frag
```

Key parameters in `obsidianpeaks.frag`:
* `centerDip`: Depth of the central valley behind the clock (keep >= `0.075` so peaks do not overlap the clock).
* `rimWidth`: Width of the Fresnel ridge highlight.
* `audioGain` in `main.qml`: Controls bass/mid/treble attack, release, and sensitivity.

## Telemetry HTTP API (`127.0.0.1:38421`)

* `GET /state.json`: Returns live `bass`, `mid`, `treble`, `cpu`, `profile`, `profile_name`, `has_power_profile`, `cpu_temp`, `gpu_temp`, `battery`, `has_battery`, `on_ac`, `night`, `spotify_*`, and `accent_r/g/b`.
* `GET /art.jpg`: Cached album artwork for the active MPRIS player.
* `POST /cycle-profile`: Cycles `asusctl` or `powerprofilesctl` power profile.
* `POST /volume-up` / `POST /volume-down`: Steps PipeWire/PulseAudio sink volume by 5%.
