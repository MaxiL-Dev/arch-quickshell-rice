pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root

    property bool dnd: false
    property var history: []
    property var activeToast: null
    property int toastDurationMs: 4000

    readonly property int count: history.length
    readonly property bool hasToast: activeToast !== null

    signal toastReceived(var entry)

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
                summary: notif.summary || "",
                body: notif.body || "",
                urgency: notif.urgency,
                notif: notif,
                timestamp: Qt.formatDateTime(new Date(), "HH:mm")
            }

            root.history = [entry].concat(root.history).slice(0, 50)

            if (!root.dnd) {
                root.activeToast = entry
                toastTimer.restart()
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
        activeToast = null
    }

    function dismiss(id) {
        const entry = root.history.find(item => item.id === id)
        if (entry && entry.notif) {
            entry.notif.dismiss()
        }
        root.history = root.history.filter(item => item.id !== id)
        if (root.activeToast && root.activeToast.id === id) {
            dismissToast()
        }
    }

    function clearAll() {
        for (let i = 0; i < root.history.length; i++) {
            const n = root.history[i].notif
            if (n) n.dismiss()
        }
        root.history = []
        dismissToast()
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
