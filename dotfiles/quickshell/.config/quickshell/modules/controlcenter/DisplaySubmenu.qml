import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

Item {
    id: root

    signal lockRequested()
    signal backRequested()

    readonly property var disp: Services.DisplayService
    readonly property var scalePresets: [1.0, 1.25, 1.5, 1.75, 2.0]

    property int previewTemp: disp.nightLightTemp
    property string expandedModesMonitor: ""

    Connections {
        target: Services.DisplayService
        function onNightLightTempChanged() {
            if (!tempDebounce.running) {
                root.previewTemp = Services.DisplayService.nightLightTemp
            }
        }
    }

    Timer {
        id: tempDebounce
        interval: 100
        repeat: false
        onTriggered: root.disp.setNightLightTemp(root.previewTemp, true)
    }

    readonly property int desiredContentHeight: {
        let h = 28 + 12 // Header + top spacing
        const mons = disp.monitors || []
        const count = Math.max(1, mons.length)
        h += count * 176 + Math.max(0, count - 1) * 12
        if (expandedModesMonitor !== "") {
            h += 140
        }
        h += 12 + 104 // Night Light card
        return h
    }

    function formatScale(sc) {
        if (sc === undefined || sc === null) return "1.0×"
        return (sc % 1 === 0 ? sc.toFixed(1) : sc.toFixed(2)) + "×"
    }

    function parseModeEntry(raw) {
        const s = String(raw || "")
        const m = s.match(/^(\d+)x(\d+)@([\d.]+)Hz$/i)
        if (!m) {
            return { raw: s, width: 0, height: 0, hz: 0, label: s }
        }
        const w = parseInt(m[1]) || 0
        const h = parseInt(m[2]) || 0
        const hzFloat = parseFloat(m[3]) || 60
        return {
            raw: s,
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
        spacing: 12

        // Top header: < button + "Pantalla" title (no right toggle)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: backBtnMouse.containsMouse ? "#2A2926" : "#1E1D1B"

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅁"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 15
                    color: "#EAE3D2"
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
                text: "Pantalla"
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: "#EAE3D2"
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
                spacing: 12

                // Monitor cards
                Repeater {
                    model: root.disp.monitors

                    Rectangle {
                        id: monitorCard
                        required property var modelData
                        readonly property string monName: modelData ? modelData.name : ""
                        readonly property bool modesOpen: root.expandedModesMonitor === monName
                        readonly property var parsedModes: root.dedupedModes(modelData ? modelData.availableModes : [])

                        Layout.fillWidth: true
                        implicitHeight: monCol.implicitHeight + 24
                        radius: 18
                        color: "#161514"

                        ColumnLayout {
                            id: monCol
                            anchors.fill: parent
                            anchors.topMargin: 12
                            anchors.bottomMargin: 12
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 10

                            // Monitor identity row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 16
                                    color: monitorCard.modelData.focused ? "#4FD1A5" : "#262523"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰍹"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 15
                                        color: monitorCard.modelData.focused ? "#000000" : "#EAE3D2"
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
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: "#EAE3D2"
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: monitorCard.modelData.width + "×" + monitorCard.modelData.height
                                            + " · " + monitorCard.modelData.refreshRate + " Hz"
                                            + " · " + root.formatScale(monitorCard.modelData.scale)
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        color: "#9C968B"
                                    }
                                }

                                Text {
                                    visible: !!monitorCard.modelData.focused
                                    text: "enfocada"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: "#4FD1A5"
                                }
                            }

                            // Brightness row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                PillSlider {
                                    Layout.fillWidth: true
                                    pillHeight: 26
                                    trackColor: "#0A0A0A"
                                    trackBorderWidth: 0
                                    fillColor: "#4FD1A5"
                                    fillOpacity: monitorCard.modelData.brightnessSupported ? 1.0 : 0.35
                                    minFillWidth: 28
                                    iconColor: "#000000"
                                    icon: root.disp.brightnessIcon
                                    label: ""
                                    showPercent: false
                                    hasSubmenu: false
                                    enabled: monitorCard.modelData.brightnessSupported
                                    opacity: monitorCard.modelData.brightnessSupported ? 1.0 : 0.5
                                    value: monitorCard.modelData.brightnessSupported
                                        ? (monitorCard.modelData.brightness / 100.0)
                                        : 1.0
                                    onMoved: (v) => root.disp.setMonitorBrightness(monitorCard.monName, v * 100)
                                }

                                Text {
                                    Layout.preferredWidth: 38
                                    horizontalAlignment: Text.AlignRight
                                    text: monitorCard.modelData.brightnessSupported
                                        ? (monitorCard.modelData.brightness + "%")
                                        : "—"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: "#9C968B"
                                }
                            }

                            // Scale row (5 horizontal pills)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: root.scalePresets

                                    Rectangle {
                                        required property real modelData
                                        readonly property real monScale: monitorCard.modelData ? monitorCard.modelData.scale : 1.0
                                        readonly property bool isActive: Math.abs(monScale - modelData) < 0.05

                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: 14
                                        color: isActive
                                            ? "#4FD1A5"
                                            : (scaleMouse.containsMouse ? "#2E2D2A" : "#22211F")

                                        Behavior on color {
                                            enabled: !Config.reducedMotion
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.formatScale(modelData)
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                            font.weight: isActive ? Font.Bold : Font.Medium
                                            color: isActive ? "#000000" : "#EAE3D2"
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
                                implicitHeight: resRow.implicitHeight + 10
                                radius: 10
                                color: resMouse.containsMouse ? "#1F1E1C" : "transparent"

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                RowLayout {
                                    id: resRow
                                    anchors.fill: parent
                                    anchors.topMargin: 5
                                    anchors.bottomMargin: 5
                                    anchors.leftMargin: 4
                                    anchors.rightMargin: 4
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: "Resolución"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        color: "#9C968B"
                                    }

                                    Text {
                                        text: monitorCard.modelData.width + "×" + monitorCard.modelData.height
                                            + " @ " + monitorCard.modelData.refreshRate + " Hz"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#EAE3D2"
                                    }

                                    Text {
                                        text: "󰅂"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 13
                                        color: "#9C968B"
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
                                readonly property int listTargetH: Math.min(148, monitorCard.parsedModes.length * 32)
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
                                    spacing: 2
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
                                        height: 30
                                        radius: 10
                                        color: modeMouse.containsMouse ? "#242320" : "#121210"

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 8

                                            Text {
                                                Layout.fillWidth: true
                                                text: modeItem.modelData.label
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                font.weight: modeItem.isCurrent ? Font.DemiBold : Font.Normal
                                                color: modeItem.isCurrent ? "#4FD1A5" : "#EAE3D2"
                                            }

                                            Text {
                                                visible: modeItem.isCurrent
                                                text: "✓"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                                color: "#4FD1A5"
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
                    implicitHeight: nlCol.implicitHeight + 24
                    radius: 18
                    color: "#161514"

                    ColumnLayout {
                        id: nlCol
                        anchors.fill: parent
                        anchors.topMargin: 12
                        anchors.bottomMargin: 12
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 16
                                color: root.disp.nightLightEnabled ? "#4FD1A5" : "#262523"

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰖔"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 15
                                    color: root.disp.nightLightEnabled ? "#000000" : "#EAE3D2"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: "Luz Nocturna"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: "#EAE3D2"
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.disp.nightLightEnabled
                                        ? (root.previewTemp + " K")
                                        : (root.disp.nightLightSupported ? "Desactivada" : "No disponible")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: "#9C968B"
                                }
                            }

                            // Pill toggle switch (44x24, radius: 12)
                            Rectangle {
                                id: nlSwitch
                                readonly property bool isOn: root.disp.nightLightSupported && root.disp.nightLightEnabled

                                implicitWidth: 44
                                implicitHeight: 24
                                radius: 12
                                color: isOn ? "#4FD1A5" : "#262523"
                                opacity: root.disp.nightLightSupported ? 1.0 : 0.45

                                Behavior on color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                                }

                                Rectangle {
                                    width: 18
                                    height: 18
                                    radius: 9
                                    y: 3
                                    x: nlSwitch.isOn ? (parent.width - width - 3) : 3
                                    color: nlSwitch.isOn ? "#000000" : "#9C968B"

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
                                    enabled: root.disp.nightLightSupported
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.disp.toggleNightLight()
                                }
                            }
                        }

                        // Temperature slider (2500 K - 6500 K)
                        PillSlider {
                            Layout.fillWidth: true
                            pillHeight: 26
                            trackColor: "#0A0A0A"
                            trackBorderWidth: 0
                            fillColor: "#4FD1A5"
                            fillOpacity: root.disp.nightLightEnabled ? 1.0 : 0.45
                            minFillWidth: 28
                            iconColor: "#000000"
                            icon: "󰖔"
                            label: ""
                            showPercent: false
                            hasSubmenu: false
                            value: Math.max(0.0, Math.min(1.0, (root.previewTemp - 2500) / 4000.0))
                            onMoved: (v) => {
                                root.previewTemp = Math.max(2500, Math.min(6500, Math.round((2500 + v * 4000) / 50) * 50))
                                tempDebounce.restart()
                            }
                        }
                    }
                }
            }
        }
    }
}
