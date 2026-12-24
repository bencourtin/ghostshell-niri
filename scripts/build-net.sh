#!/bin/sh
# Compila scripts/net.rs a bin/net (no va en el repo). Requiere rustc.
# Si ya está al día no hace nada: el shell lo llama al abrir Red y puertos.
cd "$(dirname "$0")/.." || exit 1
[ bin/net -nt scripts/net.rs ] && exit 0
mkdir -p bin && rustc --edition 2021 -O -C strip=symbols -C panic=abort -o bin/net.new scripts/net.rs && mv bin/net.new bin/net
