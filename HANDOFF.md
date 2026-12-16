# Niri shell: handoff (checkpoint 2, 2026-12-12)

Build a personal desktop shell with Quickshell on niri, following the mockup.
This replaces checkpoint 1. Build **v1 only** first; the rest is backlog.

## Current status (2026-12-16, read first)
The user reports these as already implemented: the earlier design (through replay), automatic game mode, and items 1-5 below. Don't rebuild them; "Build v1 only first" and the v1/backlog lists below are reference only.

Done (their sections below are reference):
1. Greeter (`greeter.dc.html`)
2. Spicetify theme (`spotify.dc.html`, `spicetify/`)
3. Obsidian theme (`obsidian.dc.html`, `obsidian/`)
4. Template toggles for Spotify and Obsidian (`mockup.dc.html`)
5. Styled tray context menus (`mockup.dc.html`)
6. Network and ports section (`mockup.dc.html`) (reported implemented 2026-12-16)
7. Nautilus theme (`nautilus.dc.html`, `nautilus/`), including its "Nautilus" template toggle (reported implemented 2026-12-16)
8. Expanded Settings window (`mockup.dc.html`), see "Settings expansion" (reported implemented 2026-12-16)
9. Animated weather (`clima.dc.html`), see "Weather animations" (reported implemented 2026-12-16)

Pending, implement these:
10. Icon set for the whole shell (`iconos.dc.html`, `icons/`), see "Icon set"
11. Study, focus and project islands (`enfoque.dc.html`), see "Study and focus features"
12. Messages window for WhatsApp and Instagram (`mensajes.dc.html`), see "Messages window"
13. Notification redesign (`notificaciones.dc.html`), see "Notification redesign"

Out of scope for now: the Zed theme (`deferred/zed.dc.html`, `deferred/zedb.dc.html`, `deferred/zed/`). The user will do it later. Do not implement it, and do not add a "Zed" chip to "Aplicar tema a". Its sections at the end of this file are kept only as notes.

Suggested order: 10 first (everything else uses the icons and it is mostly mechanical), then 11 (adds a Settings section and island states), then 13 (toasts; do it before 12 so messages reuse them), then 12 (reuses the notification history and focus mode from 11).

Verify per item before moving on:
- 13: five levels render with distinct colour, icon and tag; info, message and success toasts close by themselves and show the time bar; critical ones stay until dismissed; in Do Not Disturb only critical ones appear; every action button is at least 40 px tall and the close button 44 px; with reduced motion on, no entrance or ring animation plays.
- 12: no script is injected into the web pages and nothing reads message content from them; closing the window keeps the session; deleting the profile folder logs the user out; the preview-hiding switch also applies to what is saved in the history.
- 11: each feature works with the others off; the translator never sends text to a cloud service unless the user turns that on; focus mode can be ended from the island at any time; notification history respects its retention limit and its excluded apps.
- 10: no icon font, emoji or text glyph is left in the bar, island, panels and Settings; every icon follows the primary color and the Matugen theme; icons stay sharp at 16, 20, 24 and 32 px.
- 6: closing a port asks twice; nothing is closed without confirmation; the electronics flag stays off by default.
- 8: `niri validate` passes after any generated niri include; a shortcut conflict shows a warning; "Restablecer" restores defaults; a backup exists before the first write.
- 9: no dropped frames on the island with weather visible; animation stops when the island or panel is hidden and when reduced motion is on.
- 7: the generated file exists only while its toggle is on; the user's own `gtk.css` is never overwritten without a shown diff.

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

## Network and ports (Settings → Red y puertos) — new, not yet implemented
Reference: `mockup.dc.html` (Settings section, plus the "Puerto" island state). All data there is fake. Files stay in Nautilus and Yazi; no file manager is planned.

- Tabs: Ports / Connections / Devices. Header: LAN IP, latency, number of listening ports exposed to the LAN.
- Ports: `ss -H -tulnp`. Scope "local" only for loopback binds; anything else shows as LAN. Without root, `ss` hides other users' processes: show "Requires admin", never elevate silently. Copy `host:port`.
- Close: two clicks, SIGTERM, only the user's own processes; services and containers are stopped through systemd or docker, not by killing the PID. Re-check that the PID still owns the port right before signaling. Never offer it for niri or quickshell.
- Connections: `ss -H -tunp`, grouped by process. Per-app traffic needs an extra tool (for example `nethogs`, which needs privileges): ask before installing or granting anything; hide the rate column otherwise.
- Devices: NetworkManager and BlueZ (check what the machine uses), serial ports from `/dev/serial/by-id`, LAN neighbors from `ip neigh`. "Scan" runs only on click and only on the local subnet, never automatically.
- New-listener alert: poll every few seconds, only while enabled; show the island once per new LAN-exposed port. Passwords and process arguments are never shown or logged.

## Nautilus theme — new, not yet implemented
Reference: `nautilus.dc.html`; template: `nautilus/matugen-nautilus.css.template` (untested against a running Nautilus). Appearance only: no forking, no new buttons or widgets. The "DEMO" strip in the mockup is not part of the app.

- Matugen writes `~/.config/gtk-4.0/matugen-nautilus.css`; add `@import url("matugen-nautilus.css");` to `gtk.css` without overwriting it. Back up and show the diff first.
- Everything is scoped to `window.nautilus-window`, so other libadwaita apps are not affected. Needs a libadwaita with CSS variables (1.6+): check the installed version.
- Blur, in niri (show the diff, run `niri validate`):

```kdl
window-rule {
    match app-id="^org\\.gnome\\.Nautilus$"
    draw-border-with-background false
    background-effect {
        blur true
    }
}
```

- Verify selectors with `GTK_DEBUG=interactive nautilus`. The template uses `colors.*.default`, so it follows matugen's current mode: confirm Nautilus light/dark matches it.
- Folder icons come from the icon theme, not from CSS. Accent-tinted folders need a recolorable icon theme: propose it, do not install it unasked.
- Settings → Tema → "Aplicar tema a" has a "Nautilus" toggle: off removes the `@import`.

## Electronics module — feature flag, OFF by default
The user has no electronics hardware yet but wants the code in place, disabled. Reference: Settings → Red y puertos → Dispositivos → "Electrónica" switch in `mockup.dc.html`.

- Config key `electronics.enabled`, default `false`. Persist it with the other shell settings.
- While off, nothing electronics-related runs: no serial-port watching (`/dev/serial/by-id`), no ESP32 discovery on the LAN, no "board connected" popup, no serial monitor island. The related cards and islands are hidden, not greyed out. Router and printer remain under "En tu red".
- Turning it off while the monitor or board island is open closes it.
- Applies to everything already described as electronics in this file: board popup, serial monitor, serial ports, ESP32 on the LAN.
- Keep the code behind the flag (lazy-loaded if easy) so it costs nothing when disabled.

## Settings expansion — new, not yet implemented
Reference: Settings window in `mockup.dc.html`. All values there are demo defaults.

Structure
- Left menu is grouped (Personal, Escritorio, Entrada, Sistema, Datos y seguridad) and scrolls. Search box at the top filters every setting by name, hint or section and jumps to it.
- New sections: Ventanas y niri (`win`), Notificaciones (`notif`), Atajos de teclado (`keys`), Entrada (`input`), Energía y juegos (`power`), Inicio y servicios (`start`), Privacidad (`priv`). They are data-driven from the `RICH` table in the mockup: one row = id, label, type (`sw` switch, `seg` options, `sl` slider, `key` shortcut, `btn` action), default, options, hint. Build the real settings page from one equivalent schema so the search, the "modified" marker and the per-row reset come for free.
- Icons: every menu entry, group and row has a line icon (24 px grid, 1.8 stroke, `currentColor`). Rows pick theirs from keywords in the label, falling back to their section's icon; keep one icon set (for example Material Symbols or the system icon theme) and give each schema row an explicit `icon` field instead of keyword matching.
- Every row shows a reset button when it differs from its default; each section has "Restablecer sección" and a modified count.

Where each setting is stored and applied
- Shell-only settings (notifications, privacy, game mode, startup list): the shell's own JSON config.
- niri settings (`win`, `input`, `keys`, part of `start`): the shell writes ONE generated file, e.g. `~/.config/niri/shell-generated.kdl`, and the user's `config.kdl` only gets one `include` line (niri 26.04 supports includes; check the exact syntax in the docs). Never rewrite the user's own config.
- Before applying: write to a temp file, run `niri validate`, show the diff, ask for confirmation, keep a backup, and keep the previous generated file for rollback. The keys named in each row's hint (for example `layout.gaps`, `focus-follows-mouse`) are niri config options; confirm each exists in the installed version.

Shortcuts editor
- Click a shortcut, then press the new combination. Esc cancels. The modifier chips exist because the browser mockup cannot capture Super; the real implementation can read modifiers directly and may drop them.
- Combination format: `Mod+Ctrl+Shift+Key` with niri key names. Detect conflicts across ALL shortcuts and warn on both rows; do not silently overwrite. Offer "Restablecer todos".
- The cheat sheet (Mod+Shift+/) must read from the same bindings, not from a second list.
- Mod+R, Mod+O etc. are niri's own binds: warn before the user removes the only way to open the shell menu or quit niri.

Risky items (do not apply silently)
- GPU power limit (`nvidia-smi -pl`) needs root: show the exact command and ask.
- Input method (fcitx5), cursor theme and environment variables need a session restart: tell the user.
- Startup entries: edit only entries the shell created; list the rest read-only.

## Zed theme (v2) — DEFERRED, out of scope for this handoff
Reference: `deferred/zed.dc.html`; template: `deferred/zed/matugen-zed.json.template` (untested against a running Zed; the key names come from memory of Zed's theme schema, so validate them against the installed version). Appearance only. The "DEMO" strip (palette, glass/solid, light/dark) is not part of Zed.

- Matugen writes `~/.config/zed/themes/matugen.json` (a theme file with a dark and a light variant). The user then selects "Matugen Dark" or "Matugen Light" once in Zed (`theme` in settings.json, or `{"mode": "system", "light": "Matugen Light", "dark": "Matugen Dark"}`). Do not overwrite the user's settings.json without showing the diff.
- Glass: `background.appearance: "blurred"` in the theme, plus semi-transparent panel colors (the alpha suffixes in the template). Real blur on niri also needs the window rule from the Nautilus section, matching Zed's app-id (check it with `niri msg windows`). Solid mode: switch the theme's `background.appearance` to `"opaque"` and drop the alpha.
- The mockup also shows Zed features the theme does not change (Git panel, terminal panel, agent panel with Claude Agent and Codex, minimap, diagnostics, command palette). They are there to judge how the colors look, not to be built.
- Settings → Tema → "Aplicar tema a": add a "Zed" toggle (off removes the generated file).
- Check that text contrast stays readable at the alpha values used; adjust alpha if the wallpaper makes the editor hard to read.

### Zed B — "islands" alternative (`deferred/zedb.dc.html`, same Matugen template) — DEFERRED
Same theme template as v2; only the layout concept differs, and it is not implemented in Zed itself (Zed's layout is not themeable this much). Treat it as a visual direction: what is achievable is the theme (transparent panels, `blurred`, tinted syntax). Ideas in the mockup that Zed cannot do natively and should not be built as hacks: the morphing top island, floating tool rail, and the agent bubble. Ideas that map to real Zed features: inline agent suggestion with Accept/Discard, focus mode (dimming lines outside the current block, via the editor's active-line settings), git history as a timeline, project search results list.

## Weather animations (`clima.dc.html`) — new, not yet implemented
Reference board: nine conditions, each drawn as stacked layers; the mockup uses CSS, so translate it to QML (do not use GIFs or video: no smooth alpha, heavy, and not tied to live data). The mockup's DEMO strip (time, intensity, wind, city, pause) only simulates inputs; in the shell they come from the weather service already used by the widget.

Layers, back to front (each is optional per condition):
1. Sky: vertical gradient by time of day (dawn, day, dusk, night), tinted slightly with the Matugen primary (about 14 percent). Gray palette for overcast conditions, dark palette for storms.
2. Stars (night, clear/partly/wind only) with a twinkle.
3. Sun (core, glow, slowly rotating rays) or moon (crescent). Dimmed behind haze for cloudy and fog; absent for rain, storm, snow, hail.
4. Mountain silhouette along the bottom (Santiago's cordillera). Skip it in the small circular icons.
5. Clouds: soft overlapping ellipses, count by condition (partly 3, cloudy 6, rain 6, storm 7, snow 5, hail 6, wind 4, fog 2). They drift back and forth; with strong wind they scroll across.
6. Precipitation: rain (thin streaks, tilted by wind, splashes on the ground for medium and high), snow (sway), hail (fast, larger, round).
7. Storm: flash overlay plus a lightning bolt, in sync, about every 6 to 8 seconds.
8. Fog: four wide blurred bands moving slowly. Wind: horizontal streaks.

Mapping from the weather service (assumes Open-Meteo style WMO codes; adapt to whatever the existing service returns):
- Condition: 0 clear; 1-2 partly; 3 cloudy; 45, 48 fog; 51-67 and 80-82 rain; 71-77 and 85-86 snow; 95 storm; 96 and 99 storm with hail (use hail layer on top); wind condition when gusts are high and the sky is otherwise clear or partly.
- Intensity (low, medium, high) from precipitation in mm per hour, for example under 1, 1 to 4, over 4. Wind (calm, breeze, strong) from wind speed, for example under 15, 15 to 35, over 35 km/h. Tune the thresholds.
- Time of day from sunrise and sunset: dawn and dusk within about 45 minutes of each, otherwise day or night. Each city (Santiago, Shanghái) uses its own sun times.

Where it is used: the weather widget background, the compact island (a small circle, about 42 px, fewer particles, no mountains) and the bar icon (about 26 px).

Performance and behavior:
- Particle counts in the mockup are a starting point (rain 28, 60, 110 for the large scene by intensity). Scale them with the area and cap them. Prefer one ParticleSystem or a single Canvas/ShaderEffect per scene, not hundreds of Items.
- Stop animating when the weather view or island is not visible, and in automatic game mode. Honor a reduced-motion setting by showing a static frame.
- Keep the scene transparent outside its rounded mask, and keep text on top readable (the mockup puts a dark gradient scrim under the text).
- Settings → Apariencia: add a "Clima animado" switch (on by default) and an "Intensidad de efectos" choice (full, reduced, static).

## Icon set (`iconos.dc.html`, `icons/`) — new, not yet implemented
97 original icons in one consistent style, so the whole shell reads as one system. Groups: sistema, hardware, ventanas, dev, media, archivos, clima, otros. The board lets you search, filter, change size and stroke, and shows them in context (bar, island, Settings navigation).

Style rules (keep them when adding icons):
- 24 x 24 grid, 1.75 stroke, round caps and joins, no fill, about 2 px padding inside the grid. One idea per icon, no decorative detail that disappears at 16 px.
- Dots are zero-length paths (`M12 19.3h.01`) with the round cap, so they scale with the stroke. Wider dots use `stroke-width="3"`.

Files:
- `icons/white/<id>.svg`: white stroke, for Quickshell. Tint at runtime.
- `icons/currentcolor/<id>.svg`: `currentColor`, for web or GTK use.
- `icons/sprite.svg`: all icons as `<symbol>`s. `icons/icons.json`: id, group and Spanish name (use it for search and for tooltips).

Using them in Quickshell:
- Load with `Image { source: Qt.resolvedUrl("icons/white/wifi.svg"); sourceSize: Qt.size(24, 24) }` (always set `sourceSize` so the SVG is rasterized at the real size, including the display scale) and tint with `MultiEffect { colorization: 1; colorizationColor: Theme.primary }`, so Matugen recolors them. Wrap it in one `Icon.qml` component with `name`, `size` and `color`, and use only that component everywhere.
- Stroke width: keep 1.75 for 20 to 24 px. For 16 px use the same file; if it looks heavy, generate a variant with `stroke-width="1.5"` rather than editing paths.

Where they replace what exists:
- The mockup's own icon table (`IC`, `SEC_IC`, `KW`, `icoStyle`, `iconFor` in `mockup.dc.html`) was a first pass. Map each name to an id in this set (for example the network section to `network`, power to `bolt`, windows to `window`, shortcuts to `keyboard`) and remove the old table. Settings rows should use an explicit `icon` field, not keyword guessing.
- Bar, island, quick settings, power menu and Settings navigation: replace any emoji, icon-font glyph or text symbol.
- Do not draw brand logos (Steam, Discord, Spotify, WeChat). For app entries and tray icons use the app's own icon from the system icon theme (`Quickshell.iconPath(...)` or the desktop entry), and use `apps` or `gamepad` as a neutral fallback.
- Weather: use the animated scenes from the weather item for the widget, island and bar. The `clima` group here is only for static places (lists, tooltips, notifications).

Known small issue: the `battery-charging` bolt gets crowded at 16 px; redraw it with a taller battery body if it looks muddy.

## Study and focus features (`enfoque.dc.html`) — new, not yet implemented
Five features that use the central island (or a panel next to it). The board is interactive; its DEMO strip only switches the state. Everything runs locally on the personal PC. The mockup uses the icon set from item 10.

Settings: add a section "Estudio y enfoque" (and extend Notificaciones) with the options named below. Each feature has its own on/off switch, default on for HSK and history, on for the others too but never starting anything by itself.

1. HSK vocabulary cards (central island at rest)
- Compact: hanzi, pinyin, HSK level. Click expands: meaning hidden until "Mostrar significado", then three grades: Otra vez (about 10 min), Bien (about 1 day), Fácil (about 4 days). Footer shows reviews done today against the daily goal (default 10).
- Spaced repetition: a simple SM-2-style scheduler (interval and ease per card), stored locally (JSON or SQLite under `~/.local/share/`). The deck is a file the user provides or edits (hanzi, pinyin, Spanish, level); do not scrape a vocabulary site. Start with a small sample deck.
- Priority at rest: media playing still takes the center island, as designed before. When nothing plays, the island shows the date and time in Mandarin. Add a setting "Tarjeta en reposo": alternate with the clock (default: show the due card for about 10 seconds every minute), always, or never. Only show a card when one is due.
- Cards can be added from the translator ("Guardar en HSK").

2. Quick translator
- Shortcut `Super+T` (configurable, must not clash with the existing keybinds): translate the current selection and show a card under the island, with the source text, pinyin, the translation, "Copiar" and "Guardar en HSK", and a button to swap direction (ZH to ES, ES to ZH).
- Read the selection from the Wayland primary selection (`wl-paste --primary`), so the user does not have to copy first.
- Translation uses a local model through the Ollama service already planned for the shell (the mockup shows a Qwen model on the RTX 3080; make the model a setting). Pinyin should come from a local pinyin library, not from the model, for accuracy. No cloud provider by default; if the user adds one later, show it clearly on the card.
- Close with Esc or the close button; the card never steals focus from the app.

3. Pomodoro and focus
- Timer on the island: compact shows a progress ring, remaining time, "Enfoque 2/4" and how many notifications were held; a pause/resume button. Expanded: duration (25 or 50 min), break length, and switches for "No molestar", "Silenciar Discord" and "Vincular con Claude Code".
- No molestar: hold incoming notifications in the shell's own notification model and mark them as held; on session end, show a short summary ("3 retenidas") that opens the history filtered to those. Do not touch other apps' own settings.
- Silenciar Discord: mute its audio stream through PipeWire (for example `wpctl` on that stream) and hold its notifications in the shell. Do not use Discord's API, RPC or any token, and do not read its data.
- Vincular con Claude Code: only detects whether a coding session is running (for example a `claude` process in the current repo) to start and stop the timer together and to log time per project. Read-only: do not read its files, history or credentials.
- Ending or skipping a focus session must always be possible from the island, and everything it changed (muted stream, held notifications) must be restored.

4. Project panel
- When a terminal or editor window is focused, resolve its working directory (from the window's process, `/proc/<pid>/cwd`) and, if it is inside a git repo, offer the project state on the island: name, branch with ahead/behind, uncommitted changes (M and A files), services running, and an "Abrir en" button with Zed or Code-OSS (default configurable) that runs `zed <path>` or `code-oss <path>`.
- Use `git status --porcelain=v2 --branch` with a short timeout and no network access. Services come from the existing Settings "ambientes" module (Ollama, Docker, Postgres); do not start or stop anything from here without a confirmation.
- Only show it for repos, and let the user hide specific paths.

5. Notification history
- A panel opened from the notifications widget (and from the focus summary): a searchable list of past notifications with filter chips (Todas, Retenidas, and one per app), a dismiss button per item, and an "retenida en enfoque" marker.
- Persist to a local store with a retention limit (default 500 items or 30 days) and an "excluded apps" list whose message bodies are not saved. Add "Borrar historial" with a confirmation. Do not sync it anywhere.
- App icons: use each app's own icon, or the neutral icons from the set; do not draw brand logos.

Verify: the translator and the HSK scheduler work offline; focus sessions leave no muted streams after ending; deleting the history actually deletes the file contents.

## Messages window (`mensajes.dc.html`) — new, not yet implemented
Purely personal use. One window with two tabs, WhatsApp and Instagram, that hosts the OFFICIAL web clients, plus shell integration. The mockup draws a neutral placeholder where the web content goes (dashed area); do not copy the real apps' interface or logos, and show only the service names as text.

Hard rules (decided with the user):
- Official web clients only (WhatsApp Web, Instagram on the web). Do not use unofficial libraries (Baileys, whatsapp-web.js, instagrapi and similar), Matrix bridges, or any API with the user's personal accounts. They violate the services' terms and risk the account.
- No automation: do not inject scripts into the pages, do not read or send messages programmatically, do not scrape the page content.
- Do not read, copy or store the web sessions' cookies or tokens outside the app's own profile folder.

Build:
- A small separate app, not part of the shell process (Quickshell may not embed web content): a window with Qt WebEngine (a QML app with `WebEngineView`), or an equivalent lightweight webview. Two tabs, each with its own view. If something blocks embedding, say so and propose the closest alternative.
- Isolated, persistent profile in its own folder (for example `~/.local/share/shell-mensajes/profile`), separate from the user's browser. Show "Perfil aislado · solo en este PC" in the header. Deleting that folder must fully log the user out.
- Security: keep the engine sandbox on, no remote debugging port, open external links in the default browser, deny permission prompts by default except notifications, and ask each time for camera, microphone and clipboard.
- Run in the background: closing the window hides it to the tray so notifications keep arriving; add a tray menu entry and an option "Iniciar en segundo plano".
- Follow the fixed window structure used by the other windows (header, content, no extra chrome) and the icon set from item 10.

Shell integration (no content scraping; use only what the pages already expose as notifications):
- Forward the pages' web notifications to the shell's notification model, tagged with the service name, so they appear in the history (item 11) and respect focus mode (held while a focus session runs, listed afterwards).
- Unread count: read it from the page title if it exposes one (for example a number in parentheses). If a service does not expose it, count the notifications received and mark them read when the tab is opened.
- Island: compact shows "N sin leer" and the latest line; expanded lists the 4 most recent with service, sender and age; clicking one opens the window on that tab. Bar: chat icon with a count badge.
- Privacy: a switch "Ocultar vista previa" that makes the island, toasts and saved history say "Mensaje nuevo" instead of the text (sender stays).
- Settings → Mensajes: show in island, shell notifications, hold during focus, isolated profile, start in background, hide preview.

Out of scope for now: a unified conversation list across both services with the shell's own design. That would need the unofficial route and is deliberately not part of this item.

## Notification redesign (`notificaciones.dc.html`) — new, not yet implemented
Replaces the current toasts, which feel dull and flat. The board has a static catalog of five levels, a live stack with demo buttons, the island reacting to the worst pending level, and light and dark modes.

Levels (colour + icon + text tag, never colour alone): info (uses the Matugen accent), message (blue), success (green), warning (amber), critical (red). Use the shell's own palette tokens for the four fixed colours if they exist; otherwise take the values from the board.

Anatomy of a toast, top to bottom, left to right:
- Glass card with a tinted gradient from the level colour, a 1 px border in that colour, a soft outer glow and a radial highlight at the top-left corner.
- Left app tile (52 px, 17 px radius): the ORIGINAL icon of the app that sent the notification, with a small round level badge (level colour + level icon) at its bottom-right corner. The mockup draws friendly example icons because brand logos must not be redrawn. In the shell, resolve the icon in this order: the notification's `desktop-entry` hint through `DesktopEntries` and `Quickshell.iconPath(entry.icon)`, then its `appIcon`, then the image data it carries; never recolour or redraw it. If none resolves, show the example-style fallback tile (gradient plus level glyph). The critical tile pulses with an expanding ring. For apps with a monochrome symbolic icon, put it on a white rounded square so it stays readable.
- Mono tag pill (level), then "app · time"; bold title; muted body; action row (primary filled in the level colour, secondary outlined); close button.
- Bottom time bar that shrinks over the toast's lifetime (info 6 s, message 6 s, success 4 s, warning 9 s, critical never closes by itself).
- Entrance: slide in from the right with a small overshoot. Newest on top, at most 4 visible, the rest wait in the history (item 11).

Behaviour:
- Do Not Disturb: only critical toasts are shown; the rest are held and counted, and the island says "No molestar · N retenidos".
- Island: dot and glow take the colour of the worst pending level (critical pulses); text shows the count and the latest title.
- Message toasts honour the "Ocultar vista previa" switch from item 12 (body becomes "Mensaje nuevo").
- Pause the time bar and the timer while the pointer is over a toast (the mockup does not show this).
- Respect reduced motion: no entrance slide, no pulsing ring.
- Bar badge shows the number of toasts still on screen.
