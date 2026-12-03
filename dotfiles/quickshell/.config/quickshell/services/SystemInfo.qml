pragma Singleton
import Quickshell
import Quickshell.Services.UPower
import QtQuick

Singleton {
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

    property LazyLoader _ppLoader: LazyLoader {
        active: isLaptop
        source: "PowerProfileAdapter.qml"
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
