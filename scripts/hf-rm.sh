#!/usr/bin/env bash
# hf-rm.sh: borra un modelo del caché de Hugging Face y libera su espacio.
#
#   scripts/hf-rm.sh <hub> <carpeta models--autor--nombre>
#
# Lo llama services/Storage.qml después de que el usuario confirma en Ajustes >
# Almacenamiento. En este equipo los pesos no están dentro de la carpeta del
# modelo: la carpeta tiene enlaces simbólicos a un almacén compartido
# (<hub>/blobs/xx/<hash>). Por eso borrar solo la carpeta no liberaría nada.
#
# Qué borra:
#   1. los archivos de <hub>/blobs a los que apunta este modelo y que NINGÚN
#      otro modelo usa (los compartidos se dejan);
#   2. la carpeta del modelo.
set -euo pipefail

die() { echo "hf-rm.sh: $*" >&2; exit 2; }
[[ $# -eq 2 ]] || die "uso: hf-rm.sh <hub> <carpeta-del-modelo>"

hub="$(realpath -e -- "$1")" || die "no existe el hub: $1"
dir="$(realpath -e -- "$2")" || die "no existe: $2"

# Defensa: solo una carpeta models--* que cuelgue directamente del hub.
[[ "$(dirname -- "$dir")" == "$hub" ]] || die "no está directamente en el hub: $dir"
[[ "$(basename -- "$dir")" == models--* ]] || die "no es una carpeta de modelo: $dir"

shared="$hub/blobs/"

# Destinos (resueltos) de los enlaces de un modelo que caen en el almacén
# compartido. Si find o readlink fallan, el script se detiene (set -e +
# pipefail): mejor no borrar nada que borrar algo compartido.
links_of() {
    find "$1" -type l -print0 | xargs -0 -r readlink -f -- | { grep -F -- "$shared" || true; }
}

mine="$(links_of "$dir" | sort -u)"
# Los que usan los demás modelos (uno por uno).
others="$(
    for m in "$hub"/models--*; do
        [[ -d "$m" && "$(realpath -e -- "$m")" != "$dir" ]] || continue
        links_of "$m"
    done | sort -u
)"

# Solo los exclusivos de este modelo.
only_mine="$(comm -23 <(printf '%s\n' "$mine" | sed '/^$/d') <(printf '%s\n' "$others" | sed '/^$/d'))"

count=0
while IFS= read -r f; do
    [[ -n "$f" ]] || continue
    # Otra defensa: el archivo tiene que estar dentro del almacén compartido.
    [[ "$f" == "$shared"* && -f "$f" ]] || continue
    rm -f -- "$f"
    count=$((count + 1))
done <<< "$only_mine"

rm -rf -- "$dir"
echo "borrado $(basename -- "$dir") ($count archivos del almacén compartido)"
