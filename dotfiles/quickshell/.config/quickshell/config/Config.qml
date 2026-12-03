pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Layout & geometry
    property alias notchMode: adapter.notchMode
    property alias collapsedWidth: adapter.collapsedWidth
    property alias collapsedHeight: adapter.collapsedHeight
    property alias expandedHeight: adapter.expandedHeight
    property alias edgeGap: adapter.edgeGap
    property alias innerPadding: adapter.innerPadding
    property alias cornerRadius: adapter.cornerRadius
    property alias expandedRadius: adapter.expandedRadius

    // Island behavior & status
    property alias showStatusIcons: adapter.showStatusIcons
    property alias alwaysShowMediaPill: adapter.alwaysShowMediaPill
    property alias stageLiftOnHover: adapter.stageLiftOnHover
    property alias gameMode: adapter.gameMode
    property alias reducedMotion: adapter.reducedMotion

    // Launcher
    property alias launcherWidth: adapter.launcherWidth
    property alias launcherRowHeight: adapter.launcherRowHeight
    property alias launcherVisibleRows: adapter.launcherVisibleRows

    // Theme & Control Center layout
    property alias activeTheme: adapter.activeTheme
    property alias controlCenterLayout: adapter.controlCenterLayout

    readonly property string settingsPath: Quickshell.env("HOME") + "/.config/quickshell/settings.json"
    property bool loaded: false

    function save() {
        saveTimer.restart()
    }

    function saveNow() {
        saveTimer.stop()
        settingsFile.writeAdapter()
    }

    function reload() {
        settingsFile.reload()
    }

    function resetDefaults() {
        adapter.notchMode = false
        adapter.collapsedWidth = 220
        adapter.collapsedHeight = 36
        adapter.expandedHeight = 380
        adapter.edgeGap = 8
        adapter.innerPadding = 12
        adapter.cornerRadius = 18
        adapter.expandedRadius = 24
        adapter.showStatusIcons = true
        adapter.alwaysShowMediaPill = true
        adapter.stageLiftOnHover = true
        adapter.gameMode = false
        adapter.reducedMotion = false
        adapter.launcherWidth = 520
        adapter.launcherRowHeight = 48
        adapter.launcherVisibleRows = 6
        adapter.activeTheme = "catppuccin"
        adapter.controlCenterLayout.order = ["toggles", "sliders", "notifications"]
        adapter.controlCenterLayout.showWifi = true
        adapter.controlCenterLayout.showBluetooth = true
        adapter.controlCenterLayout.showFocus = true
        adapter.controlCenterLayout.showGameMode = true
        adapter.controlCenterLayout.showNightLight = true
        adapter.controlCenterLayout.showSound = true
        adapter.controlCenterLayout.showDisplay = true
        adapter.controlCenterLayout.showNotifications = true
        saveNow()
    }

    Timer {
        id: saveTimer
        interval: 250
        repeat: false
        onTriggered: settingsFile.writeAdapter()
    }

    FileView {
        id: settingsFile
        path: root.settingsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.loaded = true
        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                root.loaded = true
                writeAdapter()
            }
        }

        JsonAdapter {
            id: adapter
            property bool notchMode: false
            property int collapsedWidth: 220
            property int collapsedHeight: 36
            property int expandedHeight: 380
            property int edgeGap: 8
            property int innerPadding: 12
            property int cornerRadius: 18
            property int expandedRadius: 24

            property bool showStatusIcons: true
            property bool alwaysShowMediaPill: true
            property bool stageLiftOnHover: true
            property bool gameMode: false
            property bool reducedMotion: false

            property int launcherWidth: 520
            property int launcherRowHeight: 48
            property int launcherVisibleRows: 6

            property string activeTheme: "catppuccin"

            property JsonObject controlCenterLayout: JsonObject {
                property list<string> order: ["toggles", "sliders", "notifications"]
                property bool showWifi: true
                property bool showBluetooth: true
                property bool showFocus: true
                property bool showGameMode: true
                property bool showNightLight: true
                property bool showSound: true
                property bool showDisplay: true
                property bool showNotifications: true
            }
        }
    }
}
