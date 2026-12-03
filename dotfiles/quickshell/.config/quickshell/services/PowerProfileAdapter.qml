import Quickshell.Services.UPower
import QtQuick

QtObject {
    readonly property int profile: PowerProfiles.profile
    readonly property bool hasPerformanceProfile: PowerProfiles.hasPerformanceProfile

    readonly property string profileLabel: {
        switch (profile) {
            case PowerProfile.PowerSaver: return "Ahorro"
            case PowerProfile.Performance: return "Rendimiento"
            default: return "Balanceado"
        }
    }

    readonly property string profileIcon: {
        switch (profile) {
            case PowerProfile.PowerSaver: return "󰌪"
            case PowerProfile.Performance: return "󱐋"
            default: return "󰾅"
        }
    }

    function setProfile(nextProfile) {
        PowerProfiles.profile = nextProfile
    }

    function cycleProfile() {
        if (profile === PowerProfile.PowerSaver) {
            PowerProfiles.profile = PowerProfile.Balanced
        } else if (profile === PowerProfile.Balanced) {
            PowerProfiles.profile = hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver
        } else {
            PowerProfiles.profile = PowerProfile.PowerSaver
        }
    }
}
