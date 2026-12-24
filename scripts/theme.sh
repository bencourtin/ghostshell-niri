#!/usr/bin/env bash
# theme.sh: genera ~/.local/state/niri-shell/colors.json con matugen.
#
# Lo llama services/Theme.qml (con un arreglo de argumentos, nunca vía `sh -c`),
# pero también sirve a mano:
#
#   scripts/theme.sh --mode light --scheme tonal-spot --contrast 0 \
#                    --source wallpaper --wallpaper ~/Pictures/fondo.png
#   scripts/theme.sh --mode dark --source color --color '#5ee6d0'
#
# Todos los argumentos son opcionales; los valores por defecto son los del handoff
# (modo claro, tonal-spot, contraste 0, color sacado del wallpaper actual).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# ---------- valores por defecto ----------
mode=light
scheme=tonal-spot
contrast=0
source=wallpaper
wallpaper="$HOME/.config/niri/current_wallpaper"
color='#5ee6d0'
apps=()   # plantillas opcionales (--apps obsidian), ver matugen/apps/

die() { echo "theme.sh: $*" >&2; exit 2; }

# ---------- argumentos ----------
while (($#)); do
    [[ $# -ge 2 ]] || die "falta el valor de $1"
    case "$1" in
        --mode)      mode="$2" ;;
        --scheme)    scheme="$2" ;;
        --contrast)  contrast="$2" ;;
        --source)    source="$2" ;;
        --wallpaper) wallpaper="$2" ;;
        --color)     color="$2" ;;
        --apps)      IFS=, read -ra apps <<<"$2" ;;
        *) die "opción desconocida: $1" ;;
    esac
    shift 2
done

# ---------- validación ----------
# Se valida aquí y no solo en QML: el script puede llamarse a mano o por IPC.
[[ $mode == light || $mode == dark ]] || die "modo inválido: $mode (light|dark)"
case "$scheme" in
    tonal-spot|content|expressive|fidelity|fruit-salad|monochrome|neutral|rainbow|vibrant) ;;
    *) die "esquema inválido: $scheme" ;;
esac
[[ $contrast =~ ^-?(0|1|0?\.[0-9]+|1\.0+)$ ]] || die "contraste inválido: $contrast (-1..1)"
[[ $source == wallpaper || $source == color ]] || die "origen inválido: $source (wallpaper|color)"

for app in "${apps[@]}"; do
    [[ $app =~ ^[a-z]+$ && -f $here/matugen/apps/$app.toml ]] || die "app desconocida: $app"
done

mkdir -p "$HOME/.local/state/niri-shell"

# Metadatos que la plantilla copia a colors.json (para que el shell sepa
# con qué se generaron los colores que está mostrando).
meta=$(printf '{"meta":{"scheme":"%s","contrast":"%s","source":"%s"}}' \
    "$scheme" "$contrast" "$source")

args=(-m "$mode" -t "scheme-$scheme" --contrast "$contrast"
      --import-json-string "$meta")

if [[ $source == wallpaper ]]; then
    [[ -e $wallpaper ]] || die "no existe el wallpaper: $wallpaper"
    # --source-color-index 0: si la imagen tiene varios colores candidatos,
    # matugen preguntaría cuál usar y se quedaría esperando. Así nunca pregunta.
    from=(image "$wallpaper" --source-color-index 0)
else
    [[ $color =~ ^#[0-9a-fA-F]{6}$ ]] || die "color inválido: $color (#rrggbb)"
    from=(color hex "$color")
fi

# Primero los colores del shell; si fallan, se corta aquí.
matugen "${from[@]}" -c "$here/matugen/config.toml" "${args[@]}"

# Luego cada app encendida. Que una falle no deja al shell sin recargar.
for app in "${apps[@]}"; do
    { matugen "${from[@]}" -c "$here/matugen/apps/$app.toml" "${args[@]}" &&
        { [[ $app != zed ]] || "$here/scripts/zed.py" build; }; } ||
        echo "theme.sh: no se pudo aplicar el tema a $app" >&2
done
