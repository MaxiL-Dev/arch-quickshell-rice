import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.core as Core
import qs.services as Services

Scope {
    id: root

    signal lockRequested()

    IpcHandler {
        target: "island"

        function toggleLauncher(): void {
            Core.ShellState.toggle("launcher")
        }

        function togglePower(): void {
            Core.ShellState.toggle("powerMenu")
        }

        function toggleControlCenter(): void {
            Core.ShellState.toggle("controlCenter")
        }

        function toggleThemes(): void {
            Core.ShellState.toggle("themePicker")
        }

        function toggleWallpapers(): void {
            Core.ShellState.toggle("wallpaperPicker")
        }

        function toggleClockWeek(): void {
            Core.ShellState.toggle("clockWeek")
        }

        function toggleCalendar(): void {
            Core.ShellState.toggle("calendar")
        }

        function toggleMedia(): void {
            Core.ShellState.toggle("media")
        }

        function lock(): void {
            Core.ShellState.close()
            root.lockRequested()
        }

        function openSettings(): void {
            Core.ShellState.toggleSettings()
        }

        function toggleGameMode(): void {
            Services.SystemInfo.toggleGameMode()
        }

        function toggleNightLight(): void {
            Services.DisplayService.toggleNightLight()
        }

        function brightnessUp(): void {
            Services.DisplayService.stepBrightness(10)
        }

        function brightnessDown(): void {
            Services.DisplayService.stepBrightness(-10)
        }

        function close(): void {
            Core.ShellState.close()
        }
    }
}
