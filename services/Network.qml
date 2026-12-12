pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Network: estado de red resumido para la barra.
//
// Quickshell.Networking habla con NetworkManager por D-Bus. Aquí lo reducimos
// a lo que necesita un ícono:
//
//   Network.kind      "wired" | "wifi" | "none"
//   Network.name      nombre de la red / interfaz conectada
//   Network.signal    0..1 en wifi (fuerza de la señal)
//   Network.online    true si NetworkManager confirma salida a internet
//                     (o, si no puede comprobarlo, si hay algo conectado)

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
    // De la lista de redes del wifi, la conectada.
    readonly property var wifiNet: wifi ? (wifi.networks.values.find(n => n.connected) ?? null) : null

    readonly property string kind: wired ? "wired" : (wifi ? "wifi" : "none")
    readonly property string name: wired ? (wired.network?.name || wired.name) : (wifiNet?.name ?? "")
    readonly property real signal: wifiNet?.signalStrength ?? 0
    readonly property bool online: Networking.canCheckConnectivity ? Networking.connectivity === NetworkConnectivity.Full : kind !== "none"
}
