pragma Singleton
import Quickshell
import QtQuick
import qs.config

Singleton {
    id: root

    readonly property bool gameModeActive: Config.gameMode

    // Valid modes:
    // "idle", "hoverClock", "clockWeek", "calendar", "media", "controlCenter",
    // "launcher", "powerMenu", "themePicker", "wallpaperPicker",
    // "osd", "toast", "polkit"
    property string activeMode: "idle"

    // Transient payload hints for OSD / Toast / Submenus
    property string controlCenterSubmenu: ""
    property bool textInputFocused: false
    property alias controlCenterInputActive: root.textInputFocused
    property bool settingsOpen: false
    property alias settingsWindowOpen: root.settingsOpen
    property string settingsCategory: "barIsland"

    readonly property var validModes: [
        "idle",
        "hoverClock",
        "clockWeek",
        "calendar",
        "media",
        "controlCenter",
        "launcher",
        "powerMenu",
        "themePicker",
        "wallpaperPicker",
        "osd",
        "toast",
        "polkit"
    ]

    readonly property var interactiveModes: [
        "clockWeek",
        "calendar",
        "media",
        "controlCenter",
        "launcher",
        "powerMenu",
        "themePicker",
        "wallpaperPicker",
        "polkit"
    ]

    readonly property var keyboardInputModes: [
        "launcher",
        "powerMenu",
        "themePicker",
        "wallpaperPicker",
        "polkit"
    ]

    readonly property var transientModes: ["osd", "toast"]

    readonly property bool isIdle: activeMode === "idle"
    readonly property bool isExpanded: activeMode !== "idle" && activeMode !== "hoverClock"
    readonly property bool isInteractive: interactiveModes.indexOf(activeMode) !== -1
    readonly property bool isTransient: transientModes.indexOf(activeMode) !== -1
    readonly property bool needsKeyboardFocus: keyboardInputModes.indexOf(activeMode) !== -1
        || (activeMode === "controlCenter" && textInputFocused)
    readonly property bool showScrim: isInteractive && activeMode !== "polkit"

    function _isValid(mode) {
        return validModes.indexOf(mode) !== -1
    }

    function open(mode) {
        if (!_isValid(mode)) {
            console.warn("ShellState.open: unknown mode", mode)
            return false
        }

        if (mode === "idle") {
            close()
            return true
        }

        // Priority rule: transient modes (osd/toast) must not interrupt active interactive views
        if (transientModes.indexOf(mode) !== -1 && isInteractive) {
            return false
        }

        // Priority rule: hoverClock only activates from idle
        if (mode === "hoverClock" && activeMode !== "idle") {
            return false
        }

        if (mode !== "controlCenter") {
            controlCenterSubmenu = ""
            textInputFocused = false
        }

        activeMode = mode
        return true
    }

    function toggle(mode) {
        if (!_isValid(mode)) {
            console.warn("ShellState.toggle: unknown mode", mode)
            return
        }

        if (activeMode === mode) {
            close()
        } else {
            open(mode)
        }
    }

    function expand(island) {
        if (island === "center") {
            if (activeMode === "clockWeek") {
                open("calendar")
            } else if (activeMode !== "calendar") {
                open(Config.clockClickAction === "calendar" ? "calendar" : "clockWeek")
            }
        } else if (island === "left") {
            if (activeMode !== "media") {
                open("media")
            }
        } else if (island === "right") {
            if (activeMode !== "controlCenter") {
                open("controlCenter")
            }
        }
    }

    function collapse(island) {
        const target = island || ""
        if (target === "center" || (target === "" && (activeMode === "clockWeek" || activeMode === "calendar"))) {
            if (activeMode === "calendar") {
                if (Config.clockClickAction === "calendar") {
                    close()
                } else {
                    open("clockWeek")
                }
            } else if (activeMode === "clockWeek") {
                close()
            }
            return
        }

        if (target === "left" || (target === "" && activeMode === "media")) {
            if (activeMode === "media") {
                close()
            } else if (activeMode === "clockWeek" || activeMode === "calendar") {
                collapse("center")
            }
            return
        }

        if (target === "right" || (target === "" && activeMode === "controlCenter")) {
            if (activeMode === "controlCenter") {
                if (controlCenterSubmenu !== "") {
                    textInputFocused = false
                    controlCenterSubmenu = ""
                } else {
                    close()
                }
            } else if (activeMode === "clockWeek" || activeMode === "calendar") {
                collapse("center")
            }
            return
        }

        if (target === "" && activeMode !== "idle") {
            close()
        }
    }

    function stepBack() {
        collapse()
    }

    function close() {
        textInputFocused = false
        controlCenterSubmenu = ""
        activeMode = "idle"
    }

    function closeIf(mode) {
        if (activeMode === mode) {
            close()
        }
    }

    function setHoverClock(hovered) {
        if (hovered) {
            if (activeMode === "idle") {
                activeMode = "hoverClock"
            }
        } else {
            if (activeMode === "hoverClock") {
                activeMode = "idle"
            }
        }
    }

    function openSettings(category) {
        close()
        if (category !== undefined && category !== "") {
            settingsCategory = category
        }
        settingsOpen = true
    }

    function closeSettings() {
        settingsOpen = false
    }

    function toggleSettings() {
        if (settingsOpen) {
            closeSettings()
        } else {
            openSettings()
        }
    }
}
