pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Brightness: brillo del monitor externo por DDC/CI (ddcutil).
//
// Un monitor de escritorio no expone /sys/class/backlight: el brillo se cambia
// mandándole comandos por el bus I2C del cable (VCP 0x10 = brillo).
// Cada llamada a ddcutil tarda ~0,5-0,7 s, así que:
//   * al arrancar se busca el bus una vez (`ddcutil detect`);
//   * set() no llama a ddcutil en cada movimiento del slider: guarda el valor
//     pedido y lo envía cuando termina la escritura anterior (siempre el último).
//
//   Brightness.available   hay un monitor que responde
//   Brightness.value       0..100 (lo último pedido, para que el slider no salte)
//   Brightness.set(v)      pedir un valor
//   Brightness.refresh()   volver a leer del monitor

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string bus: ""        // número del bus I2C, p. ej. "3"
    property bool available: false
    property int value: 0
    property int max: 100
    property int _pending: -1      // valor que falta enviar (-1 = nada)

    function set(v: int) {
        v = Math.max(0, Math.min(max, Math.round(v)));
        value = v;
        _pending = v;
        if (!writer.running)
            flush();
    }
    function flush() {
        if (_pending < 0 || bus === "")
            return;
        // --noverify: no releer después de escribir (la mitad del tiempo).
        writer.command = ["ddcutil", "--bus", bus, "--noverify", "setvcp", "10", String(_pending)];
        _pending = -1;
        writer.running = true;
    }
    function refresh() {
        if (bus !== "" && !reader.running && !writer.running && _pending < 0)
            reader.running = true;
    }

    // ---------- 1. buscar el monitor ----------
    Process {
        running: true
        command: ["ddcutil", "detect", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                // "   I2C bus:          /dev/i2c-3"
                const m = text.match(/I2C bus:\s*\/dev\/i2c-(\d+)/);
                if (m) {
                    root.bus = m[1];
                    reader.running = true;
                }
            }
        }
    }

    // ---------- 2. leer el brillo actual ----------
    Process {
        id: reader
        command: ["ddcutil", "--bus", root.bus, "getvcp", "10", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                // "VCP 10 C 100 100"  -> actual, máximo
                const m = text.match(/VCP 10 C (\d+) (\d+)/);
                if (m) {
                    root.max = parseInt(m[2]);
                    root.value = parseInt(m[1]);
                    root.available = true;
                }
            }
        }
    }

    // ---------- 3. escribir ----------
    Process {
        id: writer
        onExited: root.flush() // si llegó otro valor mientras tanto, enviarlo
    }
}
