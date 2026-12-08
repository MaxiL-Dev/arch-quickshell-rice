pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick
import qs.config
import qs.core as Core

Singleton {
    id: root

    property bool dnd: false
    property var history: []
    property var seenApps: []
    property var activeToast: null
    property bool toastHovered: false

    property int toastTotalMs: 5000
    property int toastRemainingMs: 5000
    property bool toastPaused: false
    property int toastRevision: 0
    property real _toastStartedAtMs: 0

    readonly property bool silenced: root.dnd || (Config.notifAutoDndGameMode && Core.ShellState.gameModeActive)
    readonly property int count: history.length
    readonly property bool hasToast: activeToast !== null

    signal toastReceived(var entry)

    onDndChanged: {
        if (dnd && activeToast && !(Config.notifAllowCriticalInDnd && activeToast.isCritical)) {
            dismissToast()
        }
    }

    onSilencedChanged: {
        if (silenced && activeToast && !(Config.notifAllowCriticalInDnd && activeToast.isCritical)) {
            dismissToast()
        }
    }

    onToastHoveredChanged: {
        if (!hasToast) return
        if (toastHovered && Config.notifPauseOnHover) {
            pauseCurrentToast()
        } else if (!toastHovered && toastPaused) {
            resumeCurrentToast()
        }
    }

    property Connections _configConn: Connections {
        target: Config
        function onNotifMaxHistoryChanged() {
            if (root.history.length > Config.notifMaxHistory) {
                const kept = root.history.slice(0, Config.notifMaxHistory)
                for (let i = Config.notifMaxHistory; i < root.history.length; i++) {
                    if (root.history[i]) root.history[i].notif = null
                }
                root.history = kept
            }
        }
        function onNotifShowPopupsChanged() {
            if (!Config.notifShowPopups && root.hasToast) {
                root.dismissToast()
            }
        }
        function onNotifPauseOnHoverChanged() {
            if (!Config.notifPauseOnHover && root.toastPaused) {
                root.resumeCurrentToast()
            }
        }
    }

    property Connections _shellConn: Connections {
        target: Core.ShellState
        function onActiveModeChanged() {
            if (Core.ShellState.activeMode !== "toast" && root.hasToast) {
                root.dismissToast()
            }
        }
    }

    function _safeDismiss(notif) {
        try {
            if (notif && typeof notif.dismiss === "function") {
                notif.dismiss()
            }
        } catch (e) {
            // Ignore already-destroyed or closed Notification objects
        }
    }

    function _removeByIdIfCurrent(id, notif) {
        const entry = root.history.find(item => item.id === id)
        if (!entry || entry.notif !== notif) return
        entry.notif = null
        root.history = root.history.filter(item => item.id !== id)
        if (root.activeToast && root.activeToast.id === id && root.activeToast.notif === notif) {
            dismissToast()
        }
    }

    function _computeTimeoutMs(notif) {
        const defaultMs = Math.max(1000, Config.notifTimeoutSec * 1000)
        if (Config.notifOverrideAppTimeout || !notif) {
            return defaultMs
        }
        const raw = Number(notif.expireTimeout)
        if (!isFinite(raw) || raw <= 0) {
            return defaultMs
        }
        // Quickshell Notification.expireTimeout is in seconds (double), guard against ms values
        const ms = raw > 100 ? Math.round(raw) : Math.round(raw * 1000)
        return Math.max(1000, Math.min(60000, ms))
    }

    function _startToast(entry, durationMs) {
        toastTimer.stop()
        toastTotalMs = durationMs
        toastRemainingMs = durationMs
        toastPaused = false
        toastHovered = false
        activeToast = entry
        toastRevision++
        _toastStartedAtMs = Date.now()
        toastTimer.interval = durationMs
        toastTimer.restart()
    }

    function pauseCurrentToast() {
        if (!hasToast || toastPaused) return
        toastTimer.stop()
        const elapsed = Math.max(0, Date.now() - _toastStartedAtMs)
        toastRemainingMs = Math.max(50, toastRemainingMs - elapsed)
        toastPaused = true
    }

    function resumeCurrentToast() {
        if (!hasToast || !toastPaused) return
        toastPaused = false
        _toastStartedAtMs = Date.now()
        toastTimer.interval = Math.max(50, toastRemainingMs)
        toastTimer.restart()
    }

    function sendTestNotification() {
        Quickshell.execDetached([
            "notify-send",
            "--app-name=" + Core.I18n.tr("Ajustes", "Settings"),
            Core.I18n.tr("Notificación de prueba", "Test notification"),
            Core.I18n.tr("Así se ven tus avisos con el ancho, duración y privacidad actuales.", "This is how your notifications look with your current width, duration, and privacy settings.")
        ])
    }

    function _registerSeenApp(appName) {
        const clean = String(appName || "").trim()
        if (clean === "") return
        const lower = clean.toLowerCase()
        for (let i = 0; i < root.seenApps.length; i++) {
            if (String(root.seenApps[i] || "").trim().toLowerCase() === lower) {
                return
            }
        }
        root.seenApps = root.seenApps.concat([clean])
    }

    function isAppMuted(appName) {
        const target = String(appName || "").trim().toLowerCase()
        if (target === "") return false
        const list = Config.notifMutedApps || []
        for (let i = 0; i < list.length; i++) {
            if (String(list[i] || "").trim().toLowerCase() === target) {
                return true
            }
        }
        return false
    }

    function muteApp(appName) {
        const clean = String(appName || "").trim()
        if (clean === "") return false
        if (isAppMuted(clean)) return false
        const list = Config.notifMutedApps || []
        const next = []
        for (let i = 0; i < list.length; i++) {
            next.push(String(list[i]))
        }
        next.push(clean)
        Config.notifMutedApps = next
        Config.save()
        if (root.activeToast && isAppMuted(root.activeToast.appName)) {
            root.dismissToast()
        }
        return true
    }

    function unmuteApp(appName) {
        const target = String(appName || "").trim().toLowerCase()
        if (target === "") return false
        const list = Config.notifMutedApps || []
        const next = []
        let removed = false
        for (let i = 0; i < list.length; i++) {
            const item = String(list[i] || "")
            if (item.trim().toLowerCase() === target) {
                removed = true
            } else {
                next.push(item)
            }
        }
        if (!removed) return false
        Config.notifMutedApps = next
        Config.save()
        return true
    }

    property NotificationServer _server: NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true

        onNotification: (notif) => {
            notif.tracked = true
            const isCritical = (notif.urgency === NotificationUrgency.Critical)
            const rawAppName = String(notif.appName || "").trim()
            if (rawAppName !== "") {
                root._registerSeenApp(rawAppName)
            }
            const entry = {
                id: notif.id,
                appName: notif.appName || "Sistema",
                appIcon: notif.appIcon || "",
                image: notif.image || "",
                summary: notif.summary || "",
                body: notif.body || "",
                urgency: notif.urgency,
                isCritical: isCritical,
                notif: notif,
                timestamp: Core.DateUtils.formatTime(new Date(), { showSeconds: false })
            }

            notif.closed.connect((reason) => {
                if (reason === NotificationCloseReason.CloseRequested) {
                    root._removeByIdIfCurrent(entry.id, notif)
                    return
                }
                for (let i = 0; i < root.history.length; i++) {
                    if (root.history[i].notif === notif) {
                        root.history[i].notif = null
                    }
                }
            })

            if (root.isAppMuted(rawAppName)) {
                if (!Config.notifMutedSkipHistory && Config.notifSaveHistory) {
                    const withoutSameIdMuted = root.history.filter(item => item.id !== entry.id)
                    root.history = [entry].concat(withoutSameIdMuted).slice(0, Config.notifMaxHistory)
                }
                return
            }

            if (Config.notifSaveHistory) {
                const withoutSameId = root.history.filter(item => item.id !== entry.id)
                root.history = [entry].concat(withoutSameId).slice(0, Config.notifMaxHistory)
            }

            if (!Config.notifShowPopups) return
            if (root.silenced && !(Config.notifAllowCriticalInDnd && isCritical)) return
            if (Core.ShellState.isInteractive) return

            const timeoutMs = root._computeTimeoutMs(notif)
            root._startToast(entry, timeoutMs)
            root.toastReceived(entry)
        }
    }

    property Timer _toastTimer: Timer {
        id: toastTimer
        interval: 5000
        repeat: false
        onTriggered: root.dismissToast()
    }

    function dismissToast() {
        toastTimer.stop()
        toastHovered = false
        toastPaused = false
        activeToast = null
    }

    function invokeDefaultToastAction() {
        const entry = root.activeToast
        const notif = entry ? entry.notif : null
        let invoked = false
        try {
            if (notif && notif.actions && notif.actions.length > 0) {
                for (let i = 0; i < notif.actions.length; i++) {
                    const act = notif.actions[i]
                    if (act && act.identifier === "default" && typeof act.invoke === "function") {
                        act.invoke()
                        invoked = true
                        break
                    }
                }
            }
        } catch (e) {
            // Ignore already-destroyed Notification objects
        }
        dismissToast()
        return invoked
    }

    function dismiss(id) {
        const entry = root.history.find(item => item.id === id)
        const n = entry ? entry.notif : null
        if (entry) entry.notif = null
        root.history = root.history.filter(item => item.id !== id)
        if (root.activeToast && root.activeToast.id === id) {
            dismissToast()
        }
        _safeDismiss(n)
    }

    function clearAll() {
        const toDismiss = []
        for (let i = 0; i < root.history.length; i++) {
            const n = root.history[i].notif
            root.history[i].notif = null
            if (n) toDismiss.push(n)
        }
        root.history = []
        dismissToast()
        for (let j = 0; j < toDismiss.length; j++) {
            _safeDismiss(toDismiss[j])
        }
    }

    function toggleDnd() {
        root.dnd = !root.dnd
    }

    property IpcHandler _ipc: IpcHandler {
        target: "notifications"
        function toggleDnd(): void {
            root.toggleDnd()
        }
        function clear(): void {
            root.clearAll()
        }
    }
}
