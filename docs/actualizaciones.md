# Aviso de actualizaciones (backlog 14)

Cuando hay algo pendiente aparece una píldora con el número junto a la isla
central. También se abre con `> actualizaciones` en el lanzador o
`qs ipc -p ~/proyectos/niri-shell call panels toggle updates`.

- **Consulta:** `checkupdates` (repos, sin tocar la base de datos del sistema) y
  `paru -Qua` (AUR). Al arrancar, cada 3 horas y tras cada operación de pacman.
- **Avisos:** driver de NVIDIA o kernel (reiniciar), juego abierto. Con un
  flasheo o una instalación en curso el botón queda deshabilitado.
- **Actualizar en terminal:** abre `alacritty` con `paru -Syu`; ahí se pide
  contraseña y confirmación. El shell nunca instala por su cuenta.
- **Después:** oculta la píldora hasta que aparezca una versión nueva.

Piezas: `services/Updates.qml`, `island/UpdatesView.qml`, la píldora en
`island/CenterIsland.qml`.
