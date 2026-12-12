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
wallpaper="$HOME/.config/hypr/current_wallpaper"
color='#5ee6d0'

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

mkdir -p "$HOME/.local/state/niri-shell"

# Metadatos que la plantilla copia a colors.json (para que el shell sepa
# con qué se generaron los colores que está mostrando).
meta=$(printf '{"meta":{"scheme":"%s","contrast":"%s","source":"%s"}}' \
    "$scheme" "$contrast" "$source")

args=(-c "$here/matugen/config.toml"
      -m "$mode" -t "scheme-$scheme" --contrast "$contrast"
      --import-json-string "$meta")

if [[ $source == wallpaper ]]; then
    [[ -e $wallpaper ]] || die "no existe el wallpaper: $wallpaper"
    # --source-color-index 0: si la imagen tiene varios colores candidatos,
    # matugen preguntaría cuál usar y se quedaría esperando. Así nunca pregunta.
    exec matugen image "$wallpaper" --source-color-index 0 "${args[@]}"
else
    [[ $color =~ ^#[0-9a-fA-F]{6}$ ]] || die "color inválido: $color (#rrggbb)"
    exec matugen color hex "$color" "${args[@]}"
fi
