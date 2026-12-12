# Niri shell: handoff (checkpoint 1, 2026-12-12)

Build a personal desktop shell with Quickshell on niri, following the mockup.

## Reference
- Design: https://claude.ai/artifact/HyZA4BEKA1Rf9GBhhhqunP
- `mockup.dc.html`: source of that mockup (HTML/JS). It is a visual and behavioral reference, not code to port. It does not render on its own.
- All data in the mockup is fake (tracks, notifications, weather, disk sizes, palette).

## Machine
Personal desktop PC, RTX 3080 10 GB, 32 GB RAM. Used for development/data and electronics.
Check the installed `quickshell` and `niri` versions first and verify every API against the docs for those versions.

## Visual language
Glassmorphism + dynamic island + small HUD details. Floating top bar. UI text in Spanish.
Fonts: Space Grotesk, plus a monospace for technical values and Noto Sans CJK for Chinese.
Theme: Matugen, dynamic **light** by default, dark optional.
Islands: opacity 82 % (min 70 % in light mode), blur 22 px, both configurable.
Click targets at least 44 px.

## Components
Top bar, left to right:
1. **Windows island**: one dot per window, active one elongated (niri IPC event stream).
2. **Apps island**: notifications, app grid, weather chip, AI button. Each opens a left side panel with tabs Avisos / Apps / Clima / Chat IA.
3. **Central dynamic island**: now playing if any player is active, otherwise time + date in Mandarin (`zh_CN`, `M月d日 dddd`). Click opens a dashboard: Resumen / Media / Rendimiento / Dev. It also morphs for volume, notification, pipeline job and serial events.
4. **Tray island**: background apps (Steam, Discord, WeChat, Spotify), per-app show/quit menu, temperature, network, volume.
5. **System island**: gear (left click = settings, right click = control center) and power menu (lock, suspend, log out, reboot, power off; the last three ask for confirmation).

Panels and windows:
- **Media**: switch between active MPRIS players; circular visualizer around the art (cava).
- **Notifications**: grouped by app, expandable, do not disturb.
- **Weather**: Clima / Aire / Viento modes, 6-day and hourly curves, rain animation. Open-Meteo, no key.
- **Control center**: brightness (ddcutil), volume, mic sliders; tiles for network, Bluetooth, caffeine, mic, sound, appearance, DND, night light.
- **Settings**: Cuenta, General, Fondo, Tema, Almacenamiento, Barra e islas, Chat IA, Pantalla y audio, Avanzado. Cuenta is the landing page: banner, avatar, user@host, uptime, network, two columns of cards.
  - Tema: source (wallpaper or color), light/dark, scheme, contrast, palette, template targets.
  - Almacenamiento: usage bar by category; "Modelos de IA" is its own expandable segment with per-model size and delete with confirmation.

## Integration notes
- Colors: a Matugen template writes `colors.json`; read it with `FileView` (`watchChanges`) + `JsonAdapter`. Pass `--source-color-index` so matugen never prompts.
- AI chat uses the official CLIs with the user's own plans (personal use only): `claude -p`, `codex exec --json`, `agy -p`, and Ollama's HTTP API for local models.
  - Never extract or reuse OAuth tokens. Run the CLIs with tools disabled or read-only.
  - Pass the prompt as an argument in a `Process` command array, never through `sh -c`.
  - `ANTHROPIC_API_KEY` in the environment may bill the API instead of the plan.
  - Model names in the mockup are placeholders: list what each CLI actually offers.
  - Unload local models when idle (`keep_alive: 0`) to free VRAM.
- Storage: Ollama `/api/tags` and `du` for sizes; `ollama rm` to delete. Only delete after confirmation.
- Blur comes from niri layer rules; give each surface its own `namespace`.

## Milestones (one at a time, commit each, stop for review)
1. Repo skeleton, `Theme` singleton, config file, Matugen pipeline.
2. Top bar with the five islands (clock/date and real windows, MPRIS, tray).
3. Control center and power menu.
4. Notification server, central dashboard, media, weather.
5. Settings window, including storage.
6. AI chat.

## Ground rules
- Show me the diff before changing anything in `~/.config/niri`, and back it up.
- The notification server replaces mako/dunst: ask before disabling it.
- Leave unimplemented controls visibly disabled instead of faking them.

## Open questions
- Default weather city.
- Which cards the Dev tab should have.
