# Claude Code en la isla (backlog 3)

| Vista | Cuándo | Botones |
|---|---|---|
| Permiso | Claude Code va a preguntar | Ver en terminal · Rechazar · Permitir |
| Trabajando | 3 s al enviar un mensaje; después, el punto en su isla redonda, junto a la central | ✕ |
| Terminó | turnos de 20 s o más (no con No molestar) | Descartar · Ir a la terminal |
| Pregunta | `AskUserQuestion` o plan: solo se responde en la terminal | igual |

`scripts/claude-hook.py` envía cada evento por el socket
`$XDG_RUNTIME_DIR/niri-shell-claude.sock` (`services/ClaudeCode.qml`).

## Seguridad

- No hay IPC ni atajo de teclado para permitir: solo un clic.
- No existe «permitir siempre».
- Se muestra el comando completo, con los caracteres de control o invisibles
  escapados. Si no cabe, «Permitir» se habilita al llegar al final; siempre
  espera 600 ms desde que aparece.
- Si el shell está apagado o algo falla, el hook no decide nada y Claude Code
  pregunta en la terminal.
- «Ver en terminal» suelta el hook sin decidir y enfoca esa ventana.

## Instalación

En `~/.claude/settings.json`, clave `hooks` (afecta a todas las sesiones):

```json
"hooks": {
  "UserPromptSubmit":  [{"hooks": [{"type": "command", "command": "/usr/bin/python3", "args": ["/home/USUARIO/proyectos/niri-shell/scripts/claude-hook.py"], "timeout": 5}]}],
  "PreToolUse":        [ ...igual, con "async": true ],
  "PostToolUse":       [ ...igual, con "async": true ],
  "PermissionRequest": [ ...igual, con "timeout": 600 ],
  "Stop":              [ ...igual ],
  "SessionEnd":        [ ...igual ]
}
```
