pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.services

Singleton {
    id: root

    // Brightness state
    property bool brightnessAvailable: false
    property int brightnessPercent: 100
    property string brightnessBackend: "none" // "brightnessctl", "ddcutil", "none"
    property bool _emitOsdOnNextRead: false

    // Hyprland monitor metadata enriched with refreshRate and availableModes
    property var monitorExtras: ({})
    readonly property var monitors: {
        const list = Hyprland.monitors ? Hyprland.monitors.values : []
        const out = []
        const seenNames = {}
        for (let i = 0; i < list.length; i++) {
            const m = list[i]
            if (!m) continue
            seenNames[m.name] = true
            const extra = monitorExtras[m.name] || {}
            const ipc = m.lastIpcObject || {}
            const w = m.width > 0 ? m.width : (extra.width || ipc.width || 0)
            const h = m.height > 0 ? m.height : (extra.height || ipc.height || 0)
            const hzRaw = extra.refreshRate || ipc.refreshRate || 60
            const sc = m.scale > 0 ? m.scale : (extra.scale || ipc.scale || 1.0)
            const bSupported = isMonitorBrightnessSupported(m.name)
            out.push({
                name: m.name,
                width: w,
                height: h,
                refreshRate: Math.round(hzRaw),
                rawRefreshRate: hzRaw,
                scale: sc,
                focused: !!m.focused,
                x: m.x !== undefined ? m.x : (extra.x || ipc.x || 0),
                y: m.y !== undefined ? m.y : (extra.y || ipc.y || 0),
                transform: extra.transform || ipc.transform || 0,
                availableModes: extra.availableModes || ipc.availableModes || [],
                brightness: bSupported ? brightnessPercent : 100,
                brightnessSupported: bSupported
            })
        }

        // Fallback if hyprctl monitors -j populated before Hyprland.monitors
        for (const name in monitorExtras) {
            if (seenNames[name]) continue
            const extra = monitorExtras[name]
            const bSupported = isMonitorBrightnessSupported(name)
            out.push({
                name: name,
                width: extra.width || 0,
                height: extra.height || 0,
                refreshRate: Math.round(extra.refreshRate || 60),
                rawRefreshRate: extra.refreshRate || 60,
                scale: extra.scale || 1.0,
                focused: !!extra.focused,
                x: extra.x || 0,
                y: extra.y || 0,
                transform: extra.transform || 0,
                availableModes: extra.availableModes || [],
                brightness: bSupported ? brightnessPercent : 100,
                brightnessSupported: bSupported
            })
        }
        return out
    }

    // Night Light (hyprsunset)
    property bool nightLightSupported: false
    property bool nightLightEnabled: false
    property int nightLightTemp: 4000

    readonly property string brightnessIcon: {
        if (brightnessPercent < 30) return "󰃞"
        if (brightnessPercent < 70) return "󰃟"
        return "󰃠"
    }

    signal osdTriggered(string label, string glyph, int percent)

    function isInternalMonitor(name) {
        const n = (name || "").toUpperCase()
        return n.indexOf("EDP") === 0 || n.indexOf("LVDS") === 0 || n.indexOf("DSI") === 0
    }

    function isMonitorBrightnessSupported(name) {
        if (!brightnessAvailable) return false
        if (brightnessBackend === "brightnessctl") {
            return SystemInfo.isLaptop && isInternalMonitor(name)
        }
        if (brightnessBackend === "ddcutil") {
            const n = (name || "").toUpperCase()
            return n.indexOf("DP") === 0 || n.indexOf("HDMI") === 0
        }
        return false
    }

    function refreshAll() {
        refreshMonitors()
        refreshBrightness(false)
    }

    function refreshMonitors() {
        Hyprland.refreshMonitors()
        if (!monitorJsonProc.running) {
            monitorJsonProc.running = true
        }
    }

    function _findMonitor(name) {
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i].name === name) return monitors[i]
        }
        return null
    }

    function _applyMonitorLua(name, modeStr, posStr, scaleVal) {
        const luaSpec = `hl.monitor({ output = "${name}", mode = "${modeStr}", position = "${posStr}", scale = ${scaleVal} })`
        monitorConfigProc.command = ["hyprctl", "eval", luaSpec]
        monitorConfigProc.running = true
    }

    function setMonitorScale(name, nextScale) {
        if (!name) return
        const m = _findMonitor(name)
        let modeStr = "preferred"
        let posStr = "auto"
        if (m && m.width > 0 && m.height > 0) {
            modeStr = m.width + "x" + m.height + "@" + Math.round(m.rawRefreshRate || m.refreshRate || 60)
            posStr = m.x + "x" + m.y
        }
        _applyMonitorLua(name, modeStr, posStr, nextScale)
    }

    function setMonitorMode(name, rawMode) {
        if (!name || !rawMode) return
        const m = _findMonitor(name)
        const modeClean = String(rawMode).replace(/Hz$/i, "")
        const posStr = m ? (m.x + "x" + m.y) : "auto"
        const scaleVal = m ? m.scale : 1.0
        _applyMonitorLua(name, modeClean, posStr, scaleVal)
    }

    function refreshBrightness(showOsd) {
        _emitOsdOnNextRead = !!showOsd
        if (SystemInfo.isLaptop) {
            if (!readBrightnessProc.running) {
                readBrightnessProc.running = true
            }
        } else if (brightnessBackend === "ddcutil") {
            if (!readDdcProc.running) {
                readDdcProc.running = true
            }
        } else {
            brightnessAvailable = false
            _emitOsdOnNextRead = false
        }
    }

    function setBrightness(pct) {
        if (!brightnessAvailable) return
        const clamped = Math.max(5, Math.min(100, Math.round(pct)))
        brightnessPercent = clamped
        if (brightnessBackend === "brightnessctl") {
            setBrightnessProc.command = ["brightnessctl", "-e4", "-n2", "set", clamped + "%"]
            setBrightnessProc.running = true
        } else if (brightnessBackend === "ddcutil") {
            setBrightnessProc.command = ["ddcutil", "setvcp", "10", String(clamped)]
            setBrightnessProc.running = true
        }
    }

    function setMonitorBrightness(name, pct) {
        if (!isMonitorBrightnessSupported(name)) return
        setBrightness(pct)
    }

    function stepBrightness(deltaPercent) {
        if (!brightnessAvailable) return
        setBrightness(brightnessPercent + deltaPercent)
    }

    function toggleNightLight() {
        if (!nightLightSupported) return
        if (nightLightEnabled) {
            nightLightEnabled = false
            nightLightProc.command = [
                "sh", "-c",
                "(hyprctl hyprsunset identity >/dev/null 2>&1 || pkill -x hyprsunset >/dev/null 2>&1) || true"
            ]
            nightLightProc.running = true
        } else {
            nightLightEnabled = true
            _applyNightLightProc()
        }
    }

    function setNightLightTemp(kelvin, autoEnable) {
        const clamped = Math.max(2500, Math.min(6500, Math.round(kelvin / 50) * 50))
        nightLightTemp = clamped
        if (autoEnable && nightLightSupported && !nightLightEnabled) {
            nightLightEnabled = true
        }
        if (nightLightSupported && nightLightEnabled) {
            _applyNightLightProc()
        }
    }

    function _applyNightLightProc() {
        nightLightProc.command = [
            "sh", "-c",
            `if pgrep -x hyprsunset >/dev/null 2>&1; then hyprctl hyprsunset temperature ${root.nightLightTemp} >/dev/null 2>&1 || true; else nohup hyprsunset -t ${root.nightLightTemp} >/dev/null 2>&1 & fi`
        ]
        nightLightProc.running = true
    }

    Component.onCompleted: {
        probeProc.running = true
        refreshMonitors()
        if (SystemInfo.isLaptop) {
            refreshBrightness(false)
        }
    }

    property Connections _sysConn: Connections {
        target: SystemInfo
        function onIsLaptopChanged() {
            if (SystemInfo.isLaptop) {
                root.refreshBrightness(false)
            }
        }
    }

    property Connections _hyprConn: Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!event) return
            const n = event.name
            if (n === "monitoradded" || n === "monitoraddedv2"
                    || n === "monitorremoved" || n === "monitorremovedv2"
                    || n === "configreloaded") {
                Qt.callLater(root.refreshMonitors)
            }
        }
    }

    property Process _probeProc: Process {
        id: probeProc
        command: [
            "sh", "-c",
            "echo \"brightnessctl:$(command -v brightnessctl >/dev/null 2>&1 && echo 1 || echo 0)\"; " +
            "echo \"ddcutil:$(command -v ddcutil >/dev/null 2>&1 && echo 1 || echo 0)\"; " +
            "echo \"hyprsunset:$(command -v hyprsunset >/dev/null 2>&1 && echo 1 || echo 0)\"; " +
            "echo \"hyprsunset_running:$(pgrep -x hyprsunset >/dev/null 2>&1 && echo 1 || echo 0)\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                let hasBctl = false
                let hasDdc = false
                for (let i = 0; i < lines.length; i++) {
                    const kv = lines[i].split(":")
                    if (kv.length !== 2) continue
                    if (kv[0] === "brightnessctl") hasBctl = (kv[1] === "1")
                    if (kv[0] === "ddcutil") hasDdc = (kv[1] === "1")
                    if (kv[0] === "hyprsunset") root.nightLightSupported = (kv[1] === "1")
                    if (kv[0] === "hyprsunset_running") root.nightLightEnabled = (kv[1] === "1")
                }

                if (SystemInfo.isLaptop && hasBctl) {
                    root.brightnessBackend = "brightnessctl"
                    root.refreshBrightness(false)
                } else if (!SystemInfo.isLaptop && hasDdc) {
                    root.brightnessBackend = "ddcutil"
                    root.refreshBrightness(false)
                } else {
                    root.brightnessBackend = "none"
                    root.brightnessAvailable = false
                }
            }
        }
    }

    property Process _monitorJsonProc: Process {
        id: monitorJsonProc
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text)
                    const map = {}
                    for (let i = 0; i < arr.length; i++) {
                        const m = arr[i]
                        map[m.name] = {
                            width: m.width,
                            height: m.height,
                            x: m.x,
                            y: m.y,
                            scale: m.scale,
                            focused: !!m.focused,
                            refreshRate: m.refreshRate,
                            transform: m.transform,
                            availableModes: m.availableModes || []
                        }
                    }
                    root.monitorExtras = map
                } catch (e) {
                    // Ignore malformed JSON on startup
                }
            }
        }
    }

    property Process _readBrightnessProc: Process {
        id: readBrightnessProc
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim().split("\n")[0] || ""
                const parts = line.split(",")
                if (parts.length >= 4) {
                    const parsed = parseInt(parts[3])
                    if (!isNaN(parsed)) {
                        root.brightnessBackend = "brightnessctl"
                        root.brightnessAvailable = true
                        root.brightnessPercent = parsed
                        if (root._emitOsdOnNextRead) {
                            root._emitOsdOnNextRead = false
                            root.osdTriggered("Brillo", root.brightnessIcon, parsed)
                        }
                        return
                    }
                }
                root.brightnessAvailable = false
                root._emitOsdOnNextRead = false
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.brightnessAvailable = false
                root._emitOsdOnNextRead = false
            }
        }
    }

    property Process _readDdcProc: Process {
        id: readDdcProc
        command: ["ddcutil", "getvcp", "10", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Example: VCP 10 C 65 100
                const parts = text.trim().split(/\s+/)
                if (parts.length >= 5) {
                    const val = parseInt(parts[3])
                    const max = parseInt(parts[4]) || 100
                    if (!isNaN(val)) {
                        const pct = Math.round((val / max) * 100)
                        root.brightnessAvailable = true
                        root.brightnessPercent = pct
                        if (root._emitOsdOnNextRead) {
                            root._emitOsdOnNextRead = false
                            root.osdTriggered("Brillo", root.brightnessIcon, pct)
                        }
                        return
                    }
                }
                root.brightnessAvailable = false
                root._emitOsdOnNextRead = false
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.brightnessAvailable = false
                root._emitOsdOnNextRead = false
            }
        }
    }

    property Process _setBrightnessProc: Process {
        id: setBrightnessProc
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root.refreshBrightness(true)
            }
        }
    }

    property Process _nightLightProc: Process {
        id: nightLightProc
    }

    property Process _monitorConfigProc: Process {
        id: monitorConfigProc
        onExited: (exitCode) => {
            if (exitCode === 0) {
                Qt.callLater(root.refreshMonitors)
            }
        }
    }

    property IpcHandler _ipc: IpcHandler {
        target: "brightness"
        function refresh(): void {
            root.refreshBrightness(true)
        }
    }
}
