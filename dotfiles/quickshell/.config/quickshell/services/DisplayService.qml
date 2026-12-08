pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.core as Core

Singleton {
    id: root

    // Brightness state (reactive per-monitor maps + revision counter so monitors[] never churns Repeater delegates)
    property int _brightnessRev: 0
    property bool _hasBrightnessctl: false
    property bool _backlightDevicePresent: false
    property int _backlightPercent: 100
    property bool _hasDdcutil: false
    property bool _ddcDetectDone: false
    property var _ddcMonitors: ({}) // { [monName]: { bus, display, brightness, supported } }
    property int _gammaPercent: 100
    property bool _stateLoaded: false
    property bool _stateRestored: false
    property bool _probeDone: false

    // Pending write coalescing
    property int _pendingBacklightPct: -1
    property var _pendingDdcWrites: ({}) // { [monName]: pct }
    property var _ddcReadQueue: []
    property var _ddcActiveRead: null
    property var _ddcActiveWrite: null
    property bool _emitOsdOnNextRead: false

    readonly property string statePath: (Quickshell.env("HOME") || "") + "/.cache/quickshell/display-state.json"

    // Hyprland monitor metadata enriched with refreshRate and availableModes (topology-only, no brightness churn)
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
            const w = extra.width > 0 ? extra.width : (m.width > 0 ? m.width : (ipc.width || 0))
            const h = extra.height > 0 ? extra.height : (m.height > 0 ? m.height : (ipc.height || 0))
            const hzRaw = extra.refreshRate || ipc.refreshRate || 60
            const sc = m.scale > 0 ? m.scale : (extra.scale || ipc.scale || 1.0)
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
                transform: extra.transform !== undefined ? extra.transform : (ipc.transform || 0),
                availableModes: extra.availableModes || ipc.availableModes || []
            })
        }

        // Fallback if hyprctl monitors -j populated before Hyprland.monitors
        for (const name in monitorExtras) {
            if (seenNames[name]) continue
            const extra = monitorExtras[name]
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
                availableModes: extra.availableModes || []
            })
        }
        return out
    }

    readonly property string activeMonitorName: {
        const focused = Hyprland.focusedMonitor
        if (focused && focused.name) return focused.name
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i].focused) return monitors[i].name
        }
        return monitors.length > 0 ? monitors[0].name : ""
    }

    // Night Light (hyprsunset, 2500..6000 K, default 4000 K) + automatic software filter when DRM lacks CTM (e.g. vmwgfx)
    property bool _hasHyprsunset: false
    property bool _ctmUnsupported: false
    property bool nightLightAvailable: _hasHyprsunset || _ctmUnsupported
    readonly property alias nightLightSupported: root.nightLightAvailable
    property bool nightLightEnabled: false
    property int nightLightTemp: 4000
    readonly property bool softwareFilterActive: _ctmUnsupported
    readonly property real softwareWarmth: (softwareFilterActive && nightLightEnabled)
        ? Math.max(0.0, Math.min(1.0, (6000 - nightLightTemp) / 3500.0))
        : 0.0

    readonly property bool brightnessAvailable: isMonitorBrightnessSupported(activeMonitorName)
    readonly property string brightnessBackend: backendFor(activeMonitorName)
    readonly property int brightnessPercent: brightnessFor(activeMonitorName)
    readonly property string brightnessIcon: brightnessIconFor(brightnessPercent)

    signal osdTriggered(string label, string glyph, int percent)

    function isInternalMonitor(name) {
        const n = (name || "").toUpperCase()
        return n.indexOf("EDP") === 0 || n.indexOf("LVDS") === 0 || n.indexOf("DSI") === 0
    }

    function backendFor(name) {
        const _rev = _brightnessRev // reactive dependency
        if (!name) return "none"
        if (isInternalMonitor(name) && _hasBrightnessctl && _backlightDevicePresent) {
            return "brightnessctl"
        }
        const ddc = _ddcMonitors[name]
        if (ddc && ddc.supported) {
            return "ddcutil"
        }
        if (_hasHyprsunset || _ctmUnsupported) {
            return "gamma"
        }
        return "none"
    }

    function backendLabelFor(name) {
        switch (backendFor(name)) {
        case "brightnessctl": return "Panel"
        case "ddcutil": return "DDC/CI"
        case "gamma": return "Gamma"
        default: return ""
        }
    }

    function minBrightnessFor(name) {
        return backendFor(name) === "gamma" ? 20 : 5
    }

    function brightnessFor(name) {
        const _rev = _brightnessRev // reactive dependency
        const b = backendFor(name)
        if (b === "brightnessctl") {
            return _backlightPercent
        }
        if (b === "ddcutil") {
            const ddc = _ddcMonitors[name]
            return ddc ? ddc.brightness : 100
        }
        if (b === "gamma") {
            return _gammaPercent
        }
        return 100
    }

    function isMonitorBrightnessSupported(name) {
        return backendFor(name) !== "none"
    }

    function brightnessIconFor(pct) {
        if (pct < 30) return "󰃞"
        if (pct < 70) return "󰃟"
        return "󰃠"
    }

    function softwareDimAlphaFor(name) {
        if (!softwareFilterActive || backendFor(name) !== "gamma") return 0.0
        const pct = brightnessFor(name)
        if (pct >= 100) return 0.0
        return Math.max(0.0, Math.min(0.68, ((100 - pct) / 80.0) * 0.68))
    }

    function refreshAll(showOsd) {
        refreshMonitors()
        refreshProbe(!!showOsd)
    }

    function refreshProbe(showOsd) {
        _emitOsdOnNextRead = !!showOsd
        if (!probeProc.running) {
            probeProc.running = true
        } else {
            refreshBrightness(!!showOsd)
        }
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

    function _applyMonitorLua(name, modeStr, posStr, scaleVal, transformVal) {
        let luaSpec = `hl.monitor({ output = "${name}", mode = "${modeStr}", position = "${posStr}", scale = ${scaleVal}`
        if (transformVal && transformVal > 0) {
            luaSpec += `, transform = ${transformVal}`
        }
        luaSpec += " })"
        monitorConfigProc.command = ["hyprctl", "eval", luaSpec]
        monitorConfigProc.running = true
    }

    function setMonitorScale(name, nextScale) {
        if (!name) return
        const m = _findMonitor(name)
        let modeStr = "preferred"
        let posStr = "auto"
        let tr = 0
        if (m && m.width > 0 && m.height > 0) {
            modeStr = m.width + "x" + m.height + "@" + Math.round(m.rawRefreshRate || m.refreshRate || 60)
            posStr = m.x + "x" + m.y
            tr = m.transform || 0
        }
        _applyMonitorLua(name, modeStr, posStr, nextScale, tr)
    }

    function setMonitorMode(name, rawMode) {
        if (!name || !rawMode) return
        const m = _findMonitor(name)
        const modeClean = String(rawMode).replace(/Hz$/i, "")
        const posStr = m ? (m.x + "x" + m.y) : "auto"
        const scaleVal = m ? m.scale : 1.0
        const tr = m ? (m.transform || 0) : 0
        _applyMonitorLua(name, modeClean, posStr, scaleVal, tr)
    }

    function refreshBrightness(showOsd) {
        _emitOsdOnNextRead = !!showOsd
        if (_hasBrightnessctl && _backlightDevicePresent) {
            if (!readBrightnessProc.running) {
                readBrightnessProc.running = true
            }
        }
        if (_hasDdcutil) {
            if (!_ddcDetectDone) {
                if (!ddcDetectProc.running) {
                    ddcDetectProc.running = true
                }
            } else {
                _queueAllDdcReads()
            }
        }
        if (showOsd && backendFor(activeMonitorName) === "gamma") {
            _emitOsdOnNextRead = false
            osdTriggered(Core.I18n.tr("Brillo", "Brightness"), brightnessIcon, brightnessPercent)
        }
    }

    function _queueAllDdcReads() {
        const items = []
        for (const name in _ddcMonitors) {
            const entry = _ddcMonitors[name]
            if (entry && entry.bus) {
                items.push({ name: name, bus: entry.bus, display: entry.display })
            }
        }
        _ddcReadQueue = items
        _pumpDdcReadQueue()
    }

    function _pumpDdcReadQueue() {
        if (readDdcProc.running || _ddcReadQueue.length === 0) return
        const next = _ddcReadQueue.shift()
        _ddcActiveRead = next
        readDdcProc.command = ["ddcutil", "getvcp", "10", "--bus", String(next.bus), "--brief"]
        readDdcProc.running = true
    }

    function _pumpDdcWriteQueue() {
        if (setDdcProc.running) return
        for (const monName in _pendingDdcWrites) {
            const val = _pendingDdcWrites[monName]
            delete _pendingDdcWrites[monName]
            const entry = _ddcMonitors[monName]
            if (!entry || !entry.bus) continue
            _ddcActiveWrite = { name: monName, val: val }
            setDdcProc.command = ["ddcutil", "setvcp", "10", String(val), "--bus", String(entry.bus)]
            setDdcProc.running = true
            return
        }
    }

    function _flushBacklightWrite() {
        if (setBrightnessProc.running || _pendingBacklightPct < 0) return
        const pct = _pendingBacklightPct
        _pendingBacklightPct = -1
        setBrightnessProc.command = ["brightnessctl", "-c", "backlight", "-e4", "-n2", "set", pct + "%"]
        setBrightnessProc.running = true
    }

    function _saveState() {
        stateAdapter.nightLightEnabled = root.nightLightEnabled
        stateAdapter.nightLightTemp = root.nightLightTemp
        stateAdapter.gammaPercent = root._gammaPercent
        saveStateTimer.restart()
    }

    function _ensureHyprsunsetPrefix() {
        return "if ! pgrep -x hyprsunset >/dev/null 2>&1; then nohup hyprsunset >/dev/null 2>&1 </dev/null & for _i in 1 2 3 4 5 6; do sleep 0.05; pgrep -x hyprsunset >/dev/null 2>&1 && break; done; fi"
    }

    function _applyGammaNow() {
        if (!_hasHyprsunset || _ctmUnsupported) return
        const pct = Math.max(20, Math.min(100, _gammaPercent))
        gammaProc.command = [
            "sh", "-c",
            `${_ensureHyprsunsetPrefix()}; hyprctl hyprsunset gamma ${pct} >/dev/null 2>&1 || true`
        ]
        gammaProc.running = true
    }

    function _applyNightLightNow() {
        if (!_hasHyprsunset || _ctmUnsupported) return
        const temp = Math.max(2500, Math.min(6000, nightLightTemp))
        const gamma = Math.max(20, Math.min(100, _gammaPercent))
        if (nightLightEnabled) {
            nightLightProc.command = [
                "sh", "-c",
                `${_ensureHyprsunsetPrefix()}; hyprctl hyprsunset temperature ${temp} >/dev/null 2>&1 || true` +
                (gamma < 100 ? `; hyprctl hyprsunset gamma ${gamma} >/dev/null 2>&1 || true` : "")
            ]
        } else {
            // Preserve current gamma even if hyprsunset identity resets gamma
            nightLightProc.command = [
                "sh", "-c",
                `${_ensureHyprsunsetPrefix()}; hyprctl hyprsunset identity >/dev/null 2>&1 || true` +
                (gamma < 100 ? `; hyprctl hyprsunset gamma ${gamma} >/dev/null 2>&1 || true` : "")
            ]
        }
        nightLightProc.running = true
    }

    function setMonitorBrightness(name, pct, showOsd) {
        const targetName = name || activeMonitorName
        if (!targetName) return
        const b = backendFor(targetName)
        if (b === "none") return

        const minPct = minBrightnessFor(targetName)
        const clamped = Math.max(minPct, Math.min(100, Math.round(pct)))

        if (b === "brightnessctl") {
            _backlightPercent = clamped
            _brightnessRev++
            _pendingBacklightPct = clamped
            _flushBacklightWrite()
        } else if (b === "ddcutil") {
            const updated = Object.assign({}, _ddcMonitors)
            updated[targetName] = Object.assign({}, updated[targetName], { brightness: clamped })
            _ddcMonitors = updated
            _brightnessRev++
            const pending = Object.assign({}, _pendingDdcWrites)
            pending[targetName] = clamped
            _pendingDdcWrites = pending
            ddcWriteTimer.restart()
        } else if (b === "gamma") {
            _gammaPercent = clamped
            _brightnessRev++
            _saveState()
            if (!_ctmUnsupported) {
                gammaWriteTimer.restart()
            }
        }

        if (showOsd) {
            osdTriggered(Core.I18n.tr("Brillo", "Brightness"), brightnessIconFor(clamped), clamped)
        }
    }

    function setBrightness(pct, showOsd) {
        setMonitorBrightness(activeMonitorName, pct, showOsd)
    }

    function stepBrightness(deltaPercent) {
        if (!brightnessAvailable) return
        const target = activeMonitorName
        setMonitorBrightness(target, brightnessFor(target) + deltaPercent, true)
    }

    function toggleNightLight() {
        if (!nightLightAvailable) return
        nightLightEnabled = !nightLightEnabled
        _saveState()
        nightLightTempTimer.stop()
        _applyNightLightNow()
    }

    function setNightLightTemp(kelvin, autoEnable) {
        const clamped = Math.max(2500, Math.min(6000, Math.round(kelvin / 50) * 50))
        nightLightTemp = clamped
        if (autoEnable && nightLightAvailable && !nightLightEnabled) {
            nightLightEnabled = true
        }
        _saveState()
        if (nightLightAvailable && nightLightEnabled) {
            nightLightTempTimer.restart()
        }
    }

    function _restoreAndApplyIfReady() {
        if (!_stateLoaded || !_probeDone || _stateRestored) return
        _stateRestored = true

        const savedTemp = parseInt(stateAdapter.nightLightTemp)
        if (!isNaN(savedTemp)) {
            nightLightTemp = Math.max(2500, Math.min(6000, Math.round(savedTemp / 50) * 50))
        }

        const savedGamma = parseInt(stateAdapter.gammaPercent)
        if (!isNaN(savedGamma)) {
            _gammaPercent = Math.max(20, Math.min(100, savedGamma))
            _brightnessRev++
        }

        nightLightEnabled = !!stateAdapter.nightLightEnabled

        if (_hasHyprsunset) {
            if (nightLightEnabled) {
                _applyNightLightNow()
            } else if (_gammaPercent < 100) {
                _applyGammaNow()
            }
        }
    }

    Component.onCompleted: {
        refreshAll(false)
    }

    property Timer _saveStateTimer: Timer {
        id: saveStateTimer
        interval: 150
        repeat: false
        onTriggered: stateFile.writeAdapter()
    }

    property FileView _stateFile: FileView {
        id: stateFile
        path: root.statePath
        watchChanges: false
        printErrors: false
        onLoaded: {
            root._stateLoaded = true
            root._restoreAndApplyIfReady()
        }
        onLoadFailed: (error) => {
            root._stateLoaded = true
            root._restoreAndApplyIfReady()
        }

        JsonAdapter {
            id: stateAdapter
            property bool nightLightEnabled: false
            property int nightLightTemp: 4000
            property int gammaPercent: 100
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
                if (n === "monitoradded" || n === "monitoraddedv2"
                        || n === "monitorremoved" || n === "monitorremovedv2") {
                    root._ddcDetectDone = false
                }
                Qt.callLater(() => root.refreshAll(false))
            }
        }
    }

    property Timer _ddcWriteTimer: Timer {
        id: ddcWriteTimer
        interval: 300
        repeat: false
        onTriggered: root._pumpDdcWriteQueue()
    }

    property Timer _gammaWriteTimer: Timer {
        id: gammaWriteTimer
        interval: 80
        repeat: false
        onTriggered: root._applyGammaNow()
    }

    property Timer _nightLightTempTimer: Timer {
        id: nightLightTempTimer
        interval: 80
        repeat: false
        onTriggered: root._applyNightLightNow()
    }

    property Process _probeProc: Process {
        id: probeProc
        command: [
            "sh", "-c",
            "mkdir -p \"$HOME/.cache/quickshell\"; " +
            "echo \"brightnessctl:$(command -v brightnessctl >/dev/null 2>&1 && echo 1 || echo 0)\"; " +
            "echo \"backlight:$([ -n \"$(ls -A /sys/class/backlight 2>/dev/null)\" ] && echo 1 || echo 0)\"; " +
            "echo \"ddcutil:$(command -v ddcutil >/dev/null 2>&1 && echo 1 || echo 0)\"; " +
            "echo \"hyprsunset:$(command -v hyprsunset >/dev/null 2>&1 && echo 1 || echo 0)\"; " +
            "drv=$(basename \"$(readlink -f /sys/class/drm/card0/device/driver 2>/dev/null || true)\" 2>/dev/null || true); " +
            "noctm=0; case \"$drv\" in vmwgfx|bochs-drm|qxl|simpledrm) noctm=1 ;; esac; " +
            "if [ \"$noctm\" = 0 ] && hyprctl rollinglog 2>/dev/null | grep -q \"no ctm prop support\"; then noctm=1; fi; " +
            "echo \"no_ctm:$noctm\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const kv = lines[i].split(":")
                    if (kv.length !== 2) continue
                    if (kv[0] === "brightnessctl") root._hasBrightnessctl = (kv[1] === "1")
                    if (kv[0] === "backlight") root._backlightDevicePresent = (kv[1] === "1")
                    if (kv[0] === "ddcutil") root._hasDdcutil = (kv[1] === "1")
                    if (kv[0] === "hyprsunset") root._hasHyprsunset = (kv[1] === "1")
                    if (kv[0] === "no_ctm") root._ctmUnsupported = (kv[1] === "1")
                }

                root._probeDone = true
                root._brightnessRev++
                root._restoreAndApplyIfReady()
                root.refreshBrightness(root._emitOsdOnNextRead)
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
        command: ["brightnessctl", "-c", "backlight", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim().split("\n")[0] || ""
                const parts = line.split(",")
                if (parts.length >= 4) {
                    const parsed = parseInt(parts[3])
                    if (!isNaN(parsed)) {
                        root._backlightDevicePresent = true
                        root._backlightPercent = Math.max(5, Math.min(100, parsed))
                        root._brightnessRev++
                        if (root._emitOsdOnNextRead) {
                            root._emitOsdOnNextRead = false
                            root.osdTriggered(Core.I18n.tr("Brillo", "Brightness"), root.brightnessIcon, root.brightnessPercent)
                        }
                        return
                    }
                }
                root._backlightDevicePresent = false
                root._brightnessRev++
                root._emitOsdOnNextRead = false
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root._backlightDevicePresent = false
                root._brightnessRev++
                root._emitOsdOnNextRead = false
            }
        }
    }

    property Process _ddcDetectProc: Process {
        id: ddcDetectProc
        command: ["ddcutil", "detect", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                root._ddcDetectDone = true
                const lines = text.split("\n")
                const detected = {}
                let curDisp = ""
                let curBus = ""
                let curConn = ""

                function flushBlock() {
                    if (curDisp !== "" && curBus !== "" && curConn !== "") {
                        const monName = curConn.replace(/^card\d+-/, "")
                        if (monName !== "" && !root.isInternalMonitor(monName)) {
                            const prev = root._ddcMonitors[monName]
                            detected[monName] = {
                                bus: curBus,
                                display: curDisp,
                                brightness: prev ? prev.brightness : 100,
                                supported: prev ? prev.supported : false
                            }
                        }
                    }
                }

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (line.indexOf("Display ") === 0) {
                        flushBlock()
                        curDisp = line.substring(8).trim()
                        curBus = ""
                        curConn = ""
                    } else if (line.indexOf("Invalid display") === 0) {
                        flushBlock()
                        curDisp = ""
                        curBus = ""
                        curConn = ""
                    } else if (line.indexOf("I2C bus:") === 0) {
                        const m = line.match(/\/dev\/i2c-(\d+)/)
                        if (m) curBus = m[1]
                    } else if (line.indexOf("DRM connector:") === 0) {
                        curConn = line.substring(14).trim()
                    }
                }
                flushBlock()

                root._ddcMonitors = detected
                root._brightnessRev++
                root._queueAllDdcReads()
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root._ddcDetectDone = true
                root._ddcMonitors = ({})
                root._brightnessRev++
            }
        }
    }

    property Process _readDdcProc: Process {
        id: readDdcProc
        stdout: StdioCollector {
            onStreamFinished: {
                const target = root._ddcActiveRead
                if (!target) return
                // Example: VCP 10 C 65 100
                const parts = text.trim().split(/\s+/)
                if (parts.length >= 5) {
                    const val = parseInt(parts[3])
                    const max = parseInt(parts[4]) || 100
                    if (!isNaN(val)) {
                        const pct = Math.max(5, Math.min(100, Math.round((val / max) * 100)))
                        const updated = Object.assign({}, root._ddcMonitors)
                        updated[target.name] = {
                            bus: target.bus,
                            display: target.display,
                            brightness: pct,
                            supported: true
                        }
                        root._ddcMonitors = updated
                        root._brightnessRev++
                        if (root._emitOsdOnNextRead && target.name === root.activeMonitorName) {
                            root._emitOsdOnNextRead = false
                            root.osdTriggered(Core.I18n.tr("Brillo", "Brightness"), root.brightnessIconFor(pct), pct)
                        }
                    }
                }
            }
        }
        onExited: (exitCode) => {
            const target = root._ddcActiveRead
            root._ddcActiveRead = null
            if (exitCode !== 0 && target && root._ddcMonitors[target.name]) {
                // Monitor doesn't support VCP 10; remove so it falls back to Level 3 (hyprsunset gamma)
                const updated = Object.assign({}, root._ddcMonitors)
                delete updated[target.name]
                root._ddcMonitors = updated
                root._brightnessRev++
            }
            if (root._ddcReadQueue.length === 0) {
                root._emitOsdOnNextRead = false
            } else {
                root._pumpDdcReadQueue()
            }
        }
    }

    property Process _setBrightnessProc: Process {
        id: setBrightnessProc
        onExited: (exitCode) => {
            if (root._pendingBacklightPct >= 0) {
                root._flushBacklightWrite()
            }
        }
    }

    property Process _setDdcProc: Process {
        id: setDdcProc
        onExited: (exitCode) => {
            const active = root._ddcActiveWrite
            root._ddcActiveWrite = null
            if (exitCode !== 0 && active && root._ddcMonitors[active.name]) {
                const updated = Object.assign({}, root._ddcMonitors)
                delete updated[active.name]
                root._ddcMonitors = updated
                root._brightnessRev++
            }
            root._pumpDdcWriteQueue()
        }
    }

    property Process _gammaProc: Process {
        id: gammaProc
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
        function up(): void {
            root.stepBrightness(10)
        }
        function down(): void {
            root.stepBrightness(-10)
        }
        function set(percent: int): void {
            root.setBrightness(percent, true)
        }
        function toggleNightLight(): void {
            root.toggleNightLight()
        }
        function refresh(): void {
            root.refreshAll(true)
        }
    }
}
