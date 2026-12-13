# Niri shell: handoff (checkpoint 2, 2026-12-12)

Build a personal desktop shell with Quickshell on niri, following the mockup.
This replaces checkpoint 1. Build **v1 only** first; the rest is backlog.

## Current status (2026-12-13, read first)
The user reports that the earlier design (through replay) is already implemented. Verify in the repo; "Build v1 only first" and the v1/backlog lists below are kept as reference, don't rebuild them.
Added since then, implement only what the repo lacks:
1. Greeter (`greeter.dc.html`)
2. Spicetify theme (`spotify.dc.html`, `spicetify/`)
3. Obsidian theme (`obsidian.dc.html`, `obsidian/`)
4. Template toggles for Spotify and Obsidian (`mockup.dc.html`)
5. Styled tray context menus (`mockup.dc.html`)

## History (read before touching code)
This file records **design** history. It does not record what was implemented: a Claude Code session may already have started from checkpoint 1. Before writing anything, read the repo, `git log` and any `PROGRESS.md`, report what exists, and reuse it.

### Checkpoint 1 (2026-12-12, first handoff to Claude Code)
**Initial direction:** glassmorphism + dynamic island + HUD details, floating top bar, desktop PC.

**Designed by then:**
- Five islands: windows, apps, central (now playing, else time + Mandarin date), tray (background apps), system (gear + power).
- Side panel (Avisos / Apps / Clima / Chat IA), with AI provider and model selection (Claude, ChatGPT, Gemini, local) using the user's plans.
- Dashboard (Resumen / Media / Rendimiento / Dev), media player switching, weather panel, notifications, control center.
- Settings window with Matugen dynamic light theme and storage, AI models as an expandable segment.

**Milestones it asked for:**
1. Repo skeleton, `Theme` singleton, config file, Matugen pipeline.
2. Top bar with the five islands (clock/date, real windows, MPRIS, tray).
3. Control center and power menu.
4. Notification server, central dashboard, media, weather.
5. Settings window, including storage.
6. AI chat.

**Open then, answered since:** default weather city (Santiago and Shanghai); Dev tab cards (see the mockup).

### Changes after checkpoint 1, in order
1. Added launcher, lock screen, polkit dialog, clipboard history, VRAM view, game mode, privacy indicators, capture/record, connected-board popup.
2. Santiago and Shanghai in clock and weather.
3. Bar editor in settings: position, component order, quick widgets.
4. Quick wallpaper picker with colors extracted from the image; online search (Wallhaven).
5. AI chat: bubble icon; three redesigns proposed, **B "Cápsula" chosen**, with effort bars.
6. Apps grouped by category.
7. Claude Code states in the central island.
8. Rendimiento, Dev and power menu redesigned.
9. Temperature and network left the bar; a game menu took their place, with Steam games as small icons (War Thunder first).
10. Animations: liquid style tried and **rejected**; **spring** applied.
11. File tray, per-app volume mixer, speaker icon instead of "VOL".
12. Settings: environments and processes, then work profiles.
13. Shortcut cheat sheet and update notice.
14. **All ETL/data-pipeline content removed** (work stuff; examples are now the shell itself and a firmware flash).
15. Scope cut to the v1 below.

### What this changes for checkpoint 1 work
- The v1 below replaces the old milestones. Old 1 and 2 are still valid (v1 items 1-3); the power menu from old 3 is v1 item 7, with a new design; the control center moved to the backlog.
- Anything built with ETL examples, `VOL` text, temperature/network in the bar, or the old power menu needs updating to match the mockup.

## Reference
- Design: https://claude.ai/artifact/HyZA4BEKA1Rf9GBhhhqunP
- `mockup.dc.html`: source of the main mockup (HTML/JS). **Where this document is silent or differs in detail, follow the mockup.** Visual and behavioral reference, not code to port. It does not render on its own.
- All data in the mockup is fake (games, processes, services, updates, shortcuts, weather, sizes).
- The bottom bar labeled NUEVO / DEMO ISLA only switches demo states. It is not part of the shell.
- Other boards: chat options (**B, "Cápsula", was chosen**) and a liquid-island animation (**not chosen**, spring was).

## Machine and scope
Personal desktop PC, RTX 3080 10 GB, 32 GB RAM. Uses: programming, electronics/hardware, games (War Thunder above all).
**No ETL or data-pipeline features.** Those belong to work, not to this PC.
Check the installed `quickshell` and `niri` versions and the distro first. Verify every API against the docs for those versions.

## Visual language
Glassmorphism + dynamic island + small HUD details. Floating bar. UI text in Spanish.
Fonts: Space Grotesk, a monospace for technical values, Noto Sans CJK for Chinese.
Theme: Matugen, dynamic **light** by default, dark optional.
Islands: opacity 82 % (min 70 % in light mode), blur 22 px, both configurable.
Click targets at least 44 px.

## Motion (spring)
- Island size and position: slight overshoot, about 0.55 s (`SpringAnimation` or an equivalent curve).
- Island content: cards fade up one after another, about 45 ms apart.
- Menus pop down from the top; the side panel slides in. Buttons sink slightly when pressed.
- One setting turns all animation off.
- niri window animations are configured separately in niri; tune them to match.

## v1
1. **Theme and config**: `Theme` singleton, JSON config, Matugen pipeline.
2. **Bar**: windows island (niri IPC event stream), apps island, central island, tray island (background apps with show/quit), system island (gear + power). Position top/left/bottom/right and component order are configurable.
3. **Central island**: now playing if any player is active, else time + date in Mandarin (`zh_CN`, `M月d日 dddd`). Santiago and Shanghai time (`America/Santiago`, `Asia/Shanghai`; never hardcode the offset).
4. **Launcher**: apps grouped by category (Dev, Electrónica, Juegos, Social, Media, Sistema), calculator, windows, `>` commands. Same categories in the side panel Apps tab.
5. **Notifications**: popup in the island, history grouped by app, do not disturb.
6. **Volume**: per-app mixer with output selector. Speaker icon: two waves, one wave below 40 %, cross when muted, headphones when that output is selected.
7. **Power menu**: lock, suspend; log out, reboot and power off open a second confirmation view that lists what would be interrupted.

## Backlog (after v1 is in daily use; order is a suggestion)
- **Control center** (right click on gear): brightness, volume, mic; quick tiles.
- **Game menu** (gamepad button in the tray island): installed Steam games as small icons with the pinned one first (War Thunder), right click to pin; game mode; VRAM usage and unload; CPU/GPU temperature and network line.
- **Claude Code in the island**: permission request, working, finished.
- **Side panel**: opens from the apps island, tabs Avisos / Apps / Clima / Chat IA.
- **Weather**: chip in the bar and panel with Clima / Aire / Viento modes, 6-day and hourly curves, rain animation, Santiago and Shanghai.
- **Media**: switch between active MPRIS players; circular visualizer around the cover art (cava).
- **AI button**: chat-bubble icon (the default of the variants in settings).
- **Dashboard**: Resumen / Media / Rendimiento (CPU, GPU, VRAM, RAM, history, top processes) / Dev (repo, firmware build and flash steps, services, serial device, Claude Code).
- **Settings window**: Cuenta, General, Fondo, Tema, Almacenamiento (AI models as their own segment), Entornos y procesos, Barra e islas, Chat IA, Pantalla y audio, Avanzado.
- **Profiles**: Normal (Ollama only), Programar (Docker, PostgreSQL, API server, Ollama), Electrónica (serial monitor), Jugar (stop services, game mode, headphones). Also `>` commands.
- **AI chat** (design B): composer with a "model · effort" chip opening a popover with provider, model and effort bars. Attach a file from the tray.
- **File tray**: drop files on the island, send them to chat or drag them out.
- **Wallpaper picker** outside settings, with Wallhaven search.
- **Shortcut cheat sheet**, **update notice**, lock screen, polkit agent, clipboard history, capture/record/OCR, mic/camera/screen privacy indicators, connected-board popup.

## Integration notes
- Theme: a Matugen template writes `colors.json`; read it with `FileView` (`watchChanges`) + `JsonAdapter`. Pass `--source-color-index` so matugen never prompts.
- Blur: niri layer rules; give each surface its own `namespace`.
- Media `Mpris`, audio `Pipewire` (streams and default sink), tray `SystemTray`, apps `DesktopEntries` (`categories` is often wrong: allow a JSON override).
- Games: library folders in `steamapps/libraryfolders.vdf`; one `appmanifest_*.acf` per game. Skip Proton, Steam Linux Runtime and Steamworks. Launch with `steam -applaunch <appid>` (War Thunder is 236390).
- Performance: `/proc/stat`, `/proc/meminfo`, a streaming `nvidia-smi` query. Sample faster only while the view is visible.
- VRAM: unload Ollama models with `keep_alive: 0`, automatically in game mode.
- Services: `systemctl --user`; system units go through polkit. Confirm before killing a process; never offer it for niri or Quickshell.
- Cheat sheet: parse `binds` in niri's `config.kdl`, following `include`s, using `hotkey-overlay-title` when present. niri already has its own hotkey overlay; this is a themed replacement.
- Claude Code: a `PermissionRequest` hook sends the request to a Quickshell `SocketServer`, waits for the click and prints `hookSpecificOutput.decision.behavior` = `allow` or `deny`. If the shell is not running, exit without a decision. Show the full command, never truncated; no "allow always"; no Enter shortcut.
- AI chat: official CLIs with the user's own plans, personal use only (`claude -p`, `codex exec --json`, `agy -p`, Ollama HTTP API).
  - Never extract or reuse OAuth tokens. Run the CLIs with tools disabled or read-only.
  - Pass the prompt as an argument in a `Process` command array, never through `sh -c`.
  - `ANTHROPIC_API_KEY` in the environment may bill the API instead of the plan.
  - Model names and effort levels in the mockup are placeholders: list what each CLI actually offers.
- Wallhaven: `GET https://wallhaven.cc/api/v1/search` with `purity=100`, `atleast=1920x1080`; respect the rate limit.
- Weather: Open-Meteo, no key.

## Proposed keybinds
Check them against the current config before adding any. `Mod+D` replaces the default launcher bind.

| Action | Keys |
|---|---|
| Launcher | Mod+D |
| AI chat | Mod+A |
| Clipboard | Mod+Alt+V |
| Wallpapers | Mod+Alt+W |
| Lock | Super+Alt+L |
| Cheat sheet | Mod+Shift+/ |

## Verify early
1. Suspend and resume with the NVIDIA driver (may need `NVreg_PreserveVideoMemoryAllocations=1` and the `nvidia-suspend`/`nvidia-resume` services).
2. Whether the Claude Code terminal prompt is shown while the permission hook is waiting.
3. Drag and drop from a layer-shell surface into a niri window.
4. Brightness over DDC/CI on this monitor.

## Ground rules
- One milestone at a time, commit each, stop for review.
- Show the diff before changing anything in `~/.config/niri`, and back it up.
- The notification server replaces mako/dunst: ask before disabling it.
- Leave unimplemented controls visibly disabled instead of faking them.

## Open questions
- Which distro and package manager (the mockup's update list assumes Arch).
- Which games, services and electronics tools are actually installed.

## Greeter (login screen at boot) — new, not yet implemented by any earlier milestone
Reference: `Greeter.dc.html` (in the handoff folder: `greeter.dc.html`). Same role as ReGreet, built in Quickshell. Same visual language as the lock screen.

UI: user picker plus "Otro" (manual username), password with show/hide, session selector (last used preselected, plus custom command), keyboard layout, suspend / reboot / shutdown (the last two need a second click), top status island (welcome, authenticating, wrong password, Caps Lock, confirmation), "starting session" state. The bottom demo bar is mockup only. The Steam gamescope entry is an example; list only sessions that exist.

Implementation:
- `Quickshell.Services.Greetd`: `createSession(user)`; answer `authMessage(message, error, responseRequired, echoResponse)` with `respond()`; handle `authFailure` and `error`; on `readyToLaunch` call `launch(command)`. Don't assume there is exactly one password prompt. Finish animations before `launch`.
- Sessions from `/usr/share/wayland-sessions/*.desktop`. Commands are argv lists, never concatenated shell strings.
- Separate, small config installed system-wide and run by greetd inside a minimal compositor (niri with its own config, or cage). The compositor must exit after launch.
- The greeter user can't read the user's home. The shell exports wallpaper and colors to a shared directory the greeter only reads. Last user and session go in the greeter's state directory. Never log or store the password.
- Weather may be unavailable before the network is up: use the cached value or hide it.

Safety, in this order:
1. Build a preview mode (no `GREETD_SOCK`: fake auth) and test with `qs -p`.
2. Back up `/etc/greetd/config.toml` (or note the current display manager) and show the diff before changing anything under `/etc`.
3. Confirm the user can reach a TTY (Ctrl+Alt+F2) and write down the exact rollback commands before enabling it.
4. Test on this NVIDIA machine with a reboot only after 1–3.

## Music client theme (Spicetify) — new, not yet implemented
Reference: `Spotify.dc.html` (handoff: `spotify.dc.html`): palette, radius, gaps and states. It is a color/shape concept on a generic player layout; keep the real client's layout and only theme it. The top bar in that board is the shell, not part of the client. Palette dots and the light/dark button are mockup only.

Starter files in `spicetify/` (untested):
- `color.ini.template`: matugen template that produces scheme `matugen`.
- `user.css`: rounded glass-like panels. Verify every selector with DevTools on the installed client version.

Plan:
1. Check the Spotify package type and that the Spicetify version supports it. Say what will be modified (Spicetify patches the client's files) and back up before the first `spicetify backup apply`.
2. Theme folder `~/.config/spicetify/Themes/NiriGlass/` with `color.ini` (generated) and `user.css`; set `current_theme NiriGlass`, `color_scheme matugen`.
3. Add the matugen template with a post hook that applies without restarting (`spicetify apply -n`), or use `spicetify watch -s` for live reload.
4. Follow the shell's light/dark mode.
5. Optional: translucency through a niri window-rule, after checking readability.
Rollback: `spicetify restore`. Client updates can break the theme: `spicetify restore backup apply`.

## Notes app theme (Obsidian) — new, not yet implemented
Reference: `Obsidian.dc.html` (handoff: `obsidian.dc.html`): palette, radius and states only; keep the app's own layout. Palette dots and light/dark button are mockup only; the top bar is the shell.
Starter (untested): `obsidian/matugen-shell.css.template`, with `.theme-dark` and `.theme-light` blocks so it follows the app's mode.
1. Ask which vaults to theme. Output path: `<vault>/.obsidian/snippets/matugen-shell.css`, one matugen template entry per vault.
2. The user enables the snippet once in Settings → Appearance → CSS snippets; no restart or post hook needed.
3. Don't touch notes or other `.obsidian` settings. If the config folder is synced, say that colors will travel to other devices.

## Template toggles (Settings → Tema → "Aplicar tema a")
`Main.dc.html` now lists Spotify and Obsidian next to the other matugen templates. A toggle only enables or disables that matugen template entry (and its post hook). Turning it on must not install or patch anything by itself: first-time setup follows the two theme sections above. Discord is intentionally out of scope.

## Tray context menus (right island)
Today the implementation shows the app's native, unstyled menu on right click. Replace it with a shell-styled popup (see `Main.dc.html`: right-click a tray icon).
- Behavior: left click `activate()`, middle click `secondaryActivate()`, right click opens the menu. Items with `onlyMenu` open the menu on left click too. Close on outside click and Esc.
- Data: `SystemTrayItem.menu` through `QsMenuOpener`; render `children` (`text`, `enabled`, `isSeparator`, `buttonType`, `checkState`, `icon`, `hasChildren`), call `triggered()`. Submenus use another opener.
- Entries come from each app: never hardcode or translate them. The ones in the mockup are examples.
- Strip mnemonic underscores from labels (Discord currently shows "Voice _Video").
