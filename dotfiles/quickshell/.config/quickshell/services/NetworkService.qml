pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool available: true
    property bool hasWifiDevice: false
    property bool wifiEnabled: false
    property bool connected: false
    property bool isWired: false
    property bool isWifi: false
    property string connectedSsid: ""
    property string wiredName: ""
    property int signalStrength: 0
    property var networks: []
    property bool scanning: false
    property string connectingSsid: ""
    property string lastError: ""

    readonly property string activeName: {
        if (isWifi && connectedSsid !== "") return connectedSsid
        if (isWired && wiredName !== "") return wiredName
        if (!hasWifiDevice && !connected) return "Sin red"
        return hasWifiDevice && !wifiEnabled ? "Wi-Fi apagado" : "Desconectado"
    }

    readonly property string icon: {
        if (!connected) return hasWifiDevice && !wifiEnabled ? "󰤭" : "󰖪"
        if (isWired) return "󰈀"
        if (signalStrength >= 75) return "󰤨"
        if (signalStrength >= 50) return "󰤥"
        if (signalStrength >= 25) return "󰤢"
        return "󰤟"
    }

    readonly property int wifiBars: {
        if (!connected) return -1
        if (isWired) return 3
        if (signalStrength >= 70) return 3
        if (signalStrength >= 40) return 2
        if (signalStrength >= 15) return 1
        return 0
    }

    function _splitEscapedNmcli(line) {
        const fields = []
        let cur = ""
        let escaped = false
        for (let i = 0; i < line.length; i++) {
            const ch = line[i]
            if (escaped) {
                cur += ch
                escaped = false
            } else if (ch === "\\") {
                escaped = true
            } else if (ch === ":") {
                fields.push(cur)
                cur = ""
            } else {
                cur += ch
            }
        }
        fields.push(cur)
        return fields
    }

    function refresh() {
        if (!available) return
        if (!statusProc.running) statusProc.running = true
        if (!devProc.running) devProc.running = true
    }

    function toggleWifi() {
        if (!available || !hasWifiDevice) return
        const next = wifiEnabled ? "off" : "on"
        actionProc.command = ["nmcli", "radio", "wifi", next]
        actionProc.running = true
    }

    function scan() {
        if (!available || !hasWifiDevice || !wifiEnabled || scanning) return
        scanning = true
        wifiListProc.command = ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "yes"]
        wifiListProc.running = true
    }

    function refreshWifiList() {
        if (!available || !hasWifiDevice || !wifiEnabled) {
            networks = []
            return
        }
        wifiListProc.command = ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "no"]
        wifiListProc.running = true
    }

    function connect(ssid, password) {
        if (!available || !ssid) return
        lastError = ""
        connectingSsid = ssid
        if (password && password.length > 0) {
            actionProc.command = ["nmcli", "device", "wifi", "connect", ssid, "password", password]
        } else {
            actionProc.command = ["nmcli", "device", "wifi", "connect", ssid]
        }
        actionProc.running = true
    }

    function disconnect() {
        if (!available || !hasWifiDevice) return
        actionProc.command = ["nmcli", "connection", "down", connectedSsid]
        actionProc.running = true
    }

    Component.onCompleted: refresh()

    property Timer _pollTimer: Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    property Process _statusProc: Process {
        id: statusProc
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim().toLowerCase()
                root.wifiEnabled = (out === "enabled")
            }
        }
        onExited: (exitCode) => {
            if (exitCode === 127) {
                root.available = false
            }
        }
    }

    property Process _devProc: Process {
        id: devProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                let foundWifi = false
                let activeWifiSsid = ""
                let activeWired = ""

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    const cols = root._splitEscapedNmcli(line)
                    if (cols.length < 4) continue
                    const dev = cols[0]
                    const type = cols[1]
                    const state = cols[2]
                    const conn = cols[3]

                    if (type === "wifi") {
                        foundWifi = true
                        if (state === "connected" && activeWifiSsid === "") {
                            activeWifiSsid = conn || dev
                        }
                    } else if (type === "ethernet" && state === "connected" && activeWired === "") {
                        activeWired = conn || dev
                    }
                }

                root.hasWifiDevice = foundWifi
                if (activeWifiSsid !== "") {
                    root.connected = true
                    root.isWifi = true
                    root.isWired = false
                    root.connectedSsid = activeWifiSsid
                    root.wiredName = ""
                } else if (activeWired !== "") {
                    root.connected = true
                    root.isWifi = false
                    root.isWired = true
                    root.connectedSsid = ""
                    root.wiredName = activeWired
                    root.signalStrength = 0
                } else {
                    root.connected = false
                    root.isWifi = false
                    root.isWired = false
                    root.connectedSsid = ""
                    root.wiredName = ""
                    root.signalStrength = 0
                }

                if (foundWifi && root.wifiEnabled) {
                    root.refreshWifiList()
                } else {
                    root.networks = []
                }
            }
        }
    }

    property Process _wifiListProc: Process {
        id: wifiListProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const seen = {}
                const list = []
                let activeSignal = 0

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (!line) continue
                    const cols = root._splitEscapedNmcli(line)
                    if (cols.length < 4) continue
                    const inUse = cols[0].trim() === "*"
                    const ssid = cols[1].trim()
                    const sig = parseInt(cols[2]) || 0
                    const sec = cols[3].trim()
                    if (ssid === "") continue

                    if (inUse) {
                        activeSignal = sig
                    }

                    if (!seen[ssid] || sig > seen[ssid].signal || inUse) {
                        seen[ssid] = {
                            ssid: ssid,
                            signal: sig,
                            security: sec,
                            active: inUse
                        }
                    }
                }

                for (const key in seen) {
                    list.push(seen[key])
                }

                list.sort((a, b) => {
                    if (a.active !== b.active) return a.active ? -1 : 1
                    return b.signal - a.signal
                })

                root.networks = list
                if (root.isWifi) {
                    root.signalStrength = activeSignal
                }
                root.scanning = false
            }
        }
        onExited: (exitCode) => {
            root.scanning = false
        }
    }

    property Process _actionProc: Process {
        id: actionProc
        stderr: StdioCollector {
            onStreamFinished: {
                const err = text.trim()
                if (err !== "") root.lastError = err
            }
        }
        onExited: (exitCode) => {
            root.connectingSsid = ""
            root.refresh()
        }
    }
}
