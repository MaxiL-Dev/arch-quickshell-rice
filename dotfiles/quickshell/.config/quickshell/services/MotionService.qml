pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config

Singleton {
    id: root

    property bool _pendingApply: false
    readonly property bool effectiveHyprEnabled: Config.hyprAnimationsEnabled
        && !(Config.gameMode && Config.motionDisableHyprInGameMode)

    function _speedsForPreset() {
        switch (Config.hyprAnimPreset) {
        case "fast":
            return { win: 2.4, winOut: 2.0, fade: 2.2, ws: 2.4 }
        case "fluid":
            return { win: 6.5, winOut: 5.5, fade: 5.8, ws: 6.2 }
        default:
            return { win: 4.5, winOut: 3.8, fade: 4.0, ws: 4.2 }
        }
    }

    function _buildLuaPayload() {
        const enabled = effectiveHyprEnabled
        const parts = [`hl.config({ animations = { enabled = ${enabled ? "true" : "false"} } })`]
        if (enabled) {
            const s = _speedsForPreset()
            if (Config.hyprWindowStyle === "none") {
                parts.push(`hl.animation({ leaf = "windows", enabled = false })`)
                parts.push(`hl.animation({ leaf = "windowsIn", enabled = false })`)
                parts.push(`hl.animation({ leaf = "windowsOut", enabled = false })`)
            } else {
                const winStyle = Config.hyprWindowStyle === "slide" ? "slide" : "popin 80%"
                parts.push(`hl.animation({ leaf = "windows", enabled = true, speed = ${s.win}, bezier = "easeOutQuint", style = "${winStyle}" })`)
                parts.push(`hl.animation({ leaf = "windowsIn", enabled = true, speed = ${s.win}, bezier = "easeOutQuint", style = "${winStyle}" })`)
                parts.push(`hl.animation({ leaf = "windowsOut", enabled = true, speed = ${s.winOut}, bezier = "linear", style = "${winStyle}" })`)
            }
            parts.push(`hl.animation({ leaf = "fade", enabled = true, speed = ${s.fade}, bezier = "almostLinear" })`)
            if (Config.hyprWorkspaceStyle === "none") {
                parts.push(`hl.animation({ leaf = "workspaces", enabled = false })`)
                parts.push(`hl.animation({ leaf = "workspacesIn", enabled = false })`)
                parts.push(`hl.animation({ leaf = "workspacesOut", enabled = false })`)
            } else {
                const wsStyle = Config.hyprWorkspaceStyle === "fade" ? "fade" : "slide"
                const wsBezier = wsStyle === "fade" ? "almostLinear" : "easeOutQuint"
                parts.push(`hl.animation({ leaf = "workspaces", enabled = true, speed = ${s.ws}, bezier = "${wsBezier}", style = "${wsStyle}" })`)
                parts.push(`hl.animation({ leaf = "workspacesIn", enabled = true, speed = ${s.ws}, bezier = "${wsBezier}", style = "${wsStyle}" })`)
                parts.push(`hl.animation({ leaf = "workspacesOut", enabled = true, speed = ${s.ws}, bezier = "${wsBezier}", style = "${wsStyle}" })`)
            }
        }
        return parts.join("; ")
    }

    function _buildBatchPayload() {
        const enabled = effectiveHyprEnabled
        const parts = [`keyword animations:enabled ${enabled ? 1 : 0}`]
        if (enabled) {
            const s = _speedsForPreset()
            if (Config.hyprWindowStyle === "none") {
                parts.push(`keyword animation windows, 0`)
                parts.push(`keyword animation windowsIn, 0`)
                parts.push(`keyword animation windowsOut, 0`)
            } else {
                const winStyle = Config.hyprWindowStyle === "slide" ? "slide" : "popin 80%"
                parts.push(`keyword animation windows, 1, ${s.win}, easeOutQuint, ${winStyle}`)
                parts.push(`keyword animation windowsIn, 1, ${s.win}, easeOutQuint, ${winStyle}`)
                parts.push(`keyword animation windowsOut, 1, ${s.winOut}, linear, ${winStyle}`)
            }
            parts.push(`keyword animation fade, 1, ${s.fade}, almostLinear`)
            if (Config.hyprWorkspaceStyle === "none") {
                parts.push(`keyword animation workspaces, 0`)
            } else {
                const wsStyle = Config.hyprWorkspaceStyle === "fade" ? "fade" : "slide"
                const wsBezier = wsStyle === "fade" ? "almostLinear" : "easeOutQuint"
                parts.push(`keyword animation workspaces, 1, ${s.ws}, ${wsBezier}, ${wsStyle}`)
            }
        }
        return parts.join(" ; ")
    }

    function applyHyprlandMotion() {
        if (!Config.loaded) return
        if (hyprProc.running) {
            _pendingApply = true
            return
        }
        _pendingApply = false
        if (Hyprland.usingLua) {
            hyprProc.command = ["hyprctl", "eval", _buildLuaPayload()]
        } else {
            hyprProc.command = ["hyprctl", "--batch", _buildBatchPayload()]
        }
        hyprProc.running = true
    }

    function scheduleApply() {
        if (!Config.loaded) return
        debounceTimer.restart()
    }

    property Timer _debounceTimer: Timer {
        id: debounceTimer
        interval: 120
        repeat: false
        onTriggered: root.applyHyprlandMotion()
    }

    property Connections _configConn: Connections {
        target: Config
        function onLoadedChanged() {
            if (Config.loaded) root.scheduleApply()
        }
        function onSettingsImported() { root.scheduleApply() }
        function onHyprAnimationsEnabledChanged() { root.scheduleApply() }
        function onHyprAnimPresetChanged() { root.scheduleApply() }
        function onHyprWindowStyleChanged() { root.scheduleApply() }
        function onHyprWorkspaceStyleChanged() { root.scheduleApply() }
        function onMotionDisableHyprInGameModeChanged() { root.scheduleApply() }
        function onGameModeChanged() { root.scheduleApply() }
    }

    property Process _hyprProc: Process {
        id: hyprProc
        onExited: () => {
            if (root._pendingApply) {
                root._pendingApply = false
                root.applyHyprlandMotion()
            }
        }
    }

    Component.onCompleted: {
        if (Config.loaded) {
            scheduleApply()
        }
    }
}
