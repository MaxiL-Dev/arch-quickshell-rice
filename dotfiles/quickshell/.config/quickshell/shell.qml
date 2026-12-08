//@ pragma UseQApplication
import Quickshell
import QtQuick
import qs.config
import qs.core as Core
import qs.services as Services
import qs.modules.island
import qs.modules.lockscreen
import qs.modules.switchers

Scope {
    id: root

    // Retain core & system singletons at startup
    readonly property var _config: Config
    readonly property var _theme: Theme
    readonly property string _uiLang: Core.I18n.lang
    readonly property bool _sysReady: Services.SystemInfo.isLaptop || true
    readonly property bool _audioReady: Services.AudioService.ready
    readonly property bool _mediaReady: Services.MediaService.hasPlayer
    readonly property bool _netReady: Services.NetworkService.available
    readonly property bool _btReady: Services.BluetoothService.available
    readonly property int _monCount: Services.DisplayService.monitors.length
    readonly property int _notifCount: Services.NotificationService.count
    readonly property int _themeCount: Services.ThemeWallpaperService.themes.length
    readonly property date _clockNow: Services.ClockService.now
    readonly property int _launcherUsageCount: Services.LauncherService.usageCount
    readonly property bool _dockerInstalled: Services.DockerService.installed
    readonly property bool _sysMonActive: Services.SysMonService.active
    readonly property bool _motionReady: Services.MotionService.effectiveHyprEnabled || true
    readonly property bool _appearanceReady: Services.AppearanceService.themes.length >= 0
    readonly property bool _systemSvcReady: Services.SystemService.homeDir !== "" || true

    Core.IpcRouter {
        id: ipcRouter
        onLockRequested: lockScreen.lock()
    }

    WallpaperBackground {}

    IslandWindow {
        onLockRequested: lockScreen.lock()
    }

    ScreenFilterOverlay {}

    LockScreen {
        id: lockScreen
    }

    LazyLoader {
        id: settingsLoader
        active: Core.ShellState.settingsOpen
        source: "modules/settings/SettingsWindow.qml"
    }

    Connections {
        target: settingsLoader.item
        ignoreUnknownSignals: true
        function onLockRequested() {
            lockScreen.lock()
        }
    }
}
