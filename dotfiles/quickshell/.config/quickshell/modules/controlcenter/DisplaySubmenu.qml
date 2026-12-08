import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    signal lockRequested()
    signal backRequested()

    property real uiScale: 1.0
    function s(px) { return Math.round(px * uiScale) }
    function sf(px) { return Math.max(9, Math.round(px * uiScale)) }

    clip: true
    readonly property var disp: Services.DisplayService
    readonly property var scalePresets: [1.0, 1.25, 1.5, 1.75, 2.0]

    property int previewTemp: disp.nightLightTemp
    property string expandedModesMonitor: ""

    Connections {
        target: Services.DisplayService
        function onNightLightTempChanged() {
            root.previewTemp = Services.DisplayService.nightLightTemp
        }
    }

    function formatScale(sc) {
        if (sc === undefined || sc === null) return "1.0×"
        return (sc % 1 === 0 ? sc.toFixed(1) : sc.toFixed(2)) + "×"
    }

    function parseModeEntry(raw) {
        const str = String(raw || "")
        const m = str.match(/^(\d+)x(\d+)@([\d.]+)Hz$/i)
        if (!m) {
            return { raw: str, width: 0, height: 0, hz: 0, label: str }
        }
        const w = parseInt(m[1]) || 0
        const h = parseInt(m[2]) || 0
        const hzFloat = parseFloat(m[3]) || 60
        return {
            raw: str,
            width: w,
            height: h,
            hz: hzFloat,
            label: w + "×" + h + " @ " + Math.round(hzFloat) + " Hz"
        }
    }

    function dedupedModes(rawModes) {
        const list = rawModes || []
        const seen = {}
        const out = []
        for (let i = 0; i < list.length; i++) {
            const parsed = parseModeEntry(list[i])
            if (seen[parsed.label]) continue
            seen[parsed.label] = true
            out.push(parsed)
        }
        return out
    }

    onVisibleChanged: {
        if (visible) {
            disp.refreshAll()
            previewTemp = disp.nightLightTemp
        } else {
            expandedModesMonitor = ""
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.s(12)

        // Top header: < button + "Pantalla" title (no right toggle)
        RowLayout {
            Layout.fillWidth: true
            spacing: root.s(10)

            Rectangle {
                readonly property int btnSz: root.s(28)
                implicitWidth: btnSz
                implicitHeight: btnSz
                radius: Math.round(btnSz / 2)
                antialiasing: true
                color: backBtnMouse.containsMouse ? Theme.border : Theme.surfaceHover

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅁"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: root.sf(15)
                    font.italic: false
                    color: Theme.fg
                }

                MouseArea {
                    id: backBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.backRequested()
                }
            }

            Text {
                Layout.fillWidth: true
                text: Core.I18n.tr("Pantalla", "Display")
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(15)
                font.weight: Font.DemiBold
                font.italic: false
                color: Theme.fg
            }
        }

        // Scrollable body
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: bodyCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: bodyCol
                width: parent.width
                spacing: root.s(12)

                // Monitor cards
                Repeater {
                    model: root.disp.monitors

                    Rectangle {
                        id: monitorCard
                        required property var modelData
                        readonly property string monName: modelData ? modelData.name : ""
                        readonly property bool modesOpen: root.expandedModesMonitor === monName
                        readonly property var parsedModes: root.dedupedModes(modelData ? modelData.availableModes : [])
                        readonly property int currentBrightness: root.disp.brightnessFor(monName)
                        readonly property string currentBackendLabel: root.disp.backendLabelFor(monName)
                        readonly property bool brightnessSupported: root.disp.isMonitorBrightnessSupported(monName)

                        Layout.fillWidth: true
                        implicitHeight: monCol.implicitHeight + root.s(24)
                        radius: root.s(18)
                        antialiasing: true
                        color: Theme.surface

                        ColumnLayout {
                            id: monCol
                            anchors.fill: parent
                            anchors.topMargin: root.s(12)
                            anchors.bottomMargin: root.s(12)
                            anchors.leftMargin: root.s(14)
                            anchors.rightMargin: root.s(14)
                            spacing: root.s(10)

                            // Monitor identity row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: root.s(10)

                                Rectangle {
                                    readonly property int iconSz: root.s(32)
                                    Layout.preferredWidth: iconSz
                                    Layout.preferredHeight: iconSz
                                    radius: Math.round(iconSz / 2)
                                    antialiasing: true
                                    color: monitorCard.modelData.focused ? Theme.accent : Theme.border

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰍹"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(15)
                                        font.italic: false
                                        color: monitorCard.modelData.focused ? Theme.accentFg : Theme.fg
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: monitorCard.monName
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(13)
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: Theme.fg
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: monitorCard.modelData.width + "×" + monitorCard.modelData.height
                                            + " · " + monitorCard.modelData.refreshRate + " Hz"
                                            + " · " + root.formatScale(monitorCard.modelData.scale)
                                            + (monitorCard.currentBackendLabel !== "" ? (" · " + monitorCard.currentBackendLabel) : "")
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(11)
                                        font.italic: false
                                        color: Theme.fgMuted
                                    }
                                }

                                Text {
                                    visible: !!monitorCard.modelData.focused
                                    text: Core.I18n.tr("enfocada", "focused")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: Theme.accent
                                }
                            }

                            // Brightness row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: root.s(10)

                                PillSlider {
                                    Layout.fillWidth: true
                                    pillHeight: root.s(26)
                                    trackColor: Theme.trackBg
                                    trackBorderWidth: 0
                                    fillColor: Theme.accent
                                    fillOpacity: monitorCard.brightnessSupported ? 1.0 : 0.35
                                    minFillWidth: root.s(28)
                                    iconColor: Theme.accentFg
                                    icon: root.disp.brightnessIconFor(monitorCard.currentBrightness)
                                    label: ""
                                    showPercent: false
                                    hasSubmenu: false
                                    enabled: monitorCard.brightnessSupported
                                    opacity: monitorCard.brightnessSupported ? 1.0 : 0.5
                                    value: monitorCard.brightnessSupported
                                        ? (monitorCard.currentBrightness / 100.0)
                                        : 1.0
                                    onMoved: (v) => root.disp.setMonitorBrightness(monitorCard.monName, v * 100)
                                }

                                Text {
                                    Layout.preferredWidth: root.s(38)
                                    horizontalAlignment: Text.AlignRight
                                    text: monitorCard.brightnessSupported
                                        ? (monitorCard.currentBrightness + "%")
                                        : "—"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(12)
                                    font.italic: false
                                    color: Theme.fgMuted
                                }
                            }

                            // Scale row (5 horizontal pills)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: root.s(6)

                                Repeater {
                                    model: root.scalePresets

                                    Rectangle {
                                        required property real modelData
                                        readonly property real monScale: monitorCard.modelData ? monitorCard.modelData.scale : 1.0
                                        readonly property bool isActive: Math.abs(monScale - modelData) < 0.05
                                        readonly property int pillH: root.s(28)

                                        Layout.fillWidth: true
                                        implicitHeight: pillH
                                        radius: Math.round(pillH / 2)
                                        antialiasing: true
                                        color: isActive
                                            ? Theme.accent
                                            : (scaleMouse.containsMouse ? Qt.lighter(Theme.border, 1.2) : Theme.surfaceHover)

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.formatScale(modelData)
                                            font.family: Theme.fontFamily
                                            font.pixelSize: root.sf(12)
                                            font.weight: isActive ? Font.Bold : Font.Medium
                                            font.italic: false
                                            color: isActive ? Theme.accentFg : Theme.fg
                                        }

                                        MouseArea {
                                            id: scaleMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.disp.setMonitorScale(monitorCard.monName, modelData)
                                        }
                                    }
                                }
                            }

                            // Resolution selector row
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: resRow.implicitHeight + root.s(10)
                                radius: root.s(10)
                                antialiasing: true
                                color: resMouse.containsMouse ? Theme.surfaceHover : "transparent"

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                RowLayout {
                                    id: resRow
                                    anchors.fill: parent
                                    anchors.topMargin: root.s(5)
                                    anchors.bottomMargin: root.s(5)
                                    anchors.leftMargin: root.s(4)
                                    anchors.rightMargin: root.s(4)
                                    spacing: root.s(6)

                                    Text {
                                        Layout.fillWidth: true
                                        text: Core.I18n.tr("Resolución", "Resolution")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(11)
                                        font.italic: false
                                        color: Theme.fgMuted
                                    }

                                    Text {
                                        text: monitorCard.modelData.width + "×" + monitorCard.modelData.height
                                            + " @ " + monitorCard.modelData.refreshRate + " Hz"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(12)
                                        font.weight: Font.Medium
                                        font.italic: false
                                        color: Theme.fg
                                    }

                                    Text {
                                        text: "󰅂"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(13)
                                        font.italic: false
                                        color: Theme.fgMuted
                                        rotation: monitorCard.modesOpen ? 90 : 0

                                        Behavior on rotation {
                                            enabled: !Config.reducedMotion
                                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: resMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.expandedModesMonitor = monitorCard.modesOpen ? "" : monitorCard.monName
                                    }
                                }
                            }

                            // Inline expandable available modes list
                            Item {
                                id: modesDrawer
                                Layout.fillWidth: true
                                readonly property int listTargetH: Math.min(root.s(148), monitorCard.parsedModes.length * root.s(32))
                                implicitHeight: monitorCard.modesOpen ? listTargetH : 0
                                opacity: monitorCard.modesOpen ? 1.0 : 0.0
                                visible: implicitHeight > 0.5
                                clip: true

                                Behavior on implicitHeight {
                                    enabled: !Config.reducedMotion
                                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                                }

                                Behavior on opacity {
                                    enabled: !Config.reducedMotion
                                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                }

                                ListView {
                                    anchors.fill: parent
                                    spacing: root.s(2)
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    model: monitorCard.parsedModes

                                    delegate: Rectangle {
                                        id: modeItem
                                        required property var modelData
                                        readonly property bool isCurrent: modelData.width === monitorCard.modelData.width
                                            && modelData.height === monitorCard.modelData.height
                                            && Math.round(modelData.hz) === monitorCard.modelData.refreshRate

                                        width: ListView.view.width
                                        height: root.s(30)
                                        radius: root.s(10)
                                        antialiasing: true
                                        color: modeMouse.containsMouse ? Theme.surfaceHover : Theme.cardNested

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: root.s(10)
                                            anchors.rightMargin: root.s(10)
                                            spacing: root.s(8)

                                            Text {
                                                Layout.fillWidth: true
                                                text: modeItem.modelData.label
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: root.sf(12)
                                                font.weight: modeItem.isCurrent ? Font.DemiBold : Font.Normal
                                                font.italic: false
                                                color: modeItem.isCurrent ? Theme.accent : Theme.fg
                                            }

                                            Text {
                                                visible: modeItem.isCurrent
                                                text: "✓"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: root.sf(12)
                                                font.bold: true
                                                font.italic: false
                                                color: Theme.accent
                                            }
                                        }

                                        MouseArea {
                                            id: modeMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.disp.setMonitorMode(monitorCard.monName, modeItem.modelData.raw)
                                                root.expandedModesMonitor = ""
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Bottom card: Luz Nocturna
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: nlCol.implicitHeight + root.s(24)
                    radius: root.s(18)
                    antialiasing: true
                    color: Theme.surface

                    ColumnLayout {
                        id: nlCol
                        anchors.fill: parent
                        anchors.topMargin: root.s(12)
                        anchors.bottomMargin: root.s(12)
                        anchors.leftMargin: root.s(14)
                        anchors.rightMargin: root.s(14)
                        spacing: root.s(10)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: root.s(10)

                            Rectangle {
                                readonly property int iconSz: root.s(32)
                                Layout.preferredWidth: iconSz
                                Layout.preferredHeight: iconSz
                                radius: Math.round(iconSz / 2)
                                antialiasing: true
                                color: root.disp.nightLightEnabled ? Theme.accent : Theme.border

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰖔"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: root.sf(15)
                                    font.italic: false
                                    color: root.disp.nightLightEnabled ? Theme.accentFg : Theme.fg
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: Core.I18n.tr("Luz Nocturna", "Night Light")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(13)
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: Theme.fg
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.disp.nightLightAvailable
                                        ? (root.disp.nightLightEnabled
                                            ? (Core.I18n.tr("Activada · ", "On · ") + root.previewTemp + " K")
                                            : Core.I18n.tr("Desactivada", "Off"))
                                        : Core.I18n.tr("No disponible", "Unavailable")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.italic: false
                                    color: Theme.fgMuted
                                }
                            }

                            // Pill toggle switch (scaled proportionally)
                            Rectangle {
                                id: nlSwitch
                                readonly property bool isOn: root.disp.nightLightAvailable && root.disp.nightLightEnabled
                                readonly property int swW: root.s(44)
                                readonly property int swH: root.s(24)
                                readonly property int thumbSz: root.s(18)
                                readonly property int thumbPad: Math.round((swH - thumbSz) / 2)

                                implicitWidth: swW
                                implicitHeight: swH
                                radius: Math.round(swH / 2)
                                antialiasing: true
                                color: isOn ? Theme.accent : Theme.border
                                opacity: root.disp.nightLightAvailable ? 1.0 : 0.45

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                                }

                                Rectangle {
                                    width: nlSwitch.thumbSz
                                    height: nlSwitch.thumbSz
                                    radius: Math.round(nlSwitch.thumbSz / 2)
                                    antialiasing: true
                                    y: nlSwitch.thumbPad
                                    x: nlSwitch.isOn ? (parent.width - width - nlSwitch.thumbPad) : nlSwitch.thumbPad
                                    color: nlSwitch.isOn ? Theme.accentFg : Theme.fgMuted

                                    Behavior on x {
                                        enabled: !Config.reducedMotion
                                        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                                    }

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: root.disp.nightLightAvailable
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.disp.toggleNightLight()
                                }
                            }
                        }

                        // Temperature slider (2500 K - 6000 K)
                        PillSlider {
                            Layout.fillWidth: true
                            pillHeight: root.s(26)
                            trackColor: Theme.trackBg
                            trackBorderWidth: 0
                            fillColor: Theme.accent
                            fillOpacity: root.disp.nightLightEnabled ? 1.0 : 0.45
                            minFillWidth: root.s(28)
                            iconColor: Theme.accentFg
                            icon: "󰖔"
                            label: ""
                            showPercent: false
                            hasSubmenu: false
                            enabled: root.disp.nightLightAvailable
                            opacity: root.disp.nightLightAvailable ? 1.0 : 0.5
                            value: Math.max(0.0, Math.min(1.0, (root.previewTemp - 2500) / 3500.0))
                            onMoved: (v) => {
                                const nextTemp = Math.max(2500, Math.min(6000, Math.round((2500 + v * 3500) / 50) * 50))
                                root.previewTemp = nextTemp
                                root.disp.setNightLightTemp(nextTemp, true)
                            }
                            onIconClicked: root.disp.toggleNightLight()
                        }
                    }
                }
            }
        }
    }
}
