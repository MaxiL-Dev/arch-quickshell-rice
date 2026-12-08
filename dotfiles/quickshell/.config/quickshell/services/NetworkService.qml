pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.core as Core

Singleton {
    id: root

    property bool available: true
    property bool hasWifiDevice: false
    property bool wifiEnabled: false
    property bool connected: false
    property bool isWired: false
    property bool isWifi: false
    readonly property bool ethernetConnected: isWired
    property string ethernetInterface: ""
    property string connectedSsid: ""
    property string connectedSecurity: ""
    property string wiredName: ""
    property int signalStrength: 0
    readonly property int connectedSignal: signalStrength
    property var networks: []
    property var availableNetworks: []
    property var savedSsids: ({})
    property bool scanning: false
    property string connectingSsid: ""
    property string authRequiredSsid: ""
    property string lastError: ""
    property string _pendingSsid: ""

    readonly property string activeName: {
        if (isWifi && connectedSsid !== "") return connectedSsid
        if (isWired && wiredName !== "") return wiredName
        if (!hasWifiDevice && !connected) return Core.I18n.tr("Sin red", "No network")
        return hasWifiDevice && !wifiEnabled ? Core.I18n.tr("Wi-Fi apagado", "Wi-Fi off") : Core.I18n.tr("Desconectado", "Disconnected")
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

    function isSaved(ssid) {
        return !!savedSsids[ssid]
    }

    function formatSecurity(sec) {
        const s = (sec || "").trim()
        if (s === "" || s === "--") return Core.I18n.tr("Abierta", "Open")
        if (s.indexOf("WPA3") !== -1) return "WPA3"
        if (s.indexOf("WPA2") !== -1) return "WPA2"
        if (s.indexOf("WPA1") !== -1 || s.indexOf("WPA") !== -1) return "WPA"
        if (s.indexOf("WEP") !== -1) return "WEP"
        return s
    }

    function refresh() {
        if (!available) return
        if (!statusProc.running) statusProc.running = true
        if (!devProc.running) devProc.running = true
        if (!savedProc.running) savedProc.running = true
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
        rescanProc.running = true
    }

    function refreshWifiList() {
        if (!available || !hasWifiDevice || !wifiEnabled) {
            networks = []
            availableNetworks = []
            return
        }
        wifiListProc.command = ["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        wifiListProc.running = true
    }

    function connect(ssid, password) {
        if (!available || !ssid) return
        lastError = ""
        authRequiredSsid = ""
        connectingSsid = ssid
        _pendingSsid = ssid
        if (password && password.length > 0) {
            actionProc.command = ["nmcli", "device", "wifi", "connect", ssid, "password", password]
        } else {
            actionProc.command = ["nmcli", "device", "wifi", "connect", ssid]
        }
        actionProc.running = true
    }

    function disconnect() {
        if (!available || !hasWifiDevice || connectedSsid === "") return
        lastError = ""
        authRequiredSsid = ""
        _pendingSsid = ""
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
                let activeWiredIface = ""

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
                        activeWiredIface = dev
                    }
                }

                root.hasWifiDevice = foundWifi
                if (activeWifiSsid !== "") {
                    root.connected = true
                    root.isWifi = true
                    root.isWired = false
                    root.ethernetInterface = ""
                    root.connectedSsid = activeWifiSsid
                    root.wiredName = ""
                } else if (activeWired !== "") {
                    root.connected = true
                    root.isWifi = false
                    root.isWired = true
                    root.ethernetInterface = activeWiredIface
                    root.connectedSsid = ""
                    root.connectedSecurity = ""
                    root.wiredName = activeWired
                    root.signalStrength = 0
                } else {
                    root.connected = false
                    root.isWifi = false
                    root.isWired = false
                    root.ethernetInterface = ""
                    root.connectedSsid = ""
                    root.connectedSecurity = ""
                    root.wiredName = ""
                    root.signalStrength = 0
                }

                if (foundWifi && root.wifiEnabled) {
                    root.refreshWifiList()
                } else {
                    root.networks = []
                    root.availableNetworks = []
                }
            }
        }
    }

    property Process _rescanProc: Process {
        id: rescanProc
        command: ["nmcli", "dev", "wifi", "rescan"]
        onExited: (exitCode) => {
            root.refreshWifiList()
        }
    }

    property Process _wifiListProc: Process {
        id: wifiListProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const seen = {}
                const list = []
                const avail = []
                let activeSignal = 0
                let activeSecurity = ""

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (!line) continue
                    const cols = root._splitEscapedNmcli(line)
                    if (cols.length < 4) continue
                    const activeCol = cols[0].trim().toLowerCase()
                    const inUse = (activeCol === "yes" || activeCol === "*")
                    const ssid = cols[1].trim()
                    const sig = parseInt(cols[2]) || 0
                    const sec = cols[3].trim()
                    if (ssid === "") continue

                    if (inUse) {
                        activeSignal = sig
                        activeSecurity = sec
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

                for (let i = 0; i < list.length; i++) {
                    const item = list[i]
                    if (item.active || (root.isWifi && root.connectedSsid !== "" && item.ssid === root.connectedSsid)) {
                        continue
                    }
                    avail.push(item)
                }

                root.networks = list
                root.availableNetworks = avail
                if (root.isWifi) {
                    root.signalStrength = activeSignal
                    root.connectedSecurity = root.formatSecurity(activeSecurity)
                }
                root.scanning = false
            }
        }
        onExited: (exitCode) => {
            root.scanning = false
        }
    }

    property Process _savedProc: Process {
        id: savedProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const map = {}
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    const cols = root._splitEscapedNmcli(line)
                    if (cols.length < 2) continue
                    const name = cols[0].trim()
                    const type = cols[1].trim()
                    if (type === "802-11-wireless" && name !== "") {
                        map[name] = true
                    }
                }
                root.savedSsids = map
            }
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
            const target = root._pendingSsid
            root._pendingSsid = ""
            root.connectingSsid = ""
            if (exitCode !== 0 && target !== "") {
                const errLower = (root.lastError || "").toLowerCase()
                if (errLower.indexOf("secret") !== -1
                        || errLower.indexOf("password") !== -1
                        || errLower.indexOf("key") !== -1
                        || errLower.indexOf("security") !== -1
                        || errLower.indexOf("auth") !== -1) {
                    root.authRequiredSsid = target
                }
            }
            root.refresh()
        }
    }
}
