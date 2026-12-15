#!/bin/sh
# Compila shaders/*.frag a .qsb (los .qsb van en el repo). Requiere qt6-shadertools.
cd "$(dirname "$0")/../shaders" || exit 1
for f in *.vert *.frag; do
    /usr/lib/qt6/bin/qsb --glsl "300 es,150" -o "$f.qsb" "$f" || exit 1
done
