pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool active: false
    property real cpuPercent: 0.0
    property real ramUsedGb: 0.0
    property real ramTotalGb: 0.0
    property real ramPercent: 0.0

    property real _prevTotal: 0
    property real _prevIdle: 0
    property bool _sampling: false

    onActiveChanged: {
        if (active) {
            _prevTotal = 0
            _prevIdle = 0
            _sample()
            initDeltaTimer.restart()
        } else {
            initDeltaTimer.stop()
        }
    }

    function _sample() {
        if (!active || _sampling) return
        _sampling = true
        sampleProc.running = true
    }

    function _parseSample(raw) {
        const lines = String(raw || "").split("\n")
        let memTotalKb = 0
        let memAvailKb = 0

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (line.startsWith("cpu ")) {
                const parts = line.split(/\s+/)
                let total = 0
                for (let j = 1; j < parts.length; j++) {
                    const v = Number(parts[j])
                    if (isFinite(v)) total += v
                }
                const idle = (Number(parts[4]) || 0) + (Number(parts[5]) || 0)
                if (_prevTotal > 0 && total > _prevTotal) {
                    const dTotal = total - _prevTotal
                    const dIdle = Math.max(0, idle - _prevIdle)
                    const pct = ((dTotal - dIdle) / dTotal) * 100.0
                    root.cpuPercent = Math.max(0, Math.min(100, Math.round(pct)))
                }
                _prevTotal = total
                _prevIdle = idle
            } else if (line.startsWith("MemTotal:")) {
                const m = line.match(/(\d+)/)
                if (m) memTotalKb = Number(m[1])
            } else if (line.startsWith("MemAvailable:")) {
                const m2 = line.match(/(\d+)/)
                if (m2) memAvailKb = Number(m2[1])
            }
        }

        if (memTotalKb > 0) {
            const usedKb = Math.max(0, memTotalKb - memAvailKb)
            const kbToGb = 1048576.0
            root.ramTotalGb = Math.round((memTotalKb / kbToGb) * 10) / 10
            root.ramUsedGb = Math.round((usedKb / kbToGb) * 10) / 10
            root.ramPercent = Math.max(0, Math.min(100, Math.round((usedKb / memTotalKb) * 100)))
        }
    }

    Timer {
        id: initDeltaTimer
        interval: 350
        repeat: false
        running: false
        onTriggered: {
            if (root.active) {
                root._sample()
            }
        }
    }

    Timer {
        id: pollTimer
        interval: 1500
        repeat: true
        running: root.active
        onTriggered: root._sample()
    }

    Process {
        id: sampleProc
        command: [
            "sh", "-c",
            "head -n 1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo"
        ]
        stdout: StdioCollector {
            onStreamFinished: root._parseSample(text)
        }
        onExited: root._sampling = false
    }
}
