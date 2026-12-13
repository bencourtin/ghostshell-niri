#!/bin/sh
# Dentro de niri: si el greeter falla, se abre ReGreet. Al terminar, cierra niri.
qs -p /usr/local/share/niri-greeter || regreet
niri msg action quit --skip-confirmation
