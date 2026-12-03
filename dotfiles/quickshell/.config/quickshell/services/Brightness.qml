pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

Singleton {
    id: root

    property bool available: false
    property int percent: 100
    property bool _emitOsdOnNextRead: false

    signal osdTriggered(string label, string glyph, int percent)

    readonly property string icon: {
        if (percent < 30) return "󰃞"
        if (percent < 70) return "󰃟"
        return "󰃠"
    }

    function refresh(showOsd) {
        if (!SystemInfo.isLaptop) return
        _emitOsdOnNextRead = !!showOsd
        readProc.running = false
        readProc.running = true
    }

    function setBrightness(pct) {
        if (!available) return
        const clamped = Math.max(5, Math.min(100, Math.round(pct)))
        setProc.command = ["brightnessctl", "-e4", "-n2", "set", clamped + "%"]
        setProc.running = true
    }

    function stepBrightness(deltaPercent) {
        if (!available) return
        const arg = deltaPercent >= 0 ? ("+" + Math.round(deltaPercent) + "%") : (Math.round(Math.abs(deltaPercent)) + "%-")
        setProc.command = ["brightnessctl", "-e4", "-n2", "set", arg]
        setProc.running = true
    }

    property Connections _sysConn: Connections {
        target: SystemInfo
        function onIsLaptopChanged() {
            if (SystemInfo.isLaptop) {
                root.refresh(false)
            }
        }
    }

    Component.onCompleted: {
        if (SystemInfo.isLaptop) {
            refresh(false)
        }
    }

    property Process _readProc: Process {
        id: readProc
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim().split("\n")[0] || ""
                const parts = line.split(",")
                if (parts.length >= 4) {
                    const parsed = parseInt(parts[3])
                    if (!isNaN(parsed)) {
                        root.available = true
                        root.percent = parsed
                        if (root._emitOsdOnNextRead) {
                            root._emitOsdOnNextRead = false
                            root.osdTriggered("Brillo", root.icon, parsed)
                        }
                        return
                    }
                }
                root.available = false
                root._emitOsdOnNextRead = false
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.available = false
                root._emitOsdOnNextRead = false
            }
        }
    }

    property Process _setProc: Process {
        id: setProc
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root.refresh(true)
            }
        }
    }

    property IpcHandler _ipc: IpcHandler {
        target: "brightness"
        function refresh(): void {
            root.refresh(true)
        }
    }
}
