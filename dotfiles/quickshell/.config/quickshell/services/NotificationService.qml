pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick
import qs.core as Core

Singleton {
    id: root

    property bool dnd: false
    property var history: []
    property var activeToast: null
    property int toastDurationMs: 4500
    property bool toastHovered: false

    readonly property int count: history.length
    readonly property bool hasToast: activeToast !== null

    signal toastReceived(var entry)

    onToastHoveredChanged: {
        if (!hasToast) return
        if (toastHovered) {
            toastTimer.stop()
        } else {
            toastTimer.restart()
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
            const entry = {
                id: notif.id,
                appName: notif.appName || "Sistema",
                appIcon: notif.appIcon || "",
                image: notif.image || "",
                summary: notif.summary || "",
                body: notif.body || "",
                urgency: notif.urgency,
                notif: notif,
                timestamp: Qt.formatDateTime(new Date(), "HH:mm")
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

            const withoutSameId = root.history.filter(item => item.id !== entry.id)
            root.history = [entry].concat(withoutSameId).slice(0, 50)

            if (!root.dnd && !Core.ShellState.isInteractive) {
                root.activeToast = entry
                if (!root.toastHovered) {
                    toastTimer.restart()
                }
                root.toastReceived(entry)
            }
        }
    }

    property Timer _toastTimer: Timer {
        id: toastTimer
        interval: root.toastDurationMs
        repeat: false
        onTriggered: root.dismissToast()
    }

    function dismissToast() {
        toastTimer.stop()
        toastHovered = false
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
        if (root.dnd) {
            dismissToast()
        }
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
