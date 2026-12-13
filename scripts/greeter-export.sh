#!/bin/sh
# Uso: greeter-export.sh FONDO COLORS_JSON [CLIMA_JSON]
dest=/var/lib/niri-greeter-shared
[ -d "$dest" ] && [ -w "$dest" ] || exit 0
umask 022

# Copia atómica, solo si el contenido cambió. Sigue enlaces simbólicos.
put() {
    [ -f "$1" ] || return 0
    cmp -s "$1" "$dest/$2" && return 0
    cp "$1" "$dest/.$2.$$" && chmod 644 "$dest/.$2.$$" && mv -f "$dest/.$2.$$" "$dest/$2"
}

put "$1" wallpaper
put "$2" colors.json
if [ -n "$3" ]; then
    printf '%s\n' "$3" > "$dest/.weather.$$" && mv -f "$dest/.weather.$$" "$dest/weather.json"
fi
