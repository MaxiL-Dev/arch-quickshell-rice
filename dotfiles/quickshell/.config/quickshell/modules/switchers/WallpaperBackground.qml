import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services as Services

Scope {
    id: root

    readonly property string wallpaperPath: Services.ThemeWallpaperService.currentWallpaper
    readonly property bool active: Services.ThemeWallpaperService.fallbackWallpaperActive
        && wallpaperPath !== ""

    function fileUrl(path) {
        if (!path) return ""
        if (path.startsWith("file://")) return path
        return Qt.resolvedUrl("file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F"))
    }

    Variants {
        model: root.active ? Quickshell.screens : []

        PanelWindow {
            id: wallWin
            required property var modelData
            screen: modelData

            readonly property real dpr: Math.max(1, modelData.devicePixelRatio || 1)
            readonly property int targetWidth: Math.max(1, Math.round((modelData.width || 1280) * dpr))
            readonly property int targetHeight: Math.max(1, Math.round((modelData.height || 800) * dpr))
            readonly property size decodedSize: Qt.size(
                Math.max(targetWidth, Math.round(targetHeight * 1.85)),
                Math.max(targetHeight, Math.round(targetWidth * 1.85))
            )

            property bool activeIsA: true
            property string settledPath: ""
            property string pendingPath: ""
            property bool transitioning: false
            property string activeTransition: "none"
            property real transProgress: 1.0

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "quickshell-wallpaper"
            WlrLayershell.exclusiveZone: -1
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "#000000"

            function finishTransition() {
                transAnim.stop()
                if (pendingPath !== "") {
                    activeIsA = !activeIsA
                    settledPath = pendingPath
                    pendingPath = ""
                }
                transitioning = false
                activeTransition = "none"
                transProgress = 1.0
                if (activeIsA) {
                    imgB.source = ""
                } else {
                    imgA.source = ""
                }
            }

            function beginTransition() {
                if (pendingPath === "") return
                const rawType = Config.appearanceWallpaperTransition || "fade"
                const reduced = Config.effectiveReducedMotion
                const effType = rawType === "none" ? "none" : (reduced ? "fade" : rawType)
                const rawMs = Number(Config.appearanceWallpaperTransitionMs) || 550
                const effMs = reduced ? Math.min(200, rawMs) : rawMs

                if (effType === "none" || effMs <= 0) {
                    finishTransition()
                    return
                }

                activeTransition = effType
                transProgress = 0.0
                transitioning = true
                transAnim.duration = effMs
                transAnim.restart()
            }

            function requestWallpaper(nextPath) {
                const clean = String(nextPath || "").trim()
                if (clean === "") return

                // First load: show directly without transition
                if (settledPath === "") {
                    activeIsA = true
                    settledPath = clean
                    pendingPath = ""
                    transitioning = false
                    activeTransition = "none"
                    transProgress = 1.0
                    imgA.source = root.fileUrl(clean)
                    imgB.source = ""
                    return
                }

                if (clean === settledPath && pendingPath === "") return
                if (clean === pendingPath) return

                // Rapid switch: finalize current animation before starting the next
                if (transitioning) {
                    finishTransition()
                    if (clean === settledPath) return
                }

                pendingPath = clean
                const incomingImg = activeIsA ? imgB : imgA
                incomingImg.source = root.fileUrl(clean)
                if (incomingImg.status === Image.Ready) {
                    beginTransition()
                }
            }

            Component.onCompleted: requestWallpaper(root.wallpaperPath)

            Connections {
                target: root
                function onWallpaperPathChanged() {
                    wallWin.requestWallpaper(root.wallpaperPath)
                }
            }

            NumberAnimation {
                id: transAnim
                target: wallWin
                property: "transProgress"
                from: 0.0
                to: 1.0
                duration: 550
                easing.type: Easing.OutCubic
                onFinished: wallWin.finishTransition()
            }

            // Layer A
            Item {
                id: layerA
                readonly property bool isIncoming: wallWin.transitioning && !wallWin.activeIsA
                readonly property bool isOutgoing: wallWin.transitioning && wallWin.activeIsA
                readonly property bool isSettledActive: !wallWin.transitioning && wallWin.activeIsA

                visible: isSettledActive || isIncoming || isOutgoing
                z: isIncoming ? 2 : (isSettledActive ? 2 : 1)
                clip: isIncoming && wallWin.activeTransition === "wipe"
                transformOrigin: Item.Center

                x: {
                    if (isIncoming) {
                        if (wallWin.activeTransition === "slideLeft") return Math.round(wallWin.width * (1.0 - wallWin.transProgress))
                        if (wallWin.activeTransition === "slideRight") return Math.round(-wallWin.width * (1.0 - wallWin.transProgress))
                    } else if (isOutgoing) {
                        if (wallWin.activeTransition === "slideLeft") return Math.round(-wallWin.width * 0.25 * wallWin.transProgress)
                        if (wallWin.activeTransition === "slideRight") return Math.round(wallWin.width * 0.25 * wallWin.transProgress)
                    }
                    return 0
                }
                y: {
                    if (isIncoming && wallWin.activeTransition === "slideDown") {
                        return Math.round(-wallWin.height * (1.0 - wallWin.transProgress))
                    }
                    if (isOutgoing && wallWin.activeTransition === "slideDown") {
                        return Math.round(wallWin.height * 0.18 * wallWin.transProgress)
                    }
                    return 0
                }
                width: (isIncoming && wallWin.activeTransition === "wipe")
                    ? Math.max(0, Math.round(wallWin.width * wallWin.transProgress))
                    : wallWin.width
                height: wallWin.height
                opacity: {
                    if (isIncoming && wallWin.activeTransition === "fade") return wallWin.transProgress
                    if (isIncoming && wallWin.activeTransition === "zoom") return Math.min(1.0, wallWin.transProgress * 1.25)
                    return 1.0
                }
                scale: (isIncoming && wallWin.activeTransition === "zoom")
                    ? (1.12 - 0.12 * wallWin.transProgress)
                    : 1.0

                Image {
                    id: imgA
                    x: 0
                    y: 0
                    width: wallWin.width
                    height: wallWin.height
                    sourceSize: wallWin.decodedSize
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    cache: false

                    onStatusChanged: {
                        if (status === Image.Ready && wallWin.pendingPath !== "" && !wallWin.activeIsA && !wallWin.transitioning) {
                            wallWin.beginTransition()
                        } else if (status === Image.Error && wallWin.pendingPath !== "" && !wallWin.activeIsA) {
                            wallWin.pendingPath = ""
                            source = ""
                        }
                    }
                }
            }

            // Layer B
            Item {
                id: layerB
                readonly property bool isIncoming: wallWin.transitioning && wallWin.activeIsA
                readonly property bool isOutgoing: wallWin.transitioning && !wallWin.activeIsA
                readonly property bool isSettledActive: !wallWin.transitioning && !wallWin.activeIsA

                visible: isSettledActive || isIncoming || isOutgoing
                z: isIncoming ? 2 : (isSettledActive ? 2 : 1)
                clip: isIncoming && wallWin.activeTransition === "wipe"
                transformOrigin: Item.Center

                x: {
                    if (isIncoming) {
                        if (wallWin.activeTransition === "slideLeft") return Math.round(wallWin.width * (1.0 - wallWin.transProgress))
                        if (wallWin.activeTransition === "slideRight") return Math.round(-wallWin.width * (1.0 - wallWin.transProgress))
                    } else if (isOutgoing) {
                        if (wallWin.activeTransition === "slideLeft") return Math.round(-wallWin.width * 0.25 * wallWin.transProgress)
                        if (wallWin.activeTransition === "slideRight") return Math.round(wallWin.width * 0.25 * wallWin.transProgress)
                    }
                    return 0
                }
                y: {
                    if (isIncoming && wallWin.activeTransition === "slideDown") {
                        return Math.round(-wallWin.height * (1.0 - wallWin.transProgress))
                    }
                    if (isOutgoing && wallWin.activeTransition === "slideDown") {
                        return Math.round(wallWin.height * 0.18 * wallWin.transProgress)
                    }
                    return 0
                }
                width: (isIncoming && wallWin.activeTransition === "wipe")
                    ? Math.max(0, Math.round(wallWin.width * wallWin.transProgress))
                    : wallWin.width
                height: wallWin.height
                opacity: {
                    if (isIncoming && wallWin.activeTransition === "fade") return wallWin.transProgress
                    if (isIncoming && wallWin.activeTransition === "zoom") return Math.min(1.0, wallWin.transProgress * 1.25)
                    return 1.0
                }
                scale: (isIncoming && wallWin.activeTransition === "zoom")
                    ? (1.12 - 0.12 * wallWin.transProgress)
                    : 1.0

                Image {
                    id: imgB
                    x: 0
                    y: 0
                    width: wallWin.width
                    height: wallWin.height
                    sourceSize: wallWin.decodedSize
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    cache: false

                    onStatusChanged: {
                        if (status === Image.Ready && wallWin.pendingPath !== "" && wallWin.activeIsA && !wallWin.transitioning) {
                            wallWin.beginTransition()
                        } else if (status === Image.Error && wallWin.pendingPath !== "" && wallWin.activeIsA) {
                            wallWin.pendingPath = ""
                            source = ""
                        }
                    }
                }
            }
        }
    }
}
