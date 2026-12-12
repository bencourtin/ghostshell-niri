#!/bin/sh
# nostdin.sh: ejecuta un comando con la entrada estándar cerrada (/dev/null).
#
# `codex exec` lee la entrada estándar si no es una terminal ("Reading
# additional input from stdin...") y espera a que se cierre. Un Process de
# Quickshell la deja abierta, así que Codex se quedaba colgado.
# "$@" pasa cada argumento tal cual: el mensaje del usuario no se interpreta.
exec "$@" < /dev/null
