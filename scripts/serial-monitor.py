#!/usr/bin/env python3
"""Monitor serie mínimo: muestra lo que envía la placa y manda lo que escribas.

Uso: serial-monitor.py [--solo-lectura] /dev/ttyUSB0 [velocidad]     Ctrl+C para salir.
--solo-lectura es para el monitor de la isla: no lee el teclado ni espera Intro.
No abre un puerto que otro programa ya tiene abierto (p. ej. mientras se graba).
Solo usa la biblioteca estándar.
"""
import glob
import os
import re
import select
import sys
import termios


READ_ONLY = False


def holder(device):
    """Nombre de otro proceso (del usuario) con el puerto abierto, o ""."""
    for folder in glob.glob("/proc/[0-9]*/fd"):
        if folder == f"/proc/{os.getpid()}/fd":
            continue
        try:
            if any(os.readlink(os.path.join(folder, fd)) == device for fd in os.listdir(folder)):
                with open(os.path.join(folder, "..", "comm")) as f:
                    return f.read().strip()
        except OSError:
            continue
    return ""


def pause(message):
    print(message.strip(), flush=True)
    if READ_ONLY:
        sys.exit(1)
    try:
        input("Intro para cerrar. ")
    except (EOFError, KeyboardInterrupt):
        pass
    sys.exit(1)


def main():
    global READ_ONLY
    args = sys.argv[1:]
    READ_ONLY = "--solo-lectura" in args
    args = [a for a in args if a != "--solo-lectura"]
    device = args[0] if args else ""
    baud = args[1] if len(args) > 1 else "115200"
    if not re.fullmatch(r"/dev/(tty(USB|ACM)\d+|pts/\d+)", device):
        pause(f"Puerto no válido: {device!r}")
    speed = getattr(termios, "B" + baud, None)
    if speed is None:
        pause(f"Velocidad no admitida: {baud}")
    user = holder(device)
    if user:
        pause(f"{device} está en uso por {user}.")
    try:
        fd = os.open(device, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
    except PermissionError:
        pause(f"Sin permiso para abrir {device}.\n"
              "Añade tu usuario al grupo uucp y reinicia sesión:\n"
              "sudo usermod -aG uucp $USER")
    except OSError as error:
        pause(f"No se pudo abrir {device}: {error.strerror}")

    # 8N1 sin procesar: los bytes llegan tal cual.
    attrs = termios.tcgetattr(fd)
    attrs[0] = 0                                             # entrada
    attrs[1] = 0                                             # salida
    attrs[2] = termios.CS8 | termios.CREAD | termios.CLOCAL  # control
    attrs[3] = 0                                             # local
    attrs[4] = attrs[5] = speed
    termios.tcsetattr(fd, termios.TCSANOW, attrs)

    if not READ_ONLY:
        print(f"--- {device} a {baud} baudios · Ctrl+C para salir ---", flush=True)
    sources = [fd] if READ_ONLY else [fd, sys.stdin.fileno()]
    try:
        while True:
            ready, _, _ = select.select(sources, [], [])
            if fd in ready:
                data = os.read(fd, 4096)
                if not data:
                    pause("\nLa placa se desconectó.")
                os.write(sys.stdout.fileno(), data)
            if sys.stdin.fileno() in ready:
                line = os.read(sys.stdin.fileno(), 4096)
                if not line:
                    sources = [fd]
                else:
                    os.write(fd, line)
    except KeyboardInterrupt:
        pass
    except OSError:
        pause("\nLa placa se desconectó.")


if __name__ == "__main__":
    main()
