#!/usr/bin/env python3
"""Hook de Claude Code para niri-shell (ver docs/claude-code.md).

Lee el evento por stdin y lo envía al shell por un socket Unix. Solo en
PermissionRequest espera respuesta. Ante cualquier problema (shell apagado,
error, respuesta rara) termina sin escribir nada: Claude Code sigue con su
flujo normal y pregunta en la terminal.
"""
import json
import os
import socket
import sys

# Herramientas que necesitan respuesta escrita en la terminal.
IN_TERMINAL = {"AskUserQuestion", "ExitPlanMode"}
WAIT_SECONDS = 590  # algo menos que el timeout del hook (600)


def ancestors():
    """PIDs de los procesos padres, para enfocar la ventana de la terminal."""
    pids, pid = [], os.getppid()
    while pid > 1 and len(pids) < 12:
        pids.append(pid)
        try:
            with open(f"/proc/{pid}/stat") as f:
                pid = int(f.read().rsplit(")", 1)[1].split()[1])
        except (OSError, ValueError, IndexError):
            break
    return pids


def main():
    event = json.load(sys.stdin)
    name = event.get("hook_event_name", "")
    path = os.environ.get("NIRI_SHELL_CLAUDE_SOCK") or os.path.join(
        os.environ["XDG_RUNTIME_DIR"], "niri-shell-claude.sock")
    ask = name == "PermissionRequest" and event.get("tool_name") not in IN_TERMINAL

    message = {
        "event": name if ask or name != "PermissionRequest" else "Waiting",
        "session_id": event.get("session_id", ""),
        "cwd": event.get("cwd", ""),
        "tool_name": event.get("tool_name", ""),
        "tool_input": event.get("tool_input"),
        "last_message": (event.get("last_assistant_message") or "")[:600],
        "pids": ancestors(),
    }

    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.settimeout(1)
        sock.connect(path)
        sock.sendall((json.dumps(message) + "\n").encode())
        if not ask:
            return
        sock.settimeout(WAIT_SECONDS)
        reply = sock.makefile().readline()

    behavior = json.loads(reply).get("behavior") if reply else None
    if behavior not in ("allow", "deny"):
        return
    decision = {"behavior": behavior}
    if behavior == "deny":
        decision["message"] = "Rechazado desde niri-shell."
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PermissionRequest", "decision": decision}}))


if __name__ == "__main__":
    try:
        main()
    except BaseException:
        pass
    sys.exit(0)
