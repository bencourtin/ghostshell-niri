#!/bin/sh
# sudo greeter/install.sh             instala los archivos (greetd sin cambios)
# sudo greeter/install.sh --activate  además hace que greetd use este greeter
# sudo greeter/install.sh --rollback  vuelve a la configuración anterior
set -eu
[ "$(id -u)" = 0 ] || { echo "Ejecutar con sudo" >&2; exit 1; }
src=$(cd "$(dirname "$0")" && pwd)
conf=/etc/greetd/config.toml
backup=$conf.antes-niri-greeter

if [ "${1:-}" = --rollback ]; then
    cp -p "$backup" "$conf"
    echo "Restaurado $conf. Se aplica al reiniciar."
    exit 0
fi

user=${SUDO_USER:?Ejecutar con sudo desde tu usuario}
app=/usr/local/share/niri-greeter

install -d -m755 "$app" /usr/local/share/fonts/SpaceGrotesk
install -m644 "$src"/*.qml "$src/system/niri.kdl" "$app/"
install -m755 "$src/info.py" "$src/system/run.sh" "$app/"
install -m755 "$src/system/niri-greeter" /usr/local/bin/niri-greeter

home=$(getent passwd "$user" | cut -d: -f6)
install -m644 "$home/.local/share/fonts/SpaceGrotesk/"*.ttf /usr/local/share/fonts/SpaceGrotesk/
fc-cache -f /usr/local/share/fonts

install -d -m755 -o "$user" /var/lib/niri-greeter-shared
install -d -m750 -o greeter -g greeter /var/lib/niri-greeter

# Primera copia de fondo y colores; luego los mantiene el shell.
runuser -u "$user" -- "$src/../scripts/greeter-export.sh" \
    "$home/.config/niri/current_wallpaper" "$home/.local/state/niri-shell/colors.json" ""

niri validate -c "$app/niri.kdl"
[ -e "$backup" ] || cp -p "$conf" "$backup"
echo "Archivos instalados. Respaldo: $backup"

if [ "${1:-}" = --activate ]; then
    install -m644 "$src/system/config.toml" "$conf"
    echo "Activado. Se aplica al reiniciar. Volver atrás: sudo $src/install.sh --rollback"
fi
