# Selector de fondos (backlog 13)

Se abre con `> fondos` en el lanzador, desde Ajustes > Fondo, o
`qs ipc -p ~/proyectos/niri-shell call panels toggle walls`.

- **Mis fondos:** la carpeta `wallpaper.dir`. ← → cambia, Intro aplica.
- **Wallhaven:** solo SFW y ≥1920×1080, sin clave. Soltar una imagen en el
  selector la copia a la carpeta.

Elegir un fondo lo aplica de verdad (vista previa) con el script del rice.
Cancelar o Esc vuelven al anterior; un clic fuera conserva el elegido. Lo descargado queda en
`~/.cache/niri-shell/walls` y solo pasa a tu carpeta con **Aplicar**.

Piezas: `services/WallPickerState.qml`, `panels/WallPicker.qml`.
