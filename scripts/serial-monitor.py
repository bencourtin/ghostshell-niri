#!/usr/bin/env python3
"""Monitor serie mínimo: muestra lo que envía la placa y manda lo que escribas.

Uso: serial-monitor.py /dev/ttyUSB0 [velocidad]     Ctrl+C para salir.
Solo usa la biblioteca estándar.
"""
import os
import re
import select
import sys
import termios


def pause(message):
    print(message)
    try:
        input("Intro para cerrar. ")
    except (EOFError, KeyboardInterrupt):
        pass
    sys.exit(1)


def main():
    device = sys.argv[1] if len(sys.argv) > 1 else ""
    baud = sys.argv[2] if len(sys.argv) > 2 else "115200"
    if not re.fullmatch(r"/dev/(tty(USB|ACM)\d+|pts/\d+)", device):
        pause(f"Puerto no válido: {device!r}")
    speed = getattr(termios, "B" + baud, None)
    if speed is None:
        pause(f"Velocidad no admitida: {baud}")
    try:
        fd = os.open(device, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
    except PermissionError:
        pause(f"Sin permiso para abrir {device}.\n"
              "Añade tu usuario al grupo uucp y vuelve a iniciar sesión:\n"
              "  sudo usermod -aG uucp $USER")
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

    print(f"--- {device} a {baud} baudios · Ctrl+C para salir ---", flush=True)
    sources = [fd, sys.stdin.fileno()]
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
