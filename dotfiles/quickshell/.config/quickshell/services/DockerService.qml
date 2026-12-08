pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool installed: false
    property bool active: false
    property bool busy: false
    property int runningContainers: -1
    property bool _targetActive: false
    property bool _checking: false

    readonly property string statusSubtitle: {
        if (!installed) return "No instalado"
        if (busy) return _targetActive ? "Iniciando..." : "Deteniendo..."
        if (active) {
            if (runningContainers >= 0) {
                return runningContainers === 1
                    ? "1 contenedor"
                    : (runningContainers + " contenedores")
            }
            return "Activo"
        }
        return "Detenido"
    }

    function refresh() {
        if (_checking || busy) return
        _checking = true
        probeProc.running = true
    }

    function _syncActiveAfterToggle() {
        stateCheckProc.running = true
    }

    function toggle() {
        if (!installed || busy) return
        _targetActive = !active
        busy = true
        fastToggleProc.command = _targetActive
            ? ["systemctl", "--no-ask-password", "start", "docker.service"]
            : ["systemctl", "--no-ask-password", "stop", "docker.service", "docker.socket"]
        fastToggleProc.running = true
    }

    Process {
        id: probeProc
        command: [
            "sh", "-c",
            "if systemctl list-unit-files docker.service --no-legend 2>/dev/null | grep -q 'docker.service'; then " +
            "  echo 'INSTALLED:1'; " +
            "  if systemctl is-active --quiet docker.service 2>/dev/null; then " +
            "    echo 'ACTIVE:1'; " +
            "    if command -v docker >/dev/null 2>&1; then " +
            "      cnt=$(docker ps -q 2>/dev/null | wc -l); " +
            "      if [ $? -eq 0 ] && [ -n \"$cnt\" ]; then echo \"CONTAINERS:$cnt\"; else echo 'CONTAINERS:-1'; fi; " +
            "    else " +
            "      echo 'CONTAINERS:-1'; " +
            "    fi; " +
            "  else " +
            "    echo 'ACTIVE:0'; echo 'CONTAINERS:-1'; " +
            "  fi; " +
            "else " +
            "  echo 'INSTALLED:0'; echo 'ACTIVE:0'; echo 'CONTAINERS:-1'; " +
            "fi"
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (text || "").split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (line.startsWith("INSTALLED:")) {
                        root.installed = (line.slice(10) === "1")
                    } else if (line.startsWith("ACTIVE:")) {
                        root.active = (line.slice(7) === "1")
                    } else if (line.startsWith("CONTAINERS:")) {
                        const n = parseInt(line.slice(11), 10)
                        root.runningContainers = isNaN(n) ? -1 : n
                    }
                }
            }
        }

        onExited: root._checking = false
    }

    // Step 1: passwordless systemctl via Polkit rule (if present)
    Process {
        id: fastToggleProc
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root._syncActiveAfterToggle()
            } else {
                pkexecToggleProc.command = root._targetActive
                    ? ["pkexec", "systemctl", "start", "docker.service"]
                    : ["pkexec", "systemctl", "stop", "docker.service", "docker.socket"]
                pkexecToggleProc.running = true
            }
        }
    }

    // Step 2: Polkit GUI prompt fallback when passwordless rule is absent
    Process {
        id: pkexecToggleProc
        onExited: {
            root._syncActiveAfterToggle()
        }
    }

    // Immediate post-toggle active check so the button updates cleanly without stale state
    Process {
        id: stateCheckProc
        command: ["systemctl", "is-active", "--quiet", "docker.service"]
        onExited: (exitCode) => {
            root.active = (exitCode === 0)
            if (!root.active) {
                root.runningContainers = -1
            }
            root.busy = false
            root.refresh()
        }
    }
}
