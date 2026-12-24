# Niri shell: handoff (checkpoint 2, 2026-12-12)

Build a personal desktop shell with Quickshell on niri, following the mockup.
This replaces checkpoint 1. Build **v1 only** first; the rest is backlog.

## Current status (2026-12-24, read first)
Removed 2026-12-24 at the user's request: the Messages window (WhatsApp/Instagram, former item 12). It is no longer planned; item numbers are unchanged, so there is no item 12.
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
10. Icon set for the whole shell (`iconos.dc.html`, `icons/`) (reported implemented 2026-12-24)
11. Study, focus and project islands (`enfoque.dc.html`) (reported implemented 2026-12-24)
13. Notification redesign (`notificaciones.dc.html`) (reported implemented 2026-12-24)
14. Weather panel v2 (`climapanel.dc.html`) (reported implemented 2026-12-24)

Pending, implement these:
15. Zed theme v2 (`zed.dc.html`, `zed/`), see "Zed theme (v2)". Back in scope as of 2026-12-24; the "Zed B" variant stays out of scope
16. Launcher (`launcher.dc.html`), see "Launcher"

Out of scope for now: the "Zed B" islands variant (`deferred/zedb.dc.html`), kept only as notes. Do not add anything for it.

Also out of scope for now: the chibi avatar (`deferred/avatar.dc.html` option A, `deferred/avatarb.dc.html` option B, section "Avatar" at the end). The user wants to settle the design first. Do not implement it, do not add an Avatar section to Settings, and do not reserve space for it in the bar, island or weather card. The section is kept only as notes.

Suggested order: 16 first (the launcher reuses the icon set, the quick actions, the clipboard and the profiles), then 15 (Zed theme, independent of everything else).

Verify per item before moving on:
- 16: Super+D opens and Esc closes it on the focused monitor; each prefix mode (`>`, `w`, `c`, `=`, `zh`, `:`, `p`, `s`, `@`, `f`) works; the performance targets in "Launcher performance" are met; ending a process always asks first and never offers to end `niri` or the shell; nothing leaves the machine unless `?` is enabled; the GPU power action asks for confirmation; no app is installed, removed or deleted from the launcher; with reduced motion on there is no entrance animation.
- 15: the generated theme file exists only while its toggle is on; the user's own `settings.json` is never overwritten without a shown diff; text stays readable over the wallpaper at the chosen alpha.
- 14: each tab (Hoy, Semana, Aire y viento, Sol y luna) renders with real data and with the last cached data when the network fails (showing its time); the UV and air colours stay semantic and do not follow Matugen; one request every 15 minutes at most; the summary and advice come from rules, never from a cloud service.
- 13: five levels render with distinct colour, icon and tag; info, message and success toasts close by themselves and show the time bar; critical ones stay until dismissed; in Do Not Disturb only critical ones appear; every action button is at least 40 px tall and the close button 44 px; with reduced motion on, no entrance or ring animation plays.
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

## Zed theme (v2) — item 15, pending (reactivated 2026-12-24)
Reference: `zed.dc.html`; template: `zed/matugen-zed.json.template` (untested against a running Zed; the key names come from memory of Zed's theme schema, so validate them against the installed version). Appearance only. The "DEMO" strip (palette, glass/solid, light/dark) is not part of Zed.

- Matugen writes `~/.config/zed/themes/matugen.json` (a theme file with a dark and a light variant). The user then selects "Matugen Dark" or "Matugen Light" once in Zed (`theme` in settings.json, or `{"mode": "system", "light": "Matugen Light", "dark": "Matugen Dark"}`). Do not overwrite the user's settings.json without showing the diff.
- Glass: `background.appearance: "blurred"` in the theme, plus semi-transparent panel colors (the alpha suffixes in the template). Real blur on niri also needs the window rule from the Nautilus section, matching Zed's app-id (check it with `niri msg windows`). Solid mode: switch the theme's `background.appearance` to `"opaque"` and drop the alpha.
- The mockup also shows Zed features the theme does not change (Git panel, terminal panel, agent panel with Claude Agent and Codex, minimap, diagnostics, command palette). They are there to judge how the colors look, not to be built.
- Settings → Tema → "Aplicar tema a": add a "Zed" toggle (off removes the generated file).
- Check that text contrast stays readable at the alpha values used; adjust alpha if the wallpaper makes the editor hard to read.

### Zed B — "islands" alternative (`deferred/zedb.dc.html`, same Matugen template) — DEFERRED
Same theme template as v2; only the layout concept differs, and it is not implemented in Zed itself (Zed's layout is not themeable this much). Treat it as a visual direction: what is achievable is the theme (transparent panels, `blurred`, tinted syntax). Ideas in the mockup that Zed cannot do natively and should not be built as hacks: the morphing top island, floating tool rail, and the agent bubble. Ideas that map to real Zed features: inline agent suggestion with Accept/Discard, focus mode (dimming lines outside the current block, via the editor's active-line settings), git history as a timeline, project search results list.
Update 2026-12-24: `deferred/zedb2.dc.html` ("Zed B+") is the user's preferred direction for this variant: same islands, plus file tabs as floating pills, git marks in the gutter, minimap, active-line halo, a floating terminal island, an open agent chat, glass layers with sheen and shadow, and subtle motion (caret, suggestion shimmer, agent activity dot). It is a visual reference only and stays out of scope; from it, only the theme colours and transparency apply to the Zed theme in item 15.

Update 2026-12-24 (file tree): the Project panel in `deferred/zedb2.dc.html` now shows a nested tree (folders and subfolders, expand/collapse, indent guides, git status letters M/A, collapse-all button, filter field) with vscode-icons-style per-type icons: coloured folder glyphs by name (src, assets, config, scripts, templates, icons, fonts, wallpapers, .git, niri) and file icons by extension (qml, js, ts, json, toml/kdl/conf, md, sh, png/jpg/svg, ttf, .template, .gitignore, LICENSE). Zed draws its own tree, so for item 15 the real equivalent is installing the **Material Icon Theme** or **Symbols** icon theme extension in Zed (`"icon_theme"` in `settings.json`, shown as a diff first); the board is the visual reference only.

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
- Pause the time bar and the timer while the pointer is over a toast (the mockup does not show this).
- Respect reduced motion: no entrance slide, no pulsing ring.
- Bar badge shows the number of toasts still on screen.

## Weather panel v2 (`climapanel.dc.html`) — new, not yet implemented
Reference board for the weather panel (the drawer that opens from the island or the bar). Extends the existing panel; keep the animated hero from "Weather animations" (the board draws a simple sky only as a placeholder). All values in the board are sample data.

Layout, top to bottom:
- Hero: city, local time, condition, big temperature, "Sensación · Máx · Mín" (animated scene behind, dark scrim for legibility).
- Tabs (44 px tall, `role=tab`): Hoy, Semana, Aire y viento, Sol y luna. Each tab can be switched off in Settings → Clima.
- **Hoy**: one-sentence summary with advice chips, then eight tiles in two columns: humidity (+ dew point), UV (gradient bar with marker), wind (+ gusts, direction), pressure (+ 3 h trend), visibility, rain probability (+ today's mm), air quality (AQI bar), cloud cover.
- **Semana**: six or seven rows, each with day, date, icon, rain %, min, a range bar (min to max on a shared 10 to 36 scale, gradient cold to warm) and max. Below, the hourly card: temperature curve, icon, temperature, rain-probability bar, rain %, wind. The board shows eight hours; make it scroll horizontally for 24 h.
- **Aire y viento**: semicircle AQI gauge (US AQI, 0 to 200 scale, four colour bands, needle), level text and one health line, bars for PM2.5, PM10, ozone, NO2. Wind card: compass with arrow, speed, gusts, plain-language line, and 12 h of bars (gust bar behind speed bar).
- **Sol y luna**: sun arc between sunrise and sunset with the current position, a highlighted band for high UV, sunrise, day length, sunset, golden hour and solar noon chips; moon card with phase, illumination and rise/set.
- Right-island or panel footer: "Otras ciudades" (Santiago and Shanghái, local time and offset). The user keeps both cities in the clocks already.

Data (Open-Meteo, free, no key; the service already used for item 9 probably is Open-Meteo, reuse it):
- Forecast API, current and hourly: `temperature_2m`, `apparent_temperature`, `relative_humidity_2m`, `dew_point_2m`, `surface_pressure`, `visibility`, `cloud_cover`, `wind_speed_10m`, `wind_gusts_10m`, `wind_direction_10m`, `precipitation_probability`, `precipitation`, `uv_index`, `weather_code`.
- Forecast API, daily: `temperature_2m_max`, `temperature_2m_min`, `precipitation_probability_max`, `uv_index_max`, `sunrise`, `sunset`, `weather_code`.
- Air quality API (separate endpoint): `us_aqi`, `pm2_5`, `pm10`, `ozone`, `nitrogen_dioxide`.
- Computed locally: moon phase, illumination and rise/set (no API), golden hour (about the last hour before sunset), solar noon (midpoint of sunrise and sunset), pressure trend (current minus 3 h ago), the summary sentence and the advice chips.

Behavior:
- One request per city every 15 minutes at most; cache the last answer on disk and show it with its time when the network fails.
- Summary and advice come from simple rules (examples: UV 8 or more suggests sunscreen and sunglasses; minimum under 15 suggests a jacket for the evening; rain probability over 40 suggests an umbrella; gusts over 40 km/h suggest caution). Spanish text, no cloud AI.
- UV and AQI colours are semantic (green, yellow, orange, red, violet) and do not follow Matugen; everything else uses the accent.
- Respect reduced motion (the hero scene and the sun marker pulse). Keep text contrast readable over the sky at all three times of day (dawn/dusk, day, night).
- Settings → Clima: units (°C or °F, km/h or m/s or mph, hPa or mmHg), which tabs are visible, which cities, and the refresh interval.

## Launcher (`launcher.dc.html`) — new, not yet implemented
Reference board: a search-and-run launcher that drops from the bar as an island (spring animation), with a result list on the left and a preview with actions on the right. Opens with Super+D on the focused monitor (the user's current launcher already uses Super+D; this one REPLACES it, so rebind that key and remove the old launcher's bind after showing the diff); Esc closes it. Keep what the current launcher already does well: windows listed on top, apps grouped by category (for example "Dev") with their real icons, and the placeholder "Apps, ventanas, cálculo o > comando". Colored app tiles in the board are placeholders: use each app's own icon from its `.desktop` file (same resolution rule as the notifications, item 13).

Modes (a prefix fixes the mode; the chips under the search box do the same with the mouse; each chip is 44 px tall):
- No prefix ("Todo"): apps, open windows, files and shell actions, ranked by fuzzy match and frequency of use. It also detects calculations, unit conversions and colours on its own (no prefix needed): when the text parses as an arithmetic expression with at least one operator, as `<number> <unit> en|a <unit>`, or as a HEX colour, the result goes in the FIRST row, with a small badge in the search box ("cálculo automático", "conversión automática", "color detectado"); Enter copies it. Text with no operator or known unit (`7zip`, `3d`, `2fa`) is NOT treated as a calculation and is searched as an app. Use the same local parser as `=` (never `eval`). The empty state shows recents and quick actions (game mode, area screenshot, save replay).
- `>` shell actions: toggle game mode, switch profile, save replay, GPU power limit (asks for confirmation; needs root, so show the prompt and never store credentials).
- `w` open windows (from `niri msg windows`): focus one, close one, with a thumbnail if cheap, otherwise an icon.
- `c` clipboard history with pinned items: text, links, images and colors; paste, unpin, open link, save image. Use a local watcher (for example `wl-paste --watch` into a small store, or `cliphist`); keep a retention limit and an excluded-apps list (password managers); never sync anywhere.
- `=` calculator and unit conversion, evaluated with a small local parser (never `eval`), with history; copy result or expression. The prefix forces this mode and shows history and the hex/binary breakdown; without it, the same results appear automatically in "Todo" as described above.
- `zh` translate with a local dictionary (CC-CEDICT style, pinyin included) and a button to add the word to the study cards from item 11. No cloud translation by default.
- `f` files only (use `plocate` or `fd` with a local index). `?` web search, off by default.
- `:` emojis (v2): local emoji list with names, Unicode code points and tags; most used first; copy, or paste into the active window; copy with `wl-copy`.
- `p` processes (v2): list by CPU use with CPU, RAM and GPU bars (GPU via `nvidia-smi`, read-only). Ending a process ALWAYS asks for confirmation and shows the full command; own processes only; `niri` and the shell itself are protected (offer "Reiniciar el shell" instead of ending it). SIGKILL is a separate, second action.
- `s` quick settings (v2): volume (`wpctl`), audio output, night mode, dark or light theme and next wallpaper (Matugen), do not disturb. Each result shows its current value on the right; no new permissions.
- `@` work sessions and recent projects (v2): a session opens a set of apps in given workspaces and applies a shell profile (for example "Estudio de chino" opens the study island and focus 25:00 and silences notifications). Sessions are stored in the shell's own config (editable from Settings → Launcher). Projects come from recent folders with a `.git` directory: open in Zed, in a terminal or in Nautilus. The paths in the board are sample data.

Behavior:
- Preview pane: app info (last used, windows, shortcuts like "nueva ventana privada"), window details, clipboard item content, calculation breakdown (hex, binary), dictionary entry.
- Richer results (v2): the part of the name that matches the query is highlighted in the accent colour; apps with open windows show a green dot on their icon; the preview shows tags (type, profile, state), usage bars (CPU, RAM, GPU, volume, with warning colours above 60 % and 85 %) and a code-style box with the content for text, links, files and dictionary examples; a secondary action list shows its key hint; the footer shows the result count and the search time.
- Chips (v2): 11 chips; only the active one shows its name and prefix, the others are icon-only with an accessible label and a tooltip. The active prefix also appears as a pill in the search box.
- Alt+1 to Alt+9 picks the Nth result.
- Motion (v2): the island has a soft glow behind it that breathes, a glass sheen on top, a light sweep under the search box, rows that slide in one after another, and a preview icon that floats slowly. All of it stops with reduced motion.
- Actions: Enter runs the first action, Ctrl+Enter the second; Tab moves between sections; arrows move the selection.
- Ranking: fuzzy match first, then use frequency and recency, stored locally.
- The launcher never installs, removes or deletes anything (ending a process is the only destructive action, and it always asks). Actions that need permissions show the system prompt.
- Settings → Launcher: enabled prefixes, web search on or off, clipboard retention and excluded apps, file index folders, work sessions (edit, duplicate), project folders to scan.
- Respect reduced motion (no entrance animation, no blinking caret). Fully usable by keyboard; mouse targets at least 44 px.

### Launcher performance (item 16, required)
Targets: Super+D to first painted frame ≤ 60 ms; keystroke to updated list ≤ 16 ms (one frame) at the 95th percentile for the local sources; resident memory ≤ 60 MB; 0 % CPU while hidden.
- Keep it resident. Create the launcher window once at shell start and keep it loaded but hidden; opening and closing only toggles visibility and plays the animation. Never spawn a process to open it.
- Index once, not per keystroke. Parse the `.desktop` files at startup and update them with a file watcher; resolve and cache the icon textures; store lowercase and acronym keys per entry. Files (`f` mode) use `plocate` or `fd`, only after 2 or more characters, asynchronously.
- Search in memory. Fuzzy score (fzf-style) over the prebuilt arrays; cap at about 30 results; render with a virtualised `ListView` (only the visible rows exist). Apps, actions and windows answer synchronously; only slow sources (files, processes) are debounced (about 80 ms).
- Lazy sources. Clipboard store is read when `c` is first used. Processes are read from `/proc` only while the `p` mode is open (refresh every 1 s, stop on close); GPU numbers come from one `nvidia-smi` or NVML call, also only in `p`. Windows come from a kept-open niri event stream (`niri msg --json event-stream`) and are held in memory, instead of calling `niri msg windows` at each open.
- Never block the UI thread. Every spawn is asynchronous with streamed output; cancel stale queries with a generation counter so an old result never overwrites a newer one.
- Cheap detection. Run the calculator, unit and colour parsers only when a small regex pre-filter says the text could match.
- Ranking store (use counts, recency) is written debounced on close, not on every selection.
- Animations: animate only opacity and transform. Do not animate a blur radius; backdrop blur is the expensive part, so use the compositor's blur if available, otherwise one static blurred snapshot per open. The breathing glow, the sweep and the floating icon must stop when the window is hidden, in game mode and with reduced motion.
- Measure it. The footer already shows the search time ("N resultados · 4 ms"); also log open time. Acceptance test: with about 600 apps and a 200,000-file index, keystroke to paint ≤ 16 ms p95, and no frame over 32 ms while typing.

## Avatar (`deferred/avatar.dc.html`) — DEFERRED, out of scope for this handoff
An ORIGINAL chibi character with a cyberpunk look (neon visor, cybernetic jaw plate, high-collar jacket, neon-trimmed boots). It must not copy any character, logo or design from any game; do not add one later. It appears in three places: the weather card, the island (head crop) and the bar (small head crop).

Architecture:
- `Avatar.qml` with a `state` property (one of the ten below), a `size` property and a `mode` property (`full` or `head`). Layers are SVG files in `avatar/` rendered as `Image` items (`sourceSize` set to the display size) stacked in a fixed order; the board's script defines the parts (see the `P`-style functions `eyesOf`, `visorOf`, `faceOf`, the `FX` table and the layer list in `renderVals`), so export each part to its own `.svg` with colours as variables, or recolour at load time from the theme (accent and a fixed magenta secondary).
- Layer order, back to front: back effects (bolt, moon, cloud, alarm ring), back hair, umbrella, body, arms, scarf, head, jaw LEDs, eyes, visor (above the hair when it is pushed up on the forehead), face (brows, mouth, blush), mask, front hair, beanie, headphones, front effects (rain, snow, fog, gusts, sparkles, sweat, code, zzz).
- Animations are QML properties, not video: body bob, eye blink (scale Y about the eyes), hair sway, shiver, floating effects, falling rain and snow, gust streaks, LED pulse, alarm ring. Disable them all when reduced motion is on, but keep the pose.

States and triggers:
- sun: clear weather by day. Tinted visor, grin, sparkles.
- cloud: cloudy. Relaxed, holographic cloud above the head.
- rain: any rain. Holographic umbrella held to the side, raindrops.
- storm: thunderstorm. Wide eyes, worried face, shaking umbrella, lightning, sweat drop.
- snow: snow or below 3 degrees. Scarf, beanie, shivering, snowfall.
- fog: fog or bad air quality. Respirator mask, drifting fog.
- wind: wind above 40 km/h. Scarf and hair blown sideways, gust streaks.
- night: after 23:00 or screen idle. Visor pushed up, eyes closed, moon and zzz.
- focus: Pomodoro or focus mode. Headphones, code lines on the visor.
- alert: critical notification. Red visor, wide eyes, alarm ring and exclamation mark.
Use the weather state from the weather item (9) and the events from items 11 and 13. Do not invent new triggers.

Performance and behaviour:
- At most 30 fps. Stop all animation when the item is not visible, when a fullscreen window is focused, and in game mode (freeze on the current pose).
- Decode the SVGs once and reuse them; switching state only swaps which layers are visible.
- Setting in Settings → Avatar: on or off, show in the bar, show in the island, reduce motion. Off by default in the bar until the user decides.

### Avatar option B (`deferred/avatarb.dc.html`): robot crab (v2, redesigned) — DEFERRED
Same ten states, triggers, architecture and performance rules as option A. Only the character differs: a chibi version of the user's own hexapod crab robot (design "Hexápodo cangrejo"). v2 is more faithful to the real robot and cuter:
- Real colours: white shell (`#e8e8ea`) and hood, grey (`#5a5f66`) head, mask and legs, orange (`#f28c28`) stripe, hood U-frame and knee marks, amber antenna tips, light ring and chin bar in the accent colour (the real robot uses light blue `#6cc4f5`; here it follows Matugen).
- Real parts: octagonal head with a white hood plate and orange U-frame, big camera eye with light ring, chin light bar, two whip antennas on the shell with amber tips, grey hatch on the shell, small spoiler fins, six 3-segment legs (hip ring, femur, tibia) with orange knees and rubber feet. No arms (matches the real robot).
- Cute: oversized eye with two highlights, ear pods with LEDs, pink cheek LEDs, eyebrows made of light segments (they carry the expression: raised, flat/angled, relaxed), dotted LED mouth over the chin bar, legs that breathe, antennas that sway (faster in wind).
Expression comes from the eye (open, wide, happy arc, closed arc, half lid, sunglasses, red alert), the brows and the LED mouth; there is no human face. For rain and storm it raises its front right leg to hold the holographic umbrella. Layer order (back to front): back fx, umbrella, legs, shell, scarf, antennas, ear pods, head, eye ring, eye, brows, sunglasses, mouth, respirator, beanie, headphones, front fx. Build only the option the user picks; the shared state machine and `Avatar.qml` API stay the same, so the character art is the only thing that changes.
