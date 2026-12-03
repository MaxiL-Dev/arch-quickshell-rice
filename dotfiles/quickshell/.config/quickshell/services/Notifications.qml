pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root

    property bool dnd: false
    property var history: []
    property var popups: []

    readonly property int count: history.length
    readonly property int popupCount: popups.length

    signal openCenterRequested()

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
                notif: notif,
                timestamp: Qt.formatDateTime(new Date(), "HH:mm")
            }
            root.history = [entry].concat(root.history).slice(0, 50)

            if (!root.dnd) {
                root.popups = [entry].concat(root.popups).slice(0, 4)
            }
        }
    }

    function dismissPopup(id) {
        root.popups = root.popups.filter(item => item.id !== id)
    }

    function dismiss(id) {
        const entry = root.history.find(item => item.id === id)
        if (entry && entry.notif) {
            entry.notif.dismiss()
        }
        root.history = root.history.filter(item => item.id !== id)
        root.popups = root.popups.filter(item => item.id !== id)
    }

    function clearAll() {
        for (let i = 0; i < root.history.length; i++) {
            const n = root.history[i].notif
            if (n) n.dismiss()
        }
        root.history = []
        root.popups = []
    }

    function toggleDnd() {
        root.dnd = !root.dnd
        if (root.dnd) {
            root.popups = []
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
