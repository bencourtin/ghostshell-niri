# Bandeja de archivos (backlog 12)

Arrastra archivos sobre la isla central: se abre la bandeja (hasta 4, el más
nuevo primero). Desde cada fila puedes arrastrarlos a otra ventana, mandarlos
«Al chat» o quitarlos. El botón «⧉ N» de la bandeja de la barra la vuelve a
abrir. Solo guarda rutas y se vacía al reiniciar el shell.

No es un panel: su capa a pantalla completa taparía la ventana de destino. Por
eso se cierra con su ×, no con Esc.

| Adjunto | Claude | ChatGPT |
|---|---|---|
| texto hasta 100 KB | se incluye en el mensaje | igual |
| imagen (png, jpg, webp, gif) | no | `codex --image` |
| PDF, binarios, más de 100 KB | no | no |

El contenido sale de tu equipo al **enviar** el mensaje, no al soltar ni al
adjuntar. Piezas: `services/FileTray.qml`, `island/FilesView.qml`.
