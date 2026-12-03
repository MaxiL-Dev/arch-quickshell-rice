pragma Singleton
import Quickshell
import QtQuick

Singleton {
    property bool launcherOpen: false
    property bool controlCenterOpen: false

    function openLauncher() {
        controlCenterOpen = false
        launcherOpen = true
    }

    function closeLauncher() {
        launcherOpen = false
    }

    function toggleLauncher() {
        if (launcherOpen) {
            closeLauncher()
        } else {
            openLauncher()
        }
    }

    function openControlCenter() {
        launcherOpen = false
        controlCenterOpen = true
    }

    function closeControlCenter() {
        controlCenterOpen = false
    }

    function toggleControlCenter() {
        if (controlCenterOpen) {
            closeControlCenter()
        } else {
            openControlCenter()
        }
    }
}
