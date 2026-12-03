pragma Singleton
import Quickshell
import Quickshell.Networking
import QtQuick

Singleton {
    id: root

    // Retain model references so Quickshell.Networking populates device state
    readonly property var devicesModel: Networking.devices

    readonly property var primaryDevice: {
        const list = Networking.devices.values
        let fallback = null
        for (let i = 0; i < list.length; i++) {
            const d = list[i]
            if (d.connected) return d
            if (!fallback && (d.type === DeviceType.Wifi || d.type === DeviceType.Wired)) {
                fallback = d
            }
        }
        return fallback
    }

    readonly property var wifiDevice: {
        const list = Networking.devices.values
        for (let i = 0; i < list.length; i++) {
            if (list[i].type === DeviceType.Wifi) return list[i]
        }
        return null
    }

    readonly property bool hasWifi: wifiDevice !== null
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool connected: primaryDevice !== null && primaryDevice.connected
    readonly property bool isWired: primaryDevice !== null && primaryDevice.type === DeviceType.Wired
    readonly property bool isWifi: primaryDevice !== null && primaryDevice.type === DeviceType.Wifi

    readonly property string activeName: {
        if (!primaryDevice) return "Sin red"
        if (isWifi) {
            const nets = primaryDevice.networks ? primaryDevice.networks.values : []
            for (let i = 0; i < nets.length; i++) {
                if (nets[i].connected) return nets[i].name
            }
            return primaryDevice.connected ? "Wi-Fi" : "Desconectado"
        }
        if (isWired) {
            return primaryDevice.connected ? (primaryDevice.name + " (Ethernet)") : "Cable desconectado"
        }
        return primaryDevice.name || "Red"
    }

    readonly property string icon: {
        if (!connected) return hasWifi && !wifiEnabled ? "󰤭" : "󰖪"
        if (isWired) return "󰈀"
        return "󰤨"
    }

    readonly property string connectivityLabel: {
        switch (Networking.connectivity) {
            case NetworkConnectivity.Full: return "En línea"
            case NetworkConnectivity.Limited: return "Limitada"
            case NetworkConnectivity.Portal: return "Portal cautivo"
            case NetworkConnectivity.None: return "Sin acceso"
            default: return "Desconocida"
        }
    }

    function toggleWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled
    }

    function scanWifi() {
        if (wifiDevice) {
            wifiDevice.scannerEnabled = true
        }
    }
}
