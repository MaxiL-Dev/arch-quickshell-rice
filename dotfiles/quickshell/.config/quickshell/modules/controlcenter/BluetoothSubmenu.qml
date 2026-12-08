import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services

Item {
    id: root

    signal backRequested()

    property real uiScale: 1.0
    function s(px) { return Math.round(px * uiScale) }
    function sf(px) { return Math.max(9, Math.round(px * uiScale)) }

    clip: true
    readonly property var bt: Services.BluetoothService

    onVisibleChanged: {
        if (visible) {
            if (bt.available && bt.powered) {
                bt.startScan()
            }
        } else {
            bt.stopScan()
        }
    }

    Component.onDestruction: {
        bt.stopScan()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.s(12)

        // Top header: < button + "Bluetooth" title + pill toggle switch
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
                    onClicked: {
                        root.bt.stopScan()
                        root.backRequested()
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Bluetooth"
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(15)
                font.weight: Font.DemiBold
                font.italic: false
                color: Theme.fg
            }

            // Pill toggle switch (scaled proportionally)
            Rectangle {
                id: btSwitch
                readonly property bool isOn: root.bt.available && root.bt.powered
                readonly property int swW: root.s(44)
                readonly property int swH: root.s(24)
                readonly property int thumbSz: root.s(18)
                readonly property int thumbPad: Math.round((swH - thumbSz) / 2)

                implicitWidth: swW
                implicitHeight: swH
                radius: Math.round(swH / 2)
                antialiasing: true
                color: isOn ? Theme.accent : Theme.border
                opacity: root.bt.available ? 1.0 : 0.45

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    width: btSwitch.thumbSz
                    height: btSwitch.thumbSz
                    radius: Math.round(btSwitch.thumbSz / 2)
                    antialiasing: true
                    y: btSwitch.thumbPad
                    x: btSwitch.isOn ? (parent.width - width - btSwitch.thumbPad) : btSwitch.thumbPad
                    color: btSwitch.isOn ? Theme.accentFg : Theme.fgMuted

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
                    enabled: root.bt.available
                    acceptedButtons: Qt.LeftButton
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        const turningOn = !root.bt.powered
                        root.bt.togglePower()
                        if (turningOn) {
                            Qt.callLater(() => {
                                if (root.visible && root.bt.available && root.bt.powered) {
                                    root.bt.startScan()
                                }
                            })
                        }
                    }
                }
            }
        }

        // Empty / degraded state when no adapter or Bluetooth powered off
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: root.s(148)
            visible: !root.bt.available || !root.bt.powered
            radius: root.s(18)
            antialiasing: true
            color: Theme.surface

            Column {
                anchors.centerIn: parent
                width: parent.width - root.s(32)
                spacing: root.s(6)

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰂲"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: root.sf(22)
                    font.italic: false
                    color: Theme.fgMuted
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: !root.bt.available
                        ? Core.I18n.tr("Sin adaptador Bluetooth disponible", "No Bluetooth adapter available")
                        : Core.I18n.tr("Bluetooth desactivado", "Bluetooth off")
                    font.family: Theme.fontFamily
                    font.pixelSize: root.sf(13)
                    font.weight: Font.DemiBold
                    font.italic: false
                    color: Theme.fg
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: !root.bt.available
                        ? Core.I18n.tr("No se detectó hardware ni servicio Bluetooth activo.", "No active Bluetooth hardware or service detected.")
                        : Core.I18n.tr("Activá el interruptor para conectar dispositivos.", "Turn on the switch to connect devices.")
                    font.family: Theme.fontFamily
                    font.pixelSize: root.sf(11)
                    font.italic: false
                    color: Theme.fgMuted
                }
            }
        }

        // Top-alignment spacer for short/empty states
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.bt.available || !root.bt.powered
        }

        // Scrollable Saved + Nearby lists
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.bt.available && root.bt.powered
            contentHeight: listsCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: listsCol
                width: parent.width
                spacing: root.s(14)

                // Section 1: Guardados
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.s(8)

                    Text {
                        Layout.fillWidth: true
                        text: Core.I18n.tr("Guardados", "Saved")
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(12)
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.fgMuted
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: root.bt.pairedDevices.length === 0
                        implicitHeight: root.s(52)
                        radius: root.s(18)
                        antialiasing: true
                        color: Theme.surface

                        Text {
                            anchors.centerIn: parent
                            text: Core.I18n.tr("Sin dispositivos guardados", "No saved devices")
                            font.family: Theme.fontFamily
                            font.pixelSize: root.sf(12)
                            font.italic: false
                            color: Theme.weekdayMuted
                        }
                    }

                    Repeater {
                        model: root.bt.pairedDevices

                        Rectangle {
                            id: savedCard
                            required property var modelData
                            readonly property bool isBusy: root.bt.busyMac === modelData.mac || modelData.connecting

                            Layout.fillWidth: true
                            implicitHeight: savedRow.implicitHeight + root.s(24)
                            radius: root.s(18)
                            antialiasing: true
                            color: savedHover.containsMouse ? Theme.surfaceHover : Theme.surface

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            MouseArea {
                                id: savedHover
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.NoButton
                            }

                            RowLayout {
                                id: savedRow
                                anchors.fill: parent
                                anchors.topMargin: root.s(12)
                                anchors.bottomMargin: root.s(12)
                                anchors.leftMargin: root.s(14)
                                anchors.rightMargin: root.s(14)
                                spacing: root.s(12)

                                Rectangle {
                                    readonly property int iconSz: root.s(38)
                                    Layout.preferredWidth: iconSz
                                    Layout.preferredHeight: iconSz
                                    radius: Math.round(iconSz / 2)
                                    antialiasing: true
                                    color: savedCard.modelData.connected ? Theme.accent : Theme.border

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.bt.glyphForType(savedCard.modelData.iconType)
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(17)
                                        font.italic: false
                                        color: savedCard.modelData.connected ? Theme.accentFg : Theme.fg
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: savedCard.modelData.name
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(13)
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: Theme.fg
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(11)
                                        font.italic: false
                                        color: Theme.fgMuted
                                        text: {
                                            if (savedCard.isBusy) return Core.I18n.tr("Conectando...", "Connecting...")
                                            if (savedCard.modelData.connected) {
                                                return savedCard.modelData.battery >= 0
                                                    ? (Core.I18n.tr("Conectado · ", "Connected · ") + savedCard.modelData.battery + "%")
                                                    : Core.I18n.tr("Conectado", "Connected")
                                            }
                                            return Core.I18n.tr("Guardado", "Saved")
                                        }
                                    }
                                }

                                Rectangle {
                                    readonly property int btnH: root.s(30)
                                    implicitWidth: savedActionTxt.implicitWidth + root.s(28)
                                    implicitHeight: btnH
                                    radius: Math.round(btnH / 2)
                                    antialiasing: true
                                    color: savedCard.isBusy
                                        ? Theme.surface
                                        : (savedActionMouse.containsMouse ? Qt.lighter(Theme.border, 1.25) : Theme.border)
                                    opacity: savedCard.isBusy ? 0.65 : 1.0

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: savedActionTxt
                                        anchors.centerIn: parent
                                        text: {
                                            if (savedCard.isBusy) return "..."
                                            return savedCard.modelData.connected
                                                ? Core.I18n.tr("Desconectar", "Disconnect")
                                                : Core.I18n.tr("Conectar", "Connect")
                                        }
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(12)
                                        font.weight: savedCard.modelData.connected ? Font.Medium : Font.DemiBold
                                        font.italic: false
                                        color: {
                                            if (savedCard.isBusy) return Theme.fgMuted
                                            return savedCard.modelData.connected ? Theme.fg : Theme.accent
                                        }
                                    }

                                    MouseArea {
                                        id: savedActionMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !savedCard.isBusy
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (savedCard.modelData.connected) {
                                                root.bt.disconnect(savedCard.modelData.mac)
                                            } else {
                                                root.bt.connect(savedCard.modelData.mac)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Section 2: Cercanos
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.s(8)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.s(8)

                        Text {
                            Layout.fillWidth: true
                            text: Core.I18n.tr("Cercanos", "Nearby")
                            font.family: Theme.fontFamily
                            font.pixelSize: root.sf(12)
                            font.weight: Font.Medium
                            font.italic: false
                            color: Theme.fgMuted
                        }

                        RowLayout {
                            visible: root.bt.scanning
                            spacing: root.s(6)

                            Rectangle {
                                id: btScanDot
                                readonly property int dotSz: Math.max(4, root.s(6))
                                Layout.preferredWidth: dotSz
                                Layout.preferredHeight: dotSz
                                radius: dotSz / 2
                                antialiasing: true
                                color: Theme.accent
                                opacity: 1.0

                                SequentialAnimation on opacity {
                                    running: btScanDot.visible && !Config.reducedMotion
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 0.35; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 1.0; to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                                }
                            }

                            Text {
                                text: Core.I18n.tr("Escaneando", "Scanning")
                                font.family: Theme.fontFamily
                                font.pixelSize: root.sf(11)
                                font.italic: false
                                color: Theme.fgMuted
                            }
                        }

                        Rectangle {
                            visible: !root.bt.scanning
                            readonly property int btnH: root.s(22)
                            implicitWidth: btRefreshRow.implicitWidth + root.s(14)
                            implicitHeight: btnH
                            radius: Math.round(btnH / 2)
                            antialiasing: true
                            color: btRefreshMouse.containsMouse ? Theme.surfaceHover : "transparent"

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            RowLayout {
                                id: btRefreshRow
                                anchors.centerIn: parent
                                spacing: root.s(4)

                                Text {
                                    text: "󰑐"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: root.sf(12)
                                    font.italic: false
                                    color: btRefreshMouse.containsMouse ? Theme.fg : Theme.fgMuted
                                }

                                Text {
                                    text: Core.I18n.tr("Actualizar", "Refresh")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.italic: false
                                    color: btRefreshMouse.containsMouse ? Theme.fg : Theme.fgMuted
                                }
                            }

                            MouseArea {
                                id: btRefreshMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.bt.startScan()
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.bt.nearbyDevices.length === 0
                        wrapMode: Text.WordWrap
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(11)
                        font.italic: false
                        color: Theme.weekdayMuted
                        text: root.bt.scanning
                            ? Core.I18n.tr("Buscando dispositivos... poné el dispositivo en modo emparejamiento.", "Scanning for devices... put your device in pairing mode.")
                            : Core.I18n.tr("No se detectaron dispositivos cercanos.", "No nearby devices found.")
                    }

                    Repeater {
                        model: root.bt.nearbyDevices

                        Rectangle {
                            id: nearbyCard
                            required property var modelData
                            readonly property bool isBusy: root.bt.busyMac === modelData.mac || modelData.pairing

                            Layout.fillWidth: true
                            implicitHeight: nearbyRow.implicitHeight + root.s(24)
                            radius: root.s(18)
                            antialiasing: true
                            color: nearbyHover.containsMouse ? Theme.surfaceHover : Theme.surface

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            MouseArea {
                                id: nearbyHover
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.NoButton
                            }

                            RowLayout {
                                id: nearbyRow
                                anchors.fill: parent
                                anchors.topMargin: root.s(12)
                                anchors.bottomMargin: root.s(12)
                                anchors.leftMargin: root.s(14)
                                anchors.rightMargin: root.s(14)
                                spacing: root.s(12)

                                Rectangle {
                                    readonly property int iconSz: root.s(38)
                                    Layout.preferredWidth: iconSz
                                    Layout.preferredHeight: iconSz
                                    radius: Math.round(iconSz / 2)
                                    antialiasing: true
                                    color: Theme.border

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.bt.glyphForType(nearbyCard.modelData.iconType)
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(17)
                                        font.italic: false
                                        color: Theme.fg
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: nearbyCard.modelData.name
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(13)
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: Theme.fg
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: nearbyCard.isBusy
                                            ? Core.I18n.tr("Emparejando...", "Pairing...")
                                            : Core.I18n.tr("Disponible", "Available")
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(11)
                                        font.italic: false
                                        color: Theme.fgMuted
                                    }
                                }

                                Rectangle {
                                    readonly property int btnH: root.s(30)
                                    implicitWidth: pairBtnTxt.implicitWidth + root.s(28)
                                    implicitHeight: btnH
                                    radius: Math.round(btnH / 2)
                                    antialiasing: true
                                    color: nearbyCard.isBusy
                                        ? Theme.surface
                                        : (pairBtnMouse.containsMouse ? Qt.lighter(Theme.border, 1.25) : Theme.border)
                                    opacity: nearbyCard.isBusy ? 0.65 : 1.0

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: pairBtnTxt
                                        anchors.centerIn: parent
                                        text: nearbyCard.isBusy ? "..." : Core.I18n.tr("Emparejar", "Pair")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(12)
                                        font.weight: Font.DemiBold
                                        font.italic: false
                                        color: nearbyCard.isBusy ? Theme.fgMuted : Theme.accent
                                    }

                                    MouseArea {
                                        id: pairBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !nearbyCard.isBusy
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.bt.pairAndConnect(nearbyCard.modelData.mac)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
