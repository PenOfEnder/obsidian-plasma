# Customization Guide

Reference for users and AI agents tuning Obsidian Plasma after installation.

## Palette & Accent Color

* **Default Accent:** `#8ec2ff` (normalized RGB: `0.557, 0.761, 1.000`).
* **Telemetry Fallback:** `DEFAULT_ACCENT` in `daemon/obsidian-telemetry`.
* **Widgets:** Accent highlights live in `plasmoids/com.obsidian.mediadock/contents/ui/main.qml` and `plasmoids/com.obsidian.sysdock/contents/ui/main.qml`.
* **System Colors:** `themes/color-schemes/ObsidianGraphiteGlass.colors`.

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
