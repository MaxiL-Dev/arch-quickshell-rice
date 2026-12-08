pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import QtQuick
import qs.core as Core

Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool powered: available ? adapter.enabled : false
    readonly property bool discovering: available ? adapter.discovering : false
    readonly property bool scanning: discovering

    readonly property var allDevices: Bluetooth.devices ? Bluetooth.devices.values : []

    property string _pendingBusyMac: ""
    property string _pendingPairConnectMac: ""

    function _isMacLikeName(name, mac) {
        const n = (name || "").trim()
        if (n === "") return true
        const m = (mac || "").trim()
        if (m !== "" && n.toUpperCase() === m.toUpperCase()) return true
        return /^[0-9A-Fa-f]{2}([:-][0-9A-Fa-f]{2}){5}$/.test(n)
    }

    function iconTypeForDevice(device) {
        if (!device) return "bluetooth"
        const rawIcon = (device.icon || "").toLowerCase()
        const rawName = (device.name || device.deviceName || "").toLowerCase()

        if (rawIcon.indexOf("headset") !== -1 || rawIcon.indexOf("headphone") !== -1) return "headphones"
        if (rawIcon.indexOf("speaker") !== -1 || rawIcon.indexOf("audio-card") !== -1 || rawIcon.indexOf("hifi") !== -1) return "speaker"
        if (rawIcon.indexOf("keyboard") !== -1) return "keyboard"
        if (rawIcon.indexOf("mouse") !== -1 || rawIcon.indexOf("tablet") !== -1) return "mouse"
        if (rawIcon.indexOf("gaming") !== -1 || rawIcon.indexOf("joystick") !== -1) return "gamepad"
        if (rawIcon.indexOf("phone") !== -1 || rawIcon.indexOf("modem") !== -1) return "phone"

        if (rawName.indexOf("airpods") !== -1 || rawName.indexOf("buds") !== -1 || rawName.indexOf("headphone") !== -1) return "headphones"
        if (rawName.indexOf("speaker") !== -1 || rawName.indexOf("soundbar") !== -1 || rawName.indexOf("jbl") !== -1) return "speaker"
        if (rawName.indexOf("keyboard") !== -1 || rawName.indexOf("keychron") !== -1) return "keyboard"
        if (rawName.indexOf("mouse") !== -1 || rawName.indexOf("mx master") !== -1) return "mouse"
        if (rawName.indexOf("controller") !== -1 || rawName.indexOf("gamepad") !== -1 || rawName.indexOf("xbox") !== -1 || rawName.indexOf("dualsense") !== -1) return "gamepad"
        if (rawName.indexOf("iphone") !== -1 || rawName.indexOf("pixel") !== -1 || rawName.indexOf("galaxy") !== -1) return "phone"

        return "bluetooth"
    }

    function glyphForType(iconType) {
        switch (iconType) {
        case "headphones": return "󰋋"
        case "speaker": return "󰓃"
        case "keyboard": return "󰌌"
        case "mouse": return "󰍽"
        case "gamepad": return "󰊗"
        case "phone": return "󰄜"
        default: return "󰂯"
        }
    }

    function _findDevice(macOrDevice) {
        if (!macOrDevice) return null
        if (typeof macOrDevice === "object") return macOrDevice
        const target = String(macOrDevice).toUpperCase()
        for (let i = 0; i < allDevices.length; i++) {
            const d = allDevices[i]
            if (d && (d.address || "").toUpperCase() === target) {
                return d
            }
        }
        return null
    }

    readonly property string busyMac: {
        for (let i = 0; i < allDevices.length; i++) {
            const d = allDevices[i]
            if (!d) continue
            if (d.pairing
                    || d.state === BluetoothDeviceState.Connecting
                    || d.state === BluetoothDeviceState.Disconnecting) {
                return d.address || ""
            }
        }
        return _pendingBusyMac
    }

    readonly property var pairedDevices: {
        const out = []
        for (let i = 0; i < allDevices.length; i++) {
            const d = allDevices[i]
            if (!d || (!d.paired && !d.bonded)) continue
            const mac = d.address || ""
            const label = d.name || d.deviceName || mac || Core.I18n.tr("Dispositivo", "Device")
            out.push({
                mac: mac,
                name: label,
                iconType: iconTypeForDevice(d),
                connected: !!d.connected,
                connecting: d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting,
                battery: d.batteryAvailable ? Math.round(d.battery * 100) : -1,
                device: d
            })
        }
        out.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            return a.name.localeCompare(b.name)
        })
        return out
    }

    readonly property var nearbyDevices: {
        const named = []
        const macOnly = []
        const seen = {}
        for (let i = 0; i < allDevices.length; i++) {
            const d = allDevices[i]
            if (!d || d.paired || d.bonded) continue
            const mac = d.address || ""
            if (mac === "" || seen[mac]) continue
            seen[mac] = true

            const rawName = d.name || d.deviceName || ""
            const macLike = _isMacLikeName(rawName, mac)
            const entry = {
                mac: mac,
                name: rawName !== "" ? rawName : mac,
                iconType: iconTypeForDevice(d),
                pairing: !!d.pairing,
                device: d
            }
            if (!macLike) {
                named.push(entry)
            } else {
                macOnly.push(entry)
            }
        }
        named.sort((a, b) => a.name.localeCompare(b.name))
        if (named.length > 0) return named
        return macOnly.slice(0, 6)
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
            if (pairedDevices[i].connected) {
                return pairedDevices[i].name
            }
        }
        return ""
    }

    readonly property string statusLabel: {
        if (!available || !powered) return Core.I18n.tr("Desactivado", "Off")
        if (connectedDeviceName !== "") return connectedDeviceName
        return Core.I18n.tr("Activado", "On")
    }

    readonly property string icon: {
        if (!available || !powered) return "󰂲"
        if (connectedCount > 0) return "󰂱"
        return "󰂯"
    }

    onAllDevicesChanged: _checkPendingPair()
    onPairedDevicesChanged: _checkPendingPair()

    function _checkPendingPair() {
        if (_pendingPairConnectMac === "") return
        const d = _findDevice(_pendingPairConnectMac)
        if (!d) return
        if (d.paired || d.bonded) {
            _pendingPairConnectMac = ""
            d.trusted = true
            d.connect()
        }
    }

    Timer {
        id: busyResetTimer
        interval: 12000
        repeat: false
        onTriggered: {
            root._pendingBusyMac = ""
            root._pendingPairConnectMac = ""
        }
    }

    function _markBusy(mac) {
        _pendingBusyMac = mac || ""
        if (_pendingBusyMac !== "") {
            busyResetTimer.restart()
        }
    }

    function togglePower() {
        if (!available) return
        const next = !adapter.enabled
        if (!next && adapter.discovering) {
            adapter.discovering = false
        }
        adapter.enabled = next
    }

    function startScan() {
        if (!available || !powered) return
        if (!adapter.discovering) {
            adapter.discovering = true
        }
    }

    function stopScan() {
        if (available && adapter.discovering) {
            adapter.discovering = false
        }
    }

    function toggleScan() {
        if (!available || !powered) return
        adapter.discovering = !adapter.discovering
    }

    function connect(macOrDevice) {
        const d = _findDevice(macOrDevice)
        if (!d) return
        _markBusy(d.address)
        d.trusted = true
        d.connect()
    }

    function disconnect(macOrDevice) {
        const d = _findDevice(macOrDevice)
        if (!d) return
        _markBusy(d.address)
        d.disconnect()
    }

    function pairAndConnect(macOrDevice) {
        const d = _findDevice(macOrDevice)
        if (!d) return
        const mac = d.address || ""
        _markBusy(mac)
        d.trusted = true
        if (d.paired || d.bonded) {
            d.connect()
        } else {
            _pendingPairConnectMac = mac
            d.pair()
        }
    }

    function pair(macOrDevice) {
        pairAndConnect(macOrDevice)
    }

    function forget(macOrDevice) {
        const d = _findDevice(macOrDevice)
        if (!d) return
        d.forget()
    }
}
