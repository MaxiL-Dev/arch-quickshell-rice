pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs.config

Singleton {
    id: root

    readonly property var dev: UPower.displayDevice
    readonly property bool isLaptop: dev.ready && dev.isLaptopBattery
    readonly property int batteryPercent: isLaptop ? Math.round(dev.percentage * 100) : 100
    readonly property bool onBattery: UPower.onBattery
    readonly property bool isCharging: isLaptop && dev.state === UPowerDeviceState.Charging

    readonly property bool powerProfilesAvailable: isLaptop && _ppLoader.item !== null
    readonly property int powerProfile: powerProfilesAvailable ? _ppLoader.item.profile : 1
    readonly property bool hasPerformanceProfile: powerProfilesAvailable && _ppLoader.item.hasPerformanceProfile
    readonly property string powerProfileLabel: powerProfilesAvailable ? _ppLoader.item.profileLabel : "Balanceado"
    readonly property string powerProfileIcon: powerProfilesAvailable ? _ppLoader.item.profileIcon : "󰾅"

    readonly property bool gameMode: Config.gameMode
    readonly property string username: Quickshell.env("USER") || "user"

    property LazyLoader _ppLoader: LazyLoader {
        active: root.isLaptop
        source: "PowerProfileAdapter.qml"
    }

    property Process _gameModeProc: Process {
        id: gameModeProc
    }

    property Connections _cfgConn: Connections {
        target: Config
        function onGameModeChanged() {
            root.applyGameModeHypr(Config.gameMode)
        }
    }

    function applyGameModeHypr(enabled) {
        const flag = enabled ? "false" : "true"
        const roundingVal = enabled ? 0 : 12
        const luaCmd = `hl.config({ animations = { enabled = ${flag} }, general = { border_size = 0 }, decoration = { rounding = ${roundingVal}, blur = { enabled = ${flag} } } })`
        gameModeProc.command = ["hyprctl", "eval", luaCmd]
        gameModeProc.running = true
    }

    function toggleGameMode() {
        Config.gameMode = !Config.gameMode
        Config.save()
    }

    function setPowerProfile(nextProfile) {
        if (powerProfilesAvailable) {
            _ppLoader.item.setProfile(nextProfile)
        }
    }

    function cyclePowerProfile() {
        if (powerProfilesAvailable) {
            _ppLoader.item.cycleProfile()
        }
    }
}
