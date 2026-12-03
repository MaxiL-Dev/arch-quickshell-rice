import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services

Item {
    id: root

    signal backRequested()

    readonly property var bt: Services.BluetoothService

    readonly property int desiredContentHeight: {
        let h = 28 + 12 // Header + top spacing
        if (!bt.available || !bt.powered) {
            h += 140
            return h
        }
        // Guardados section
        h += 20 + 8
        const savedCount = bt.pairedDevices.length
        h += savedCount > 0 ? (savedCount * 62 + Math.max(0, savedCount - 1) * 8) : 52
        h += 14
        // Cercanos section
        h += 20 + 8
        const nearbyCount = bt.nearbyDevices.length
        h += nearbyCount > 0 ? (nearbyCount * 62 + Math.max(0, nearbyCount - 1) * 8) : 44
        return h
    }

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
        spacing: 12

        // Top header: < button + "Bluetooth" title + pill toggle switch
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
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: "#EAE3D2"
            }

            // Pill toggle switch (44x24, radius: 12)
            Rectangle {
                id: btSwitch
                readonly property bool isOn: root.bt.available && root.bt.powered

                implicitWidth: 44
                implicitHeight: 24
                radius: 12
                color: isOn ? "#4FD1A5" : "#262523"
                opacity: root.bt.available ? 1.0 : 0.45

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    width: 18
                    height: 18
                    radius: 9
                    y: 3
                    x: btSwitch.isOn ? (parent.width - width - 3) : 3
                    color: btSwitch.isOn ? "#000000" : "#9C968B"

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
            Layout.fillHeight: true
            visible: !root.bt.available || !root.bt.powered
            radius: 18
            color: "#161514"

            Column {
                anchors.centerIn: parent
                width: parent.width - 32
                spacing: 6

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰂲"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 22
                    color: "#9C968B"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: !root.bt.available ? "Sin adaptador Bluetooth disponible" : "Bluetooth desactivado"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: "#EAE3D2"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: !root.bt.available
                        ? "No se detectó hardware ni servicio Bluetooth activo."
                        : "Activá el interruptor para conectar dispositivos."
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: "#9C968B"
                }
            }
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
                spacing: 14

                // Section 1: Guardados
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "Guardados"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: "#9C968B"
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: root.bt.pairedDevices.length === 0
                        implicitHeight: 52
                        radius: 18
                        color: "#161514"

                        Text {
                            anchors.centerIn: parent
                            text: "Sin dispositivos guardados"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: "#7A766F"
                        }
                    }

                    Repeater {
                        model: root.bt.pairedDevices

                        Rectangle {
                            id: savedCard
                            required property var modelData
                            readonly property bool isBusy: root.bt.busyMac === modelData.mac || modelData.connecting

                            Layout.fillWidth: true
                            implicitHeight: savedRow.implicitHeight + 24
                            radius: 18
                            color: savedHover.containsMouse ? "#1F1E1C" : "#161514"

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
                                anchors.topMargin: 12
                                anchors.bottomMargin: 12
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 12

                                Rectangle {
                                    Layout.preferredWidth: 38
                                    Layout.preferredHeight: 38
                                    radius: 19
                                    color: savedCard.modelData.connected ? "#4FD1A5" : "#262523"

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.bt.glyphForType(savedCard.modelData.iconType)
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 17
                                        color: savedCard.modelData.connected ? "#000000" : "#EAE3D2"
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
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: "#EAE3D2"
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        color: "#9C968B"
                                        text: {
                                            if (savedCard.isBusy) return "Conectando..."
                                            if (savedCard.modelData.connected) {
                                                return savedCard.modelData.battery >= 0
                                                    ? ("Conectado · " + savedCard.modelData.battery + "%")
                                                    : "Conectado"
                                            }
                                            return "Guardado"
                                        }
                                    }
                                }

                                Rectangle {
                                    implicitWidth: savedActionTxt.implicitWidth + 28
                                    implicitHeight: 30
                                    radius: 15
                                    color: savedCard.isBusy
                                        ? "#1E1D1B"
                                        : (savedActionMouse.containsMouse ? "#32302D" : "#262523")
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
                                            return savedCard.modelData.connected ? "Desconectar" : "Conectar"
                                        }
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: savedCard.modelData.connected ? Font.Medium : Font.DemiBold
                                        color: {
                                            if (savedCard.isBusy) return "#9C968B"
                                            return savedCard.modelData.connected ? "#EAE3D2" : "#4FD1A5"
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
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: "Cercanos"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: "#9C968B"
                        }

                        RowLayout {
                            visible: root.bt.scanning
                            spacing: 6

                            Rectangle {
                                id: btScanDot
                                Layout.preferredWidth: 6
                                Layout.preferredHeight: 6
                                radius: 3
                                color: "#4FD1A5"
                                opacity: 1.0

                                SequentialAnimation on opacity {
                                    running: btScanDot.visible && !Config.reducedMotion
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 0.35; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 1.0; to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                                }
                            }

                            Text {
                                text: "Escaneando"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: "#9C968B"
                            }
                        }

                        Rectangle {
                            visible: !root.bt.scanning
                            implicitWidth: btRefreshRow.implicitWidth + 14
                            implicitHeight: 22
                            radius: 11
                            color: btRefreshMouse.containsMouse ? "#1E1D1B" : "transparent"

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            RowLayout {
                                id: btRefreshRow
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    text: "󰑐"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 12
                                    color: btRefreshMouse.containsMouse ? "#EAE3D2" : "#9C968B"
                                }

                                Text {
                                    text: "Actualizar"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: btRefreshMouse.containsMouse ? "#EAE3D2" : "#9C968B"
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
                        font.pixelSize: 11
                        color: "#7A766F"
                        text: root.bt.scanning
                            ? "Buscando dispositivos... poné el dispositivo en modo emparejamiento."
                            : "No se detectaron dispositivos cercanos."
                    }

                    Repeater {
                        model: root.bt.nearbyDevices

                        Rectangle {
                            id: nearbyCard
                            required property var modelData
                            readonly property bool isBusy: root.bt.busyMac === modelData.mac || modelData.pairing

                            Layout.fillWidth: true
                            implicitHeight: nearbyRow.implicitHeight + 24
                            radius: 18
                            color: nearbyHover.containsMouse ? "#1F1E1C" : "#161514"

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
                                anchors.topMargin: 12
                                anchors.bottomMargin: 12
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 12

                                Rectangle {
                                    Layout.preferredWidth: 38
                                    Layout.preferredHeight: 38
                                    radius: 19
                                    color: "#262523"

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.bt.glyphForType(nearbyCard.modelData.iconType)
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 17
                                        color: "#EAE3D2"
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
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: "#EAE3D2"
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: nearbyCard.isBusy ? "Emparejando..." : "Disponible"
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        color: "#9C968B"
                                    }
                                }

                                Rectangle {
                                    implicitWidth: pairBtnTxt.implicitWidth + 28
                                    implicitHeight: 30
                                    radius: 15
                                    color: nearbyCard.isBusy
                                        ? "#1E1D1B"
                                        : (pairBtnMouse.containsMouse ? "#32302D" : "#262523")
                                    opacity: nearbyCard.isBusy ? 0.65 : 1.0

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: pairBtnTxt
                                        anchors.centerIn: parent
                                        text: nearbyCard.isBusy ? "..." : "Emparejar"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        color: nearbyCard.isBusy ? "#9C968B" : "#4FD1A5"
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
