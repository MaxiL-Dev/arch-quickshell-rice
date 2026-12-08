import QtQuick
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

FocusScope {
    id: root

    property string submenuName: ""
    property real uiScale: 1.0
    property int logicalWidth: Config.ccWidth
    property int logicalHeight: 420
    property string placement: "right" // "right" | "bottom"
    property bool active: false

    property string _loadedSubmenu: ""
    readonly property bool openTarget: active && submenuName !== ""
    readonly property int animMs: Config.reducedMotion ? 90 : 220
    readonly property int slideOffset: Math.round(20 * uiScale)

    function focusInput() {
        if (subLoader.item && typeof subLoader.item.focusInput === "function") {
            subLoader.item.focusInput()
        }
    }

    function closeSubmenu() {
        Services.BluetoothService.stopScan()
        Core.ShellState.textInputFocused = false
        Core.ShellState.controlCenterSubmenu = ""
    }

    width: Math.round(logicalWidth * uiScale)
    height: Math.round(logicalHeight * uiScale)
    opacity: openTarget ? 1.0 : 0.0
    visible: opacity > 0.01
    enabled: openTarget
    focus: openTarget

    onSubmenuNameChanged: {
        if (submenuName !== "") {
            _loadedSubmenu = submenuName
        }
    }

    onOpenTargetChanged: {
        if (openTarget && submenuName !== "") {
            _loadedSubmenu = submenuName
        } else if (!openTarget && !visible) {
            _loadedSubmenu = ""
        }
    }

    onVisibleChanged: {
        if (!visible && !openTarget) {
            _loadedSubmenu = ""
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Config.reducedMotion ? 80 : 180
            easing.type: Easing.OutCubic
        }
    }

    Behavior on height {
        enabled: root.visible
        NumberAnimation {
            duration: root.animMs
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    IslandSurface {
        id: cardSurface
        x: root.openTarget
            ? 0
            : (root.placement === "right" ? -root.slideOffset : 0)
        y: root.openTarget
            ? 0
            : (root.placement === "bottom" ? -root.slideOffset : 0)
        width: root.width
        height: root.height
        cornerRadius: Math.round(Config.islandExpandedRadius * root.uiScale)
        animDuration: root.animMs
        topFlat: false
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: Theme.bgAlpha
        clip: true

        Behavior on x {
            NumberAnimation {
                duration: root.animMs
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        Behavior on y {
            NumberAnimation {
                duration: root.animMs
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        // Absorb left-clicks on empty background; right-clicks pass to TapHandler
        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.LeftButton
        }

        // Right-click anywhere inside secondary card closes only the submenu card
        TapHandler {
            enabled: root.openTarget
            acceptedButtons: Qt.RightButton
            onTapped: Core.ShellState.collapse("right")
        }

        FocusScope {
            id: scaledHost
            anchors.fill: parent
            focus: root.openTarget

            Item {
                anchors.fill: parent
                anchors.margins: Math.round(14 * root.uiScale)
                clip: true

                Loader {
                    id: subLoader
                    anchors.fill: parent
                    focus: true
                    onLoaded: root.focusInput()
                    source: {
                        switch (root._loadedSubmenu) {
                        case "wifi": return "WifiSubmenu.qml"
                        case "bluetooth": return "BluetoothSubmenu.qml"
                        case "sound": return "SoundSubmenu.qml"
                        case "display": return "DisplaySubmenu.qml"
                        default: return ""
                        }
                    }
                }

                Binding {
                    target: subLoader.item
                    property: "uiScale"
                    value: root.uiScale
                    when: subLoader.item !== null
                }

                Connections {
                    target: subLoader.item
                    ignoreUnknownSignals: true
                    function onBackRequested() {
                        root.closeSubmenu()
                    }
                }
            }
        }
    }
}
