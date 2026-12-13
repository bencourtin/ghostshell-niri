pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Estado y autenticación del greeter, compartido por todas las pantallas.
//
// Sin GREETD_SOCK es una VISTA PREVIA: la autenticación es falsa y no se
// suspende, reinicia ni apaga nada.
//
// La contraseña solo vive en `secret` y `pending` (memoria). Nunca se escribe
// en disco ni en el log.
Singleton {
    id: root

    // ---------- modo y rutas ----------
    readonly property bool preview: !Quickshell.env("GREETD_SOCK")
    readonly property string home: Quickshell.env("HOME")
    readonly property string shared: Quickshell.env("NIRI_GREETER_SHARED") || (preview ? "" : "/var/lib/niri-greeter-shared")
    readonly property string stateDir: Quickshell.env("NIRI_GREETER_STATE") || (preview ? home + "/.local/state/niri-greeter-preview" : "/var/lib/niri-greeter")

    readonly property string colorsPath: shared ? shared + "/colors.json" : home + "/.local/state/niri-shell/colors.json"
    readonly property string wallpaperPath: shared ? shared + "/wallpaper" : home + "/.config/niri/current_wallpaper"
    readonly property string weatherPath: shared ? shared + "/weather.json" : stateDir + "/weather.json"

    // ---------- formulario ----------
    // phase: "form" | "auth" | "prompt" (PAM pide algo más) | "start"
    property string phase: "form"
    property var users: []
    property var systemSessions: []
    property int userIndex: 0            // users.length = "Otro"
    property string otherName: ""
    property string secret: ""           // lo escrito en el campo de contraseña
    property string pending: ""          // contraseña en espera de que PAM la pida
    property int sessionIndex: 0
    property string customCommand: ""
    property int failures: 0
    property string note: ""             // aviso corto (isla superior)
    property string promptText: ""
    property bool promptEcho: false

    signal failed()                      // para sacudir la tarjeta

    readonly property bool isOther: userIndex >= users.length
    readonly property string userName: isOther ? otherName.trim() : users[userIndex].name
    readonly property var sessions: systemSessions.concat([
        { id: "tty", name: "Terminal", argv: [isOther ? "/bin/sh" : users[userIndex]?.shell ?? "/bin/sh", "-l"], desktops: [] },
        { id: "custom", name: "Comando personalizado", argv: splitCommand(customCommand), desktops: [] }
    ])
    readonly property var session: sessions[Math.min(sessionIndex, sessions.length - 1)]

    // Parte un comando en argumentos respetando comillas. No pasa por un shell:
    // ni variables, ni tuberías, ni `;`.
    function splitCommand(line: string): var {
        const out = [];
        const re = /"([^"]*)"|'([^']*)'|([^\s"']+)/g;
        let m, last = -1;
        while ((m = re.exec(line)) !== null) {
            const piece = m[1] ?? m[2] ?? m[3];
            if (m.index === last)
                out[out.length - 1] += piece;
            else
                out.push(piece);
            last = re.lastIndex;
        }
        return out;
    }

    function selectUser(i: int) {
        if (phase === "prompt")
            cancel();
        userIndex = i;
        secret = "";
        note = "";
        failures = 0;
    }

    // ---------- flujo de autenticación ----------
    function submit() {
        if (phase === "prompt") {
            const answer = secret;
            secret = "";
            phase = "auth";
            backendRespond(answer);
            return;
        }
        if (phase !== "form")
            return;
        if (!userName) {
            note = "Escribe un usuario";
            return;
        }
        if (!secret) {
            note = "Escribe tu contraseña";
            return;
        }
        if (!session || session.argv.length === 0) {
            note = "Escribe un comando de sesión";
            return;
        }
        pending = secret;
        secret = "";
        note = "";
        phase = "auth";
        if (preview)
            fake.restart();
        else
            Greetd.createSession(userName);
    }

    function cancel() {
        pending = "";
        secret = "";
        note = "";
        phase = "form";
        fake.stop();
        if (!preview)
            Greetd.cancelSession();
    }

    function backendRespond(answer: string) {
        if (preview)
            fake.restart();
        else
            Greetd.respond(answer);
    }

    // PAM puede hacer varias preguntas. La primera oculta se contesta con la
    // contraseña ya escrita; cualquier otra se muestra y se espera respuesta.
    function onMessage(message: string, isError: bool, responseRequired: bool, echo: bool) {
        if (!responseRequired) {
            note = message;
            return;
        }
        if (pending && !echo) {
            const answer = pending;
            pending = "";
            backendRespond(answer);
            return;
        }
        promptText = message;
        promptEcho = echo;
        secret = "";
        phase = "prompt";
    }

    function onFailure() {
        pending = "";
        secret = "";
        note = "";
        failures++;
        phase = "form";
        failed();
    }

    function onReady() {
        pending = "";
        failures = 0;
        note = "";
        phase = "start";
        saveState();
        if (!preview)
            launchDelay.start();         // dejar terminar la animación
    }

    Connections {
        target: Greetd
        enabled: !root.preview
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            root.onMessage(message, error, responseRequired, echoResponse);
        }
        function onAuthFailure(message) {
            root.onFailure();
        }
        function onReadyToLaunch() {
            root.onReady();
        }
        function onError(error) {
            root.cancel();
            root.note = "Error de greetd: " + error;
        }
    }

    Timer {
        id: launchDelay
        interval: 700
        onTriggered: {
            const s = root.session;
            const env = ["XDG_SESSION_TYPE=" + (s.id === "tty" ? "tty" : "wayland")];
            if (s.desktops.length) {
                env.push("XDG_CURRENT_DESKTOP=" + s.desktops.join(":"));
                env.push("XDG_SESSION_DESKTOP=" + s.desktops[0]);
            }
            Greetd.launch(s.argv, env, true);   // true: cerrar Quickshell al lanzar
        }
    }

    // ---------- autenticación falsa (vista previa) ----------
    // "mal" falla; "codigo" pide una segunda respuesta; lo demás entra.
    Timer {
        id: fake
        interval: 900
        onTriggered: {
            if (root.pending === "mal")
                root.onFailure();
            else if (root.pending === "codigo") {
                root.pending = "";
                root.onMessage("Código de verificación:", false, true, true);
            } else
                root.onReady();
        }
    }

    // ---------- energía ----------
    property string ask: ""              // acción que espera el segundo clic
    function power(action: string) {     // "suspend" | "reboot" | "poweroff"
        if (action !== "suspend" && ask !== action) {
            ask = action;
            note = "";
            askTimeout.restart();
            return;
        }
        ask = "";
        const names = { suspend: "Suspender", reboot: "Reiniciar", poweroff: "Apagar" };
        if (preview)
            note = names[action] + " (vista previa: no se ejecuta)";
        else
            Quickshell.execDetached(["systemctl", action]);
    }
    Timer {
        id: askTimeout
        interval: 4000
        onTriggered: root.ask = ""
    }

    // ---------- último usuario y sesión ----------
    FileView {
        id: stateFile
        path: root.stateDir + "/state.json"
        blockLoading: true
        blockWrites: true                // debe quedar escrito antes de lanzar
        atomicWrites: true
        printErrors: false
    }
    function saveState() {
        stateFile.setText(JSON.stringify({ user: userName, session: session.id, custom: customCommand }));
    }
    function restoreState() {
        let s = {};
        try {
            s = JSON.parse(stateFile.text());
        } catch (e) {}
        customCommand = s.custom ?? "";
        const u = users.findIndex(x => x.name === s.user);
        if (u >= 0)
            userIndex = u;
        else if (s.user) {
            userIndex = users.length;
            otherName = s.user;
        }
        const ids = systemSessions.map(x => x.id).concat(["tty", "custom"]);
        const wanted = ids.indexOf(s.session ?? "niri");
        sessionIndex = Math.max(0, wanted);
    }

    property var capsLeds: []
    Process {
        running: true
        command: [Quickshell.shellDir + "/info.py", root.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const data = JSON.parse(text);
                root.users = data.users;
                root.systemSessions = data.sessions;
                root.capsLeds = data.capsLeds;
                root.restoreState();
            }
        }
    }

    // ---------- Bloq Mayús: Qt no lo expone, se lee el LED del teclado ----------
    property bool capsLock: false
    Instantiator {
        id: leds
        model: root.capsLeds
        delegate: FileView {
            required property string modelData
            path: modelData
            blockLoading: true
            printErrors: false
        }
    }
    Timer {
        interval: 300
        running: root.capsLeds.length > 0
        repeat: true
        onTriggered: {
            let on = false;
            for (let i = 0; i < leds.count; i++) {
                const f = leds.objectAt(i);
                f.reload();
                if (f.text().trim() !== "0" && f.text().trim() !== "")
                    on = true;
            }
            root.capsLock = on;
        }
    }

    // ---------- distribución de teclado (solo bajo niri) ----------
    readonly property bool hasNiri: !!Quickshell.env("NIRI_SOCKET")
    property var layoutNames: []
    property int layoutIndex: 0
    readonly property string layout: {
        const n = layoutNames[layoutIndex] ?? "";
        if (n.includes("Latin American"))
            return "latam";
        if (n.includes("(US)"))
            return "us";
        return n || "—";
    }
    function nextLayout() {
        Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"]);
    }
    Process {
        running: root.hasNiri
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                const ev = JSON.parse(line);
                if (ev.KeyboardLayoutsChanged) {
                    root.layoutNames = ev.KeyboardLayoutsChanged.keyboard_layouts.names;
                    root.layoutIndex = ev.KeyboardLayoutsChanged.keyboard_layouts.current_idx;
                } else if (ev.KeyboardLayoutSwitched) {
                    root.layoutIndex = ev.KeyboardLayoutSwitched.idx;
                }
            }
        }
    }
}
