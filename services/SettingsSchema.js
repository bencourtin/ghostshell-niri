.pragma library
// Esquema de Ajustes (tabla RICH del mockup + qué está implementado).
// Una fila: id, l (nombre), t (sw|seg|sl|key|btn), def, o/min/max/unit, h (pista), i (icono),
// na (motivo si no está implementada), cfg (clave existente de config.json).

var sections = [
 {
  "id": "home",
  "name": "Cuenta",
  "group": "Personal",
  "icon": "user"
 },
 {
  "id": "general",
  "name": "General",
  "group": "Personal",
  "icon": "sliders"
 },
 {
  "id": "wall",
  "name": "Fondo",
  "group": "Personal",
  "icon": "image"
 },
 {
  "id": "theme",
  "name": "Tema",
  "group": "Personal",
  "icon": "palette"
 },
 {
  "id": "bar",
  "name": "Barra e islas",
  "group": "Escritorio",
  "icon": "layers"
 },
 {
  "id": "win",
  "name": "Ventanas y niri",
  "group": "Escritorio",
  "icon": "window"
 },
 {
  "id": "screen",
  "name": "Pantalla y audio",
  "group": "Escritorio",
  "icon": "monitor"
 },
 {
  "id": "notif",
  "name": "Notificaciones",
  "group": "Escritorio",
  "icon": "bell"
 },
 {
  "id": "keys",
  "name": "Atajos de teclado",
  "group": "Entrada",
  "icon": "keyboard"
 },
 {
  "id": "input",
  "name": "Entrada",
  "group": "Entrada",
  "icon": "mouse"
 },
 {
  "id": "power",
  "name": "Energía y juegos",
  "group": "Sistema",
  "icon": "bolt"
 },
 {
  "id": "start",
  "name": "Inicio y servicios",
  "group": "Sistema",
  "icon": "play"
 },
 {
  "id": "store",
  "name": "Almacenamiento",
  "group": "Sistema",
  "icon": "disk"
 },
 {
  "id": "env",
  "name": "Entornos y procesos",
  "group": "Sistema",
  "icon": "container"
 },
 {
  "id": "net",
  "name": "Red y puertos",
  "group": "Sistema",
  "icon": "network"
 },
 {
  "id": "priv",
  "name": "Privacidad",
  "group": "Datos y seguridad",
  "icon": "shield"
 },
 {
  "id": "ai",
  "name": "Chat IA",
  "group": "Datos y seguridad",
  "icon": "chat"
 },
 {
  "id": "adv",
  "name": "Avanzado",
  "group": "Datos y seguridad",
  "icon": "terminal"
 }
];

var rich = {
 "win": {
  "intro": "Se escriben en un archivo aparte que niri incluye; tu config no se toca.",
  "groups": [
   {
    "name": "Diseño",
    "icon": "window",
    "rows": [
     {
      "id": "win.gaps",
      "l": "Espacio entre ventanas",
      "t": "sl",
      "def": 12,
      "h": "layout.gaps",
      "i": "window",
      "min": 0,
      "max": 32,
      "unit": " px"
     },
     {
      "id": "win.rad",
      "l": "Esquinas redondeadas",
      "t": "sl",
      "def": 12,
      "h": "geometry-corner-radius, con clip-to-geometry",
      "i": "palette",
      "min": 0,
      "max": 24,
      "unit": " px"
     },
     {
      "id": "win.csd",
      "l": "Quitar barras de título de las apps",
      "t": "sw",
      "def": true,
      "h": "prefer-no-csd",
      "i": "window"
     },
     {
      "id": "win.ring",
      "l": "Anillo de foco",
      "t": "sw",
      "def": true,
      "h": "Resalta la ventana activa",
      "i": "palette"
     },
     {
      "id": "win.ringw",
      "l": "Grosor del anillo",
      "t": "sl",
      "def": 2,
      "h": "",
      "i": "palette",
      "min": 1,
      "max": 6,
      "unit": " px"
     },
     {
      "id": "win.shadow",
      "l": "Sombras",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "palette"
     },
     {
      "id": "win.strut",
      "l": "Margen para la barra flotante",
      "t": "sl",
      "def": 0,
      "h": "layout.struts, en el borde de la barra",
      "i": "window",
      "min": 0,
      "max": 64,
      "unit": " px"
     }
    ]
   },
   {
    "name": "Columnas",
    "icon": "window",
    "rows": [
     {
      "id": "win.defw",
      "l": "Ancho por defecto",
      "t": "seg",
      "def": "1/2",
      "h": "default-column-width",
      "i": "window",
      "o": [
       [
        "1/3",
        "1/3"
       ],
       [
        "1/2",
        "1/2"
       ],
       [
        "2/3",
        "2/3"
       ]
      ]
     },
     {
      "id": "win.pre",
      "l": "Anchos al pulsar Mod+R",
      "t": "seg",
      "def": "1/3 · 1/2 · 2/3",
      "h": "preset-column-widths",
      "i": "window",
      "o": [
       [
        "1/3 · 1/2 · 2/3",
        "1/3 · 1/2 · 2/3"
       ],
       [
        "1/2 · 1",
        "1/2 · 1"
       ],
       [
        "solo 1/2",
        "solo 1/2"
       ]
      ]
     },
     {
      "id": "win.cen",
      "l": "Centrar la columna enfocada",
      "t": "seg",
      "def": "nunca",
      "h": "center-focused-column",
      "i": "window",
      "o": [
       [
        "nunca",
        "nunca"
       ],
       [
        "siempre",
        "siempre"
       ],
       [
        "al desbordar",
        "al desbordar"
       ]
      ]
     },
     {
      "id": "win.cen1",
      "l": "Centrar si hay una sola columna",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "window"
     },
     {
      "id": "win.emp",
      "l": "Workspace vacío sobre el primero",
      "t": "sw",
      "def": false,
      "h": "empty-workspace-above-first",
      "i": "window"
     }
    ]
   },
   {
    "name": "Animaciones",
    "icon": "bolt",
    "rows": [
     {
      "id": "win.anim",
      "l": "Animaciones del compositor",
      "t": "sw",
      "def": true,
      "h": "animations",
      "i": "bolt"
     },
     {
      "id": "win.slow",
      "l": "Velocidad",
      "t": "sl",
      "def": 100,
      "h": "Menos es más lento",
      "i": "bolt",
      "min": 50,
      "max": 200,
      "unit": " %"
     },
     {
      "id": "win.zoom",
      "l": "Zoom de la vista general",
      "t": "sl",
      "def": 50,
      "h": "overview.zoom",
      "i": "bolt",
      "min": 20,
      "max": 60,
      "unit": " %"
     }
    ]
   },
   {
    "name": "Foco y ratón",
    "icon": "mouse",
    "rows": [
     {
      "id": "win.ffm",
      "l": "El foco sigue al ratón",
      "t": "sw",
      "def": false,
      "h": "focus-follows-mouse",
      "i": "mouse"
     },
     {
      "id": "win.warp",
      "l": "Mover el puntero a la ventana enfocada",
      "t": "sw",
      "def": false,
      "h": "warp-mouse-to-focus",
      "i": "mouse"
     },
     {
      "id": "win.back",
      "l": "Mod+número otra vez vuelve al anterior",
      "t": "sw",
      "def": true,
      "h": "workspace-auto-back-and-forth",
      "i": "window"
     },
     {
      "id": "win.hide",
      "l": "Ocultar cursor al escribir",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "mouse"
     },
     {
      "id": "win.idle",
      "l": "Ocultar cursor inactivo",
      "t": "seg",
      "def": "nunca",
      "h": "",
      "i": "mouse",
      "o": [
       [
        "nunca",
        "nunca"
       ],
       [
        "3 s",
        "3 s"
       ],
       [
        "10 s",
        "10 s"
       ]
      ]
     }
    ]
   },
   {
    "name": "Aplicar",
    "icon": "window",
    "rows": [
     {
      "id": "win.rules",
      "l": "Reglas por aplicación",
      "t": "btn",
      "def": "Editar",
      "h": "Abre config.kdl en el editor",
      "i": "apps",
      "b": "Editar"
     },
     {
      "id": "win.val",
      "l": "Validar la configuración",
      "t": "btn",
      "def": "niri validate",
      "h": "Siempre antes de recargar",
      "i": "file",
      "b": "niri validate"
     },
     {
      "id": "win.diff",
      "l": "Ver cambios pendientes",
      "t": "btn",
      "def": "Ver diff",
      "h": "No se aplica nada sin tu confirmación",
      "i": "file",
      "b": "Ver diff"
     }
    ]
   }
  ]
 },
 "input": {
  "intro": "Teclado, método de entrada para chino, ratón y cursor.",
  "groups": [
   {
    "name": "Teclado",
    "icon": "keyboard",
    "rows": [
     {
      "id": "in.lay",
      "l": "Distribución",
      "t": "seg",
      "def": "latam",
      "h": "xkb layout",
      "i": "keyboard",
      "o": [
       [
        "us,latam",
        "us + latam"
       ],
       [
        "latam",
        "latam"
       ],
       [
        "us",
        "us"
       ],
       [
        "es",
        "es"
       ]
      ]
     },
     {
      "id": "in.caps",
      "l": "Bloq Mayús actúa como",
      "t": "seg",
      "def": "normal",
      "h": "xkb options",
      "i": "keyboard",
      "o": [
       [
        "normal",
        "normal"
       ],
       [
        "Ctrl",
        "Ctrl"
       ],
       [
        "Esc",
        "Esc"
       ]
      ]
     },
     {
      "id": "in.del",
      "l": "Retraso de repetición",
      "t": "sl",
      "def": 300,
      "h": "repeat-delay",
      "i": "clock",
      "min": 150,
      "max": 600,
      "unit": " ms"
     },
     {
      "id": "in.rate",
      "l": "Velocidad de repetición",
      "t": "sl",
      "def": 25,
      "h": "repeat-rate",
      "i": "bolt",
      "min": 10,
      "max": 60,
      "unit": "/s"
     },
     {
      "id": "in.num",
      "l": "Bloq Num al iniciar",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "in.perwin",
      "l": "Distribución",
      "t": "seg",
      "def": "global",
      "h": "track-layout",
      "i": "keyboard",
      "o": [
       [
        "global",
        "global"
       ],
       [
        "por ventana",
        "por ventana"
       ]
      ]
     }
    ]
   },
   {
    "name": "Método de entrada (chino)",
    "icon": "globe",
    "rows": [
     {
      "id": "ime.on",
      "l": "Activar fcitx5",
      "t": "sw",
      "def": true,
      "h": "Para escribir en 中文",
      "i": "mouse",
      "na": "Se configura en fcitx5"
     },
     {
      "id": "ime.m",
      "l": "Método",
      "t": "seg",
      "def": "pinyin",
      "h": "",
      "i": "globe",
      "o": [
       [
        "pinyin",
        "pinyin"
       ],
       [
        "wubi",
        "wubi"
       ],
       [
        "zhuyin",
        "zhuyin"
       ]
      ],
      "na": "Se configura en fcitx5"
     },
     {
      "id": "ime.sc",
      "l": "Caracteres",
      "t": "seg",
      "def": "simplificados",
      "h": "",
      "i": "globe",
      "o": [
       [
        "simplificados",
        "simplificados"
       ],
       [
        "tradicionales",
        "tradicionales"
       ]
      ],
      "na": "Se configura en fcitx5"
     },
     {
      "id": "ime.key",
      "l": "Cambiar de método",
      "t": "key",
      "def": "Ctrl+Space",
      "h": "",
      "i": "globe",
      "na": "Se configura en fcitx5"
     },
     {
      "id": "ime.size",
      "l": "Tamaño de la lista de candidatos",
      "t": "sl",
      "def": 16,
      "h": "",
      "i": "mouse",
      "min": 12,
      "max": 24,
      "unit": " px",
      "na": "Se configura en fcitx5"
     },
     {
      "id": "ime.open",
      "l": "Configurar fcitx5",
      "t": "btn",
      "b": "Abrir",
      "h": "fcitx5-configtool",
      "i": "globe",
      "def": null
     }
    ]
   },
   {
    "name": "Ratón",
    "icon": "mouse",
    "rows": [
     {
      "id": "ms.prof",
      "l": "Aceleración",
      "t": "seg",
      "def": "plana",
      "h": "plana es lo habitual para juegos",
      "i": "mouse",
      "o": [
       [
        "plana",
        "plana"
       ],
       [
        "adaptativa",
        "adaptativa"
       ]
      ]
     },
     {
      "id": "ms.sp",
      "l": "Velocidad",
      "t": "sl",
      "def": 0,
      "h": "accel-speed ÷ 10",
      "i": "bolt",
      "min": -10,
      "max": 10,
      "unit": ""
     },
     {
      "id": "ms.nat",
      "l": "Scroll natural",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "mouse"
     },
     {
      "id": "ms.left",
      "l": "Modo zurdo",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "mouse"
     }
    ]
   },
   {
    "name": "Cursor",
    "icon": "mouse",
    "rows": [
     {
      "id": "cu.th",
      "l": "Tema",
      "t": "seg",
      "def": "Adwaita",
      "h": "xcursor-theme · las apps abiertas necesitan reiniciar la sesión",
      "i": "palette",
      "o": [
       [
        "Adwaita",
        "Adwaita"
       ],
       [
        "Bibata",
        "Bibata"
       ]
      ]
     },
     {
      "id": "cu.sz",
      "l": "Tamaño",
      "t": "sl",
      "def": 24,
      "h": "se aplica del todo al reiniciar la sesión",
      "i": "mouse",
      "min": 16,
      "max": 48,
      "unit": " px"
     }
    ]
   }
  ]
 },
 "notif": {
  "intro": "Cómo aparecen las tarjetas de aviso y qué dice la isla.",
  "groups": [
   {
    "name": "Aspecto",
    "icon": "bell",
    "rows": [
     {
      "id": "nt.isl",
      "l": "Resumen en la isla",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "bell"
     },
     {
      "id": "nt.dur",
      "l": "Duración",
      "t": "sl",
      "def": 5,
      "h": "",
      "i": "clock",
      "min": 2,
      "max": 15,
      "unit": " s",
      "cfg": "general.notifSeconds"
     },
     {
      "id": "nt.max",
      "l": "Máximo visibles a la vez",
      "t": "sl",
      "def": 4,
      "h": "",
      "i": "bell",
      "min": 1,
      "max": 6,
      "unit": ""
     },
     {
      "id": "nt.grp",
      "l": "Agrupar por app",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "bell",
      "na": "El panel de Avisos siempre agrupa"
     },
     {
      "id": "nt.hide",
      "l": "Ocultar vista previa de mensajes",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "eye"
     },
     {
      "id": "nt.snd",
      "l": "Sonido",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "volume"
     },
     {
      "id": "nt.vol",
      "l": "Volumen del sonido",
      "t": "sl",
      "def": 60,
      "h": "",
      "i": "volume",
      "min": 0,
      "max": 100,
      "unit": " %"
     }
    ]
   },
   {
    "name": "No molestar",
    "icon": "bell",
    "rows": [
     {
      "id": "dn.sch",
      "l": "Horario automático",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "clock"
     },
     {
      "id": "dn.from",
      "l": "Desde",
      "t": "seg",
      "def": "23:00",
      "h": "",
      "i": "clock",
      "o": [
       [
        "22:00",
        "22:00"
       ],
       [
        "23:00",
        "23:00"
       ],
       [
        "00:00",
        "00:00"
       ]
      ]
     },
     {
      "id": "dn.to",
      "l": "Hasta",
      "t": "seg",
      "def": "07:00",
      "h": "",
      "i": "clock",
      "o": [
       [
        "06:00",
        "06:00"
       ],
       [
        "07:00",
        "07:00"
       ],
       [
        "08:00",
        "08:00"
       ]
      ]
     },
     {
      "id": "dn.game",
      "l": "Activar al jugar",
      "t": "sw",
      "def": true,
      "h": "Va con el modo juego",
      "i": "bell"
     },
     {
      "id": "dn.share",
      "l": "Activar al compartir pantalla",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "monitor"
     },
     {
      "id": "dn.call",
      "l": "Dejar pasar llamadas de Discord",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps",
      "na": "No se pueden distinguir las llamadas de Discord"
     }
    ]
   },
   {
    "name": "Por aplicación",
    "icon": "apps",
    "rows": [
     {
      "id": "ap.steam",
      "l": "Steam",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps"
     },
     {
      "id": "ap.disc",
      "l": "Discord",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps"
     },
     {
      "id": "ap.wech",
      "l": "WeChat",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps"
     },
     {
      "id": "ap.spot",
      "l": "Spotify (canciones)",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps"
     },
     {
      "id": "ap.cc",
      "l": "Claude Code (trabajos terminados)",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps"
     },
     {
      "id": "ap.sys",
      "l": "Sistema",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "palette"
     }
    ]
   },
   {
    "name": "Historial",
    "icon": "clipboard",
    "rows": [
     {
      "id": "hi.keep",
      "l": "Guardar",
      "t": "seg",
      "def": "7 días",
      "h": "",
      "i": "bell",
      "o": [
       [
        "no",
        "no"
       ],
       [
        "7 días",
        "7 días"
       ],
       [
        "30 días",
        "30 días"
       ]
      ],
      "na": "El historial no se guarda entre sesiones"
     },
     {
      "id": "hi.clr",
      "l": "Borrar historial",
      "t": "btn",
      "def": "Borrar",
      "h": "",
      "i": "trash",
      "b": "Borrar"
     }
    ]
   }
  ]
 },
 "keys": {
  "intro": "Pulsa un atajo y escribe la combinación nueva. Si ya está en uso, te avisa.",
  "groups": [
   {
    "name": "Ventanas",
    "icon": "window",
    "rows": [
     {
      "id": "k.term",
      "l": "Terminal",
      "t": "key",
      "def": "Mod+T",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.launch",
      "l": "Lanzador",
      "t": "key",
      "def": "Mod+D",
      "h": "",
      "i": "apps"
     },
     {
      "id": "k.close",
      "l": "Cerrar ventana",
      "t": "key",
      "def": "Mod+Q",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.left",
      "l": "Columna a la izquierda",
      "t": "key",
      "def": "Mod+Left",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.right",
      "l": "Columna a la derecha",
      "t": "key",
      "def": "Mod+Right",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.mvl",
      "l": "Mover columna a la izquierda",
      "t": "key",
      "def": "Mod+Ctrl+Left",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.mvr",
      "l": "Mover columna a la derecha",
      "t": "key",
      "def": "Mod+Ctrl+Right",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.w",
      "l": "Cambiar ancho",
      "t": "key",
      "def": "Mod+R",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.max",
      "l": "Maximizar columna",
      "t": "key",
      "def": "Mod+F",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.full",
      "l": "Pantalla completa",
      "t": "key",
      "def": "Mod+Shift+F",
      "h": "",
      "i": "monitor"
     },
     {
      "id": "k.cen",
      "l": "Centrar columna",
      "t": "key",
      "def": "Mod+C",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.float",
      "l": "Flotante",
      "t": "key",
      "def": "Mod+V",
      "h": "",
      "i": "keyboard"
     }
    ]
   },
   {
    "name": "Workspaces",
    "icon": "window",
    "rows": [
     {
      "id": "k.ov",
      "l": "Vista general",
      "t": "key",
      "def": "Mod+O",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.wd",
      "l": "Workspace de abajo",
      "t": "key",
      "def": "Mod+U",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.wu",
      "l": "Workspace de arriba",
      "t": "key",
      "def": "Mod+I",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.cd",
      "l": "Llevar columna abajo",
      "t": "key",
      "def": "Mod+Ctrl+U",
      "h": "",
      "i": "window"
     },
     {
      "id": "k.cu",
      "l": "Llevar columna arriba",
      "t": "key",
      "def": "Mod+Ctrl+I",
      "h": "",
      "i": "window"
     }
    ]
   },
   {
    "name": "Shell",
    "icon": "keyboard",
    "rows": [
     {
      "id": "k.ai",
      "l": "Chat IA",
      "t": "key",
      "def": "Mod+A",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.clip",
      "l": "Portapapeles",
      "t": "key",
      "def": "Mod+Alt+V",
      "h": "",
      "i": "clipboard"
     },
     {
      "id": "k.wall",
      "l": "Fondos",
      "t": "key",
      "def": "Mod+Alt+W",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.game",
      "l": "Menú de juegos",
      "t": "key",
      "def": "Mod+G",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.dnd",
      "l": "No molestar",
      "t": "key",
      "def": "Mod+N",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.prof",
      "l": "Siguiente perfil de escritorio",
      "t": "key",
      "def": "Mod+P",
      "h": "",
      "i": "keyboard",
      "na": "No existe esa acción todavía"
     },
     {
      "id": "k.lock",
      "l": "Bloquear",
      "t": "key",
      "def": "Mod+Alt+L",
      "h": "",
      "i": "lock"
     },
     {
      "id": "k.help",
      "l": "Chuleta de atajos",
      "t": "key",
      "def": "Mod+Shift+Slash",
      "h": "",
      "i": "keyboard"
     }
    ]
   },
   {
    "name": "Captura",
    "icon": "keyboard",
    "rows": [
     {
      "id": "k.shot",
      "l": "Captura de pantalla",
      "t": "key",
      "def": "Print",
      "h": "",
      "i": "monitor"
     },
     {
      "id": "k.reg",
      "l": "Captura de región",
      "t": "key",
      "def": "Mod+Shift+S",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.rec",
      "l": "Grabar pantalla",
      "t": "key",
      "def": "Mod+Shift+R",
      "h": "",
      "i": "monitor",
      "na": "Se graba desde Captura"
     },
     {
      "id": "k.ocr",
      "l": "Reconocer texto (OCR)",
      "t": "key",
      "def": "Mod+Shift+T",
      "h": "",
      "i": "keyboard",
      "na": "El OCR está dentro de Captura"
     }
    ]
   },
   {
    "name": "Sesión",
    "icon": "keyboard",
    "rows": [
     {
      "id": "k.quit",
      "l": "Salir de niri",
      "t": "key",
      "def": "Mod+Shift+E",
      "h": "",
      "i": "keyboard"
     },
     {
      "id": "k.reset",
      "l": "Restablecer todos los atajos",
      "t": "btn",
      "def": "Restablecer",
      "h": "Vuelve a los de fábrica",
      "i": "keyboard",
      "b": "Restablecer"
     }
    ]
   }
  ]
 },
 "power": {
  "intro": "Modo juego, suspensión y perfiles de energía.",
  "groups": [
   {
    "name": "Modo juego",
    "icon": "bolt",
    "rows": [
     {
      "id": "pw.auto",
      "l": "Activar solo al abrir un juego",
      "t": "sw",
      "def": false,
      "h": "Detecta juegos de Steam y gamescope",
      "i": "bolt"
     },
     {
      "id": "pw.anim",
      "l": "Apagar animaciones del shell",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "bolt"
     },
     {
      "id": "pw.blur",
      "l": "Apagar el desenfoque",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "palette"
     },
     {
      "id": "pw.wid",
      "l": "Pausar widgets y consultas",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "bolt",
      "na": "Todavía no implementado"
     },
     {
      "id": "pw.fps",
      "l": "Mostrar FPS en la isla",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "bolt",
      "na": "Todavía no implementado"
     },
     {
      "id": "pw.vram",
      "l": "Liberar VRAM de Ollama al jugar",
      "t": "sw",
      "def": true,
      "h": "Descarga el modelo local",
      "i": "cpu"
     },
     {
      "id": "pw.back",
      "l": "Volver a lo normal tras cerrar",
      "t": "seg",
      "def": "10 s",
      "h": "",
      "i": "clock",
      "o": [
       [
        "al instante",
        "al instante"
       ],
       [
        "10 s",
        "10 s"
       ]
      ]
     }
    ]
   },
   {
    "name": "Energía",
    "icon": "bolt",
    "rows": [
     {
      "id": "pw.prof",
      "l": "Perfil",
      "t": "seg",
      "def": "equilibrado",
      "h": "power-profiles-daemon · es el perfil actual del sistema",
      "i": "bolt",
      "o": [
       [
        "ahorro",
        "ahorro"
       ],
       [
        "equilibrado",
        "equilibrado"
       ],
       [
        "rendimiento",
        "rendimiento"
       ]
      ]
     },
     {
      "id": "pw.off",
      "l": "Apagar pantalla tras",
      "t": "seg",
      "def": "nunca",
      "h": "",
      "i": "clock",
      "o": [
       [
        "5 min",
        "5 min"
       ],
       [
        "10 min",
        "10 min"
       ],
       [
        "nunca",
        "nunca"
       ]
      ]
     },
     {
      "id": "pw.lock",
      "l": "Bloquear tras",
      "t": "seg",
      "def": 0,
      "h": "",
      "i": "lock",
      "o": [
       [
        5,
        "5 min"
       ],
       [
        10,
        "10 min"
       ],
       [
        15,
        "15 min"
       ],
       [
        0,
        "nunca"
       ]
      ],
      "cfg": "screen.lockAfter"
     },
     {
      "id": "pw.susp",
      "l": "Suspender tras",
      "t": "seg",
      "def": 0,
      "h": "",
      "i": "clock",
      "o": [
       [
        30,
        "30 min"
       ],
       [
        60,
        "1 h"
       ],
       [
        0,
        "nunca"
       ]
      ],
      "cfg": "screen.suspendAfter"
     },
     {
      "id": "pw.sg",
      "l": "Suspender con un juego abierto",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "bolt"
     },
     {
      "id": "pw.btn",
      "l": "Botón de encendido",
      "t": "seg",
      "def": "menú",
      "h": "",
      "i": "bolt",
      "o": [
       [
        "menú",
        "menú"
       ],
       [
        "suspender",
        "suspender"
       ],
       [
        "nada",
        "nada"
       ]
      ],
      "na": "Lo decide logind (requiere admin)"
     }
    ]
   },
   {
    "name": "GPU",
    "icon": "cpu",
    "rows": [
     {
      "id": "gp.lim",
      "l": "Límite de potencia",
      "t": "sl",
      "def": 100,
      "h": "nvidia-smi pide root: el shell solo copia el comando",
      "i": "cpu",
      "min": 60,
      "max": 100,
      "unit": " %"
     },
     {
      "id": "gp.cmd",
      "l": "Comando para aplicar el límite",
      "t": "btn",
      "b": "Copiar",
      "h": "",
      "i": "cpu",
      "def": null
     }
    ]
   }
  ]
 },
 "start": {
  "intro": "Qué arranca con la sesión. Se escribe en el archivo de inicio de niri.",
  "groups": [
   {
    "name": "Shell",
    "icon": "play",
    "rows": [
     {
      "id": "st.shell",
      "l": "Iniciar el shell con niri",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "play"
     },
     {
      "id": "st.pol",
      "l": "Agente de permisos (polkit)",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "play"
     },
     {
      "id": "st.clip",
      "l": "Historial del portapapeles",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "clipboard"
     },
     {
      "id": "st.idle",
      "l": "Bloqueo por inactividad",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "lock"
     },
     {
      "id": "st.wp",
      "l": "Servicio de fondos de pantalla",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "monitor"
     }
    ]
   },
   {
    "name": "Aplicaciones",
    "icon": "apps",
    "rows": [
     {
      "id": "st.steam",
      "l": "Steam minimizado",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps"
     },
     {
      "id": "st.disc",
      "l": "Discord minimizado",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "apps"
     },
     {
      "id": "st.wech",
      "l": "WeChat",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "apps"
     },
     {
      "id": "st.spot",
      "l": "Spotify",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "apps"
     }
    ]
   },
   {
    "name": "Servicios",
    "icon": "play",
    "rows": [
     {
      "id": "st.oll",
      "l": "Ollama",
      "t": "sw",
      "def": true,
      "h": "systemd",
      "i": "cpu"
     },
     {
      "id": "st.dock",
      "l": "Docker",
      "t": "sw",
      "def": false,
      "h": "systemd",
      "i": "cpu"
     },
     {
      "id": "st.delay",
      "l": "Retraso tras iniciar sesión",
      "t": "seg",
      "def": "ninguno",
      "h": "",
      "i": "clock",
      "o": [
       [
        "ninguno",
        "ninguno"
       ],
       [
        "5 s",
        "5 s"
       ],
       [
        "15 s",
        "15 s"
       ]
      ]
     },
     {
      "id": "st.file",
      "l": "Archivo de inicio de niri",
      "t": "btn",
      "def": "Abrir",
      "h": "config.kdl",
      "i": "file",
      "b": "Abrir"
     }
    ]
   }
  ]
 },
 "priv": {
  "intro": "Indicadores, portapapeles, capturas y bloqueo.",
  "groups": [
   {
    "name": "Indicadores",
    "icon": "shield",
    "rows": [
     {
      "id": "pr.mic",
      "l": "Aviso de micrófono en uso",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "mic"
     },
     {
      "id": "pr.cam",
      "l": "Aviso de cámara en uso",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "camera"
     },
     {
      "id": "pr.scr",
      "l": "Aviso de pantalla compartida",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "monitor"
     },
     {
      "id": "pr.port",
      "l": "Avisar de puertos nuevos expuestos a la LAN",
      "t": "sw",
      "def": false,
      "h": "Revisa los puertos cada 5 s en segundo plano",
      "i": "globe",
      "cfg": "net.portAlert"
     }
    ]
   },
   {
    "name": "Portapapeles",
    "icon": "clipboard",
    "rows": [
     {
      "id": "cb.on",
      "l": "Guardar historial",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "clipboard"
     },
     {
      "id": "cb.max",
      "l": "Entradas máximas",
      "t": "sl",
      "def": 100,
      "h": "",
      "i": "shield",
      "min": 20,
      "max": 500,
      "unit": ""
     },
     {
      "id": "cb.exp",
      "l": "Caducan a los",
      "t": "seg",
      "def": "nunca",
      "h": "",
      "i": "clock",
      "o": [
       [
        "1 día",
        "1 día"
       ],
       [
        "7 días",
        "7 días"
       ],
       [
        "nunca",
        "nunca"
       ]
      ]
     },
     {
      "id": "cb.pw",
      "l": "Ignorar gestores de contraseñas",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "lock",
      "na": "Siempre activo: no se desactiva"
     },
     {
      "id": "cb.img",
      "l": "Guardar imágenes",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "shield"
     }
    ]
   },
   {
    "name": "Capturas",
    "icon": "shield",
    "rows": [
     {
      "id": "sc.copy",
      "l": "Copiar al portapapeles",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "clipboard",
      "na": "Las capturas siempre se copian"
     },
     {
      "id": "sc.ocr",
      "l": "Reconocer texto en local",
      "t": "sw",
      "def": true,
      "h": "Nada sale de tu PC",
      "i": "shield",
      "na": "El OCR siempre es local"
     },
     {
      "id": "sc.hide",
      "l": "Ocultar avisos al capturar",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "shield",
      "na": "Todavía no implementado"
     }
    ]
   },
   {
    "name": "Bloqueo",
    "icon": "lock",
    "rows": [
     {
      "id": "lk.susp",
      "l": "Bloquear al suspender",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "lock",
      "na": "Lo gestiona el bloqueo actual"
     },
     {
      "id": "lk.pw",
      "l": "Pedir contraseña al despertar",
      "t": "sw",
      "def": true,
      "h": "",
      "i": "lock",
      "na": "Lo gestiona el bloqueo actual"
     },
     {
      "id": "lk.not",
      "l": "Mostrar avisos en la pantalla de bloqueo",
      "t": "sw",
      "def": false,
      "h": "",
      "i": "lock",
      "na": "Lo gestiona el bloqueo actual"
     }
    ]
   }
  ]
 }
};

// ---------- Estudio y enfoque, e historial (handoff 2026-12-16, punto 11) ----------
function sw(id, l, def, h, i) { return {id: id, l: l, t: "sw", def: def, h: h, i: i}; }
function seg(id, l, def, h, i, o) { return {id: id, l: l, t: "seg", def: def, h: h, i: i, o: o}; }
function btn(id, l, b, h, i) { return {id: id, l: l, t: "btn", b: b, h: h, i: i}; }

sections.splice(sections.findIndex(function (s) { return s.id === "keys"; }), 0,
    {id: "study", name: "Estudio y enfoque", group: "Escritorio", icon: "clock"});

rich.study = {intro: "Todo se guarda y se calcula en este equipo. Nada arranca solo.", groups: [
    {name: "Vocabulario HSK", icon: "globe", rows: [
        sw("hsk.on", "Tarjetas de repaso", true, "", "globe"),
        seg("hsk.rest", "Tarjeta en reposo", "alterna", "Alternar: unos 10 s de cada minuto", "clock",
            [["alterna", "alternar"], ["siempre", "siempre"], ["nunca", "nunca"]]),
        seg("hsk.goal", "Meta de repasos al día", 10, "", "check", [[5, "5"], [10, "10"], [20, "20"], [40, "40"]]),
        btn("hsk.deck", "Mazo de tarjetas", "Editar", "JSON con hanzi, pinyin, español y nivel", "edit")
    ]},
    {name: "Traductor", icon: "swap", rows: [
        sw("tr.on", "Traductor de la selección", true, "Solo con Ollama en este equipo; sin nube", "swap"),
        seg("tr.model", "Modelo local", "qwen2.5:7b", "Debe estar descargado en Ollama", "cpu",
            [["qwen2.5:3b", "qwen2.5:3b"], ["qwen2.5:7b", "qwen2.5:7b"], ["qwen3:8b", "qwen3:8b"]])
    ]},
    {name: "Pomodoro y enfoque", icon: "clock", rows: [
        sw("fo.on", "Enfoque por bloques", true, "4 rondas; se empieza a mano", "clock"),
        seg("fo.dur", "Duración del bloque", 25, "", "clock", [[25, "25 min"], [50, "50 min"]]),
        seg("fo.brk", "Descanso", 5, "", "clock", [[5, "5 min"], [10, "10 min"]]),
        sw("fo.dnd", "No molestar durante el enfoque", true, "Las críticas pasan", "bell-off"),
        sw("fo.mute", "Silenciar Discord", false, "Solo su audio de salida", "volume-mute"),
        sw("fo.cc", "Vincular con Claude Code", false, "Empieza y termina con la sesión; solo mira el proceso", "terminal"),
        btn("fo.start", "Sesión de enfoque", "Empezar", "También: > enfoque en el lanzador", "play")
    ]},
    {name: "Proyecto", icon: "folder", rows: [
        sw("pj.on", "Estado del repo en la isla", true, "Con una terminal o editor enfocados", "folder"),
        seg("pj.ed", "Abrir en", "code-oss", "", "code", [["code-oss", "Code-OSS"], ["zed", "Zed"]]),
        btn("pj.unhide", "Repos ocultos", "Mostrar todos", "", "eye")
    ]}
]};

// ---------- Lanzador (handoff 2026-12-24, punto 16) ----------
// Las listas (carpetas, apps excluidas, sesiones) las pone settings/PageLauncher.qml.
sections.splice(sections.findIndex(function (s) { return s.id === "keys"; }), 0,
    {id: "launcher", name: "Lanzador", group: "Escritorio", icon: "search"},
    {id: "weather", name: "Clima", group: "Escritorio", icon: "partly"});    // settings/PageWeather.qml

rich.launcher = {intro: "Super+D. Todo se busca en este equipo; nunca instala ni borra nada.", groups: [
    {name: "Modos", icon: "search", rows: [
        sw("la.act", "> Acciones del shell", true, "Modo juego, perfiles, repetición, límite de la GPU", "bolt"),
        sw("la.win", "w Ventanas", true, "", "window"),
        sw("la.clip", "c Portapapeles", true, "Cuánto se guarda: Ajustes > Privacidad", "clipboard"),
        sw("la.calc", "= Calculadora", true, "Sin prefijo, los cálculos salen igual en Todo", "calculator"),
        sw("la.zh", "zh Traducir", true, "Diccionario local", "language"),
        sw("la.emoji", ": Emojis", true, "", "emoji"),
        sw("la.proc", "p Procesos", true, "Terminar uno siempre pide confirmación", "cpu"),
        sw("la.set", "s Ajustes rápidos", true, "", "sliders"),
        sw("la.ses", "@ Sesiones y proyectos", true, "", "layers"),
        sw("la.file", "f Archivos", true, "También en Todo, desde dos letras", "file"),
        sw("la.web", "? Buscar en la web", false, "Lo que escribas tras ? sale a internet al pulsar Intro", "globe")
    ]}
]};

rich.notif.groups.push({name: "Historial", icon: "clock", rows: [
    sw("nh.on", "Guardar historial", true, "Solo en este equipo", "clock"),
    seg("nh.max", "Máximo de avisos", 500, "", "layers", [[100, "100"], [500, "500"], [1000, "1000"]]),
    seg("nh.days", "Conservar", 30, "", "calendar", [[7, "7 días"], [30, "30 días"], [90, "90 días"]]),
    btn("nh.open", "Ver historial", "Abrir", "Ahí se borra y se excluyen apps", "search")
]});
