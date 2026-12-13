# Chat IA (hito 6)

Pestaña **Chat IA** del panel lateral (botón IA de la barra). Proveedores
activados por decisión del usuario: **Claude** y **ChatGPT**. Gemini y Local se
ven atenuados (no instalados).

| Proveedor | CLI | Modelos | Esfuerzo |
|---|---|---|---|
| Claude | `claude -p` (Claude Code) | alias opus, sonnet, haiku, fable (la CLI los resuelve; se muestra el nombre real, p. ej. `claude-sonnet-5-5`) | `--effort` low · medium · high · xhigh · max |
| ChatGPT | `codex exec --json` (Codex CLI) | los de `~/.codex/models_cache.json` con `visibility: "list"`, por prioridad, o "por defecto de Codex" | `-c model_reasoning_effort=…` con los niveles que acepta cada modelo |

El modelo y el esfuerzo se eligen en el botón "Modelo: … · esfuerzo …" del
chat o en Ajustes > Chat IA. Solo se pasan valores de esas listas (nunca texto
libre como argumento de configuración).

## Reglas del handoff y cómo se cumplen

- **Tu plan, no la API:** cada CLI usa su propia sesión (`claude` ya logueado,
  `codex login` con ChatGPT). El proceso se lanza **sin**
  `ANTHROPIC_API_KEY` ni `OPENAI_API_KEY` (Process.environment las quita).
  Comprobado: con una clave falsa en el entorno del shell, Claude respondió igual.
- **Sin tokens ajenos:** el shell nunca lee `~/.claude` ni `~/.codex/auth.json`.
  Solo lee `models_cache.json` (lista pública de modelos).
- **El mensaje como argumento:** va en el arreglo de `Process`, nunca por
  `sh -c`. El envoltorio `scripts/nostdin.sh` hace `exec "$@" < /dev/null`
  (los argumentos pasan tal cual).
- **Herramientas:** Claude `--tools ""` (o `Read,Glob,Grep` en "solo lectura"),
  `--strict-mcp-config` (sin MCP), `--disable-slash-commands`,
  `--setting-sources project` (sin hooks ni ajustes de usuario). Codex no tiene
  modo sin herramientas: `sandbox_mode="read-only"` y `approval_policy="never"`.
- **Carpeta vacía:** las CLI corren en `~/.local/state/niri-shell/chat`, así no
  leen el `CLAUDE.md` ni el repo de ninguna carpeta tuya.

## Conversación

- Claude: el primer mensaje usa `--session-id <uuid>`; los siguientes,
  `--resume <uuid>`. Streaming por fragmentos (`stream-json` +
  `--include-partial-messages`).
- Codex: el primer turno informa `thread.started` con el id; los siguientes,
  `codex exec resume <id>`. Un mensaje completo por turno (`item.completed`).
- Cada proveedor tiene su sesión; "Nueva conversación" (↻) las olvida.
- Historial (opcional): `~/.local/state/niri-shell/chat/history.json`.

## IPC

```sh
qs ipc -p ~/proyectos/niri-shell call chat open
qs ipc -p ~/proyectos/niri-shell call chat provider gpt     # claude | gpt
qs ipc -p ~/proyectos/niri-shell call chat send "hola"
qs ipc -p ~/proyectos/niri-shell call chat busy
qs ipc -p ~/proyectos/niri-shell call chat last
qs ipc -p ~/proyectos/niri-shell call chat reset
```

## Trampas encontradas

- **`--bare` de Claude Code no sirve aquí:** en ese modo solo usa
  `ANTHROPIC_API_KEY` (nunca la sesión del plan).
- **`codex exec` lee la entrada estándar si no es una terminal** y espera a que
  se cierre ("Reading additional input from stdin..."). Un Process de
  Quickshell la deja abierta: Codex se colgaba. Solución: `nostdin.sh`.
- **`codex exec resume` no acepta `--sandbox`**: la forma
  `-c sandbox_mode="read-only"` sirve para `exec` y `exec resume`.
- **Historial asíncrono:** si `history.json` se carga después de un mensaje
  nuevo, pisa la conversación. Se lee de forma bloqueante al arrancar y nunca
  reemplaza una conversación empezada.
- **Probar justo después de editar** dispara la recarga en caliente a mitad de
  la prueba (singletons reiniciados, procesos cortados). Reiniciar `qs` antes de
  probar.
- **`c` es un alias en el zsh del usuario**: las funciones de prueba necesitan
  otro nombre.

## Diseño B «Cápsula» (backlog 11)

El texto va arriba y debajo el botón «modelo · esfuerzo», que abre un
desplegable con proveedor, modelo y el esfuerzo en barras. Otro clic en la
barra elegida vuelve a «por defecto» (en el botón, «auto»). Los modelos y
niveles de Codex salen de `~/.codex/models_cache.json`; sus descripciones se
resumen en español. Adjuntar archivos llegará con la bandeja de archivos.
