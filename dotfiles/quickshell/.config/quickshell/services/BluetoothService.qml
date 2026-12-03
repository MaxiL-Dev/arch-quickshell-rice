pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import QtQuick

Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool powered: available ? adapter.enabled : false
    readonly property bool discovering: available ? adapter.discovering : false

    readonly property var allDevices: Bluetooth.devices ? Bluetooth.devices.values : []

    readonly property var pairedDevices: {
        const out = []
        for (let i = 0; i < allDevices.length; i++) {
            const d = allDevices[i]
            if (d && (d.paired || d.bonded)) {
                out.push(d)
            }
        }
        out.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            return (a.name || a.address).localeCompare(b.name || b.address)
        })
        return out
    }

    readonly property var nearbyDevices: {
        const out = []
        for (let i = 0; i < allDevices.length; i++) {
            const d = allDevices[i]
            if (d && !d.paired && !d.bonded && (d.name || d.deviceName)) {
                out.push(d)
            }
        }
        return out
    }

    readonly property int connectedCount: {
        let count = 0
        for (let i = 0; i < pairedDevices.length; i++) {
            if (pairedDevices[i].connected) count++
        }
        return count
    }

    readonly property string connectedDeviceName: {
        for (let i = 0; i < pairedDevices.length; i++) {
            const d = pairedDevices[i]
            if (d && d.connected) {
                return d.name || d.deviceName || d.address || "Conectado"
            }
        }
        return ""
    }

    readonly property string statusLabel: {
        if (!available || !powered) return "Desactivado"
        if (connectedDeviceName !== "") return connectedDeviceName
        return "Activado"
    }

    readonly property string icon: {
        if (!available || !powered) return "󰂲"
        if (connectedCount > 0) return "󰂱"
        return "󰂯"
    }

    function togglePower() {
        if (!available) return
        adapter.enabled = !adapter.enabled
    }

    function toggleScan() {
        if (!available || !powered) return
        adapter.discovering = !adapter.discovering
    }

    function stopScan() {
        if (available && adapter.discovering) {
            adapter.discovering = false
        }
    }

    function connect(device) {
        if (!device) return
        device.connect()
    }

    function disconnect(device) {
        if (!device) return
        device.disconnect()
    }

    function pair(device) {
        if (!device) return
        device.pair()
    }

    function forget(device) {
        if (!device) return
        device.forget()
    }
}
