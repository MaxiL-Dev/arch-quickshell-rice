import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services as Services

Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: filterWin
            required property var modelData
            screen: modelData

            readonly property string monName: modelData ? modelData.name : ""
            property real animDimAlpha: Services.DisplayService.softwareDimAlphaFor(monName)
            property real animWarmth: Services.DisplayService.softwareWarmth

            Behavior on animDimAlpha {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            Behavior on animWarmth {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            readonly property real tintAlpha: animWarmth * 0.28
            readonly property bool active: animDimAlpha > 0.004 || tintAlpha > 0.004

            visible: active
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-display-filter"
            WlrLayershell.exclusiveZone: -1
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Empty input mask: completely click-through across the entire display
            mask: Region {}

            color: {
                const da = Math.max(0.0, Math.min(0.80, animDimAlpha))
                const ta = Math.max(0.0, Math.min(0.45, tintAlpha))
                const ca = 1.0 - (1.0 - da) * (1.0 - ta)
                if (ca <= 0.001) return "transparent"

                // Optical Porter-Duff composite of warm amber filter followed by neutral black dimming
                const tr = 1.0
                const tg = 0.50 - 0.12 * animWarmth
                const tb = 0.08
                const factor = ((1.0 - da) * ta) / ca
                return Qt.rgba(tr * factor, tg * factor, tb * factor, ca)
            }
        }
    }
}
