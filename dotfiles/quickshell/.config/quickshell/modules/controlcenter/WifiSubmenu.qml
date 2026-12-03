import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    signal backRequested()

    readonly property var net: Services.NetworkService
    property string passwordTargetSsid: ""
    readonly property var availableNetworks: net.availableNetworks || []

    readonly property int desiredContentHeight: {
        let h = 28 + 12 // Header + top spacing
        if (!net.hasWifiDevice) {
            if (net.ethernetConnected) h += 64 + 10
            h += 108
            return h
        }
        if (!net.wifiEnabled) {
            h += 140
            return h
        }
        if (net.isWifi && net.connectedSsid !== "") {
            h += 68 + 10
        }
        if (net.lastError !== "") {
            h += 38 + 10
        }
        h += 20 + 8 // "Redes" header + spacing
        const rows = availableNetworks.length
        if (rows === 0) {
            h += 96
        } else {
            const listH = rows * 58 + Math.max(0, rows - 1) * 8 + (passwordTargetSsid !== "" ? 84 : 0)
            h += Math.min(310, listH)
        }
        return h
    }

    function isSecured(sec) {
        return sec !== undefined && sec !== null && sec !== "" && sec !== "--"
    }

    function barsForSignal(sig) {
        if (sig >= 70) return 3
        if (sig >= 40) return 2
        if (sig >= 15) return 1
        return 0
    }

    function openPasswordPrompt(ssid) {
        passwordTargetSsid = ssid
        Core.ShellState.controlCenterInputActive = true
    }

    function closePasswordPrompt() {
        passwordTargetSsid = ""
        Core.ShellState.controlCenterInputActive = false
    }

    onVisibleChanged: {
        if (visible) {
            net.refresh()
            if (net.hasWifiDevice && net.wifiEnabled) {
                net.scan()
            }
        } else {
            closePasswordPrompt()
        }
    }

    Component.onDestruction: {
        Core.ShellState.controlCenterInputActive = false
    }

    Connections {
        target: Services.NetworkService
        function onAuthRequiredSsidChanged() {
            if (Services.NetworkService.authRequiredSsid !== "") {
                root.openPasswordPrompt(Services.NetworkService.authRequiredSsid)
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // Top header: < button + "Wi-Fi" title + pill toggle switch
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
                        root.closePasswordPrompt()
                        root.backRequested()
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Wi-Fi"
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: "#EAE3D2"
            }

            // Pill toggle switch (44x24, radius: 12)
            Rectangle {
                id: wifiSwitch
                readonly property bool isOn: root.net.hasWifiDevice && root.net.wifiEnabled

                implicitWidth: 44
                implicitHeight: 24
                radius: 12
                color: isOn ? "#4FD1A5" : "#262523"
                opacity: root.net.hasWifiDevice ? 1.0 : 0.45

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    width: 18
                    height: 18
                    radius: 9
                    y: 3
                    x: wifiSwitch.isOn ? (parent.width - width - 3) : 3
                    color: wifiSwitch.isOn ? "#000000" : "#9C968B"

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
                    enabled: root.net.hasWifiDevice
                    acceptedButtons: Qt.LeftButton
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        root.closePasswordPrompt()
                        root.net.toggleWifi()
                    }
                }
            }
        }

        // Connected Wi-Fi network card
        Rectangle {
            Layout.fillWidth: true
            visible: root.net.isWifi && root.net.connectedSsid !== ""
            implicitHeight: connCardRow.implicitHeight + 24
            radius: 18
            color: "#161514"

            RowLayout {
                id: connCardRow
                anchors.fill: parent
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 20
                    color: "#4FD1A5"

                    WifiArcIcon {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        bars: root.net.wifiBars
                        activeColor: "#000000"
                        inactiveColor: Qt.rgba(0, 0, 0, 0.28)
                        dotColor: "#000000"
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: root.net.connectedSsid
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: "#EAE3D2"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Conectado · "
                            + (root.net.connectedSecurity !== "" ? root.net.connectedSecurity : "Segura")
                            + " · " + root.net.connectedSignal + "% señal"
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: "#9C968B"
                    }
                }

                Rectangle {
                    implicitWidth: discTxt.implicitWidth + 28
                    implicitHeight: 30
                    radius: 15
                    color: discMouse.containsMouse ? "#32302D" : "#262523"

                    Behavior on color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: discTxt
                        anchors.centerIn: parent
                        text: "Desconectar"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: "#EAE3D2"
                    }

                    MouseArea {
                        id: discMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.net.disconnect()
                    }
                }
            }
        }

        // Wired Ethernet summary card when no Wi-Fi adapter exists (VM / Desktop)
        Rectangle {
            Layout.fillWidth: true
            visible: !root.net.hasWifiDevice && root.net.ethernetConnected
            implicitHeight: wiredRow.implicitHeight + 24
            radius: 18
            color: "#161514"

            RowLayout {
                id: wiredRow
                anchors.fill: parent
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 20
                    color: "#1E352F"

                    Text {
                        anchors.centerIn: parent
                        text: "󰈀"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 18
                        color: "#4FD1A5"
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: root.net.ethernetInterface !== ""
                            ? ("Ethernet (" + root.net.ethernetInterface + ")")
                            : "Ethernet"
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: "#EAE3D2"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Conectado · Cableado"
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: "#9C968B"
                    }
                }
            }
        }

        // Error banner
        Rectangle {
            Layout.fillWidth: true
            visible: root.net.lastError !== ""
            implicitHeight: errTxt.implicitHeight + 14
            radius: 12
            color: "#221616"

            Text {
                id: errTxt
                anchors.fill: parent
                anchors.topMargin: 7
                anchors.bottomMargin: 7
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                text: root.net.lastError
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: "#D96B6B"
            }
        }

        // Available networks section header
        RowLayout {
            Layout.fillWidth: true
            visible: root.net.hasWifiDevice && root.net.wifiEnabled
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Redes"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
                color: "#9C968B"
            }

            // Scanning pulse indicator
            RowLayout {
                visible: root.net.scanning
                spacing: 6

                Rectangle {
                    id: scanDot
                    width: 6
                    height: 6
                    radius: 3
                    color: "#4FD1A5"
                    opacity: 1.0

                    SequentialAnimation on opacity {
                        running: scanDot.visible && !Config.reducedMotion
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

            // Refresh button when idle
            Rectangle {
                visible: !root.net.scanning
                implicitWidth: refreshRow.implicitWidth + 14
                implicitHeight: 22
                radius: 11
                color: refreshMouse.containsMouse ? "#1E1D1B" : "transparent"

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                RowLayout {
                    id: refreshRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "󰑐"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 12
                        color: refreshMouse.containsMouse ? "#EAE3D2" : "#9C968B"
                    }

                    Text {
                        text: "Actualizar"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: refreshMouse.containsMouse ? "#EAE3D2" : "#9C968B"
                    }
                }

                MouseArea {
                    id: refreshMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.net.scan()
                }
            }
        }

        // Empty / degraded state when no Wi-Fi device or Wi-Fi disabled
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.net.hasWifiDevice || !root.net.wifiEnabled
            radius: 18
            color: "#161514"

            Column {
                anchors.centerIn: parent
                width: parent.width - 32
                spacing: 6

                WifiArcIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 22
                    height: 22
                    bars: -1
                    activeColor: "#9C968B"
                    inactiveColor: "#3A3835"
                    dotColor: "#9C968B"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.net.hasWifiDevice ? "Wi-Fi desactivado" : "Sin adaptador Wi-Fi disponible"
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
                    text: root.net.hasWifiDevice
                        ? "Activá el interruptor para buscar redes cercanas."
                        : "Este equipo no tiene interfaz inalámbrica disponible."
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: "#9C968B"
                }
            }
        }

        // Empty state when Wi-Fi is enabled but no other networks were found
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.net.hasWifiDevice && root.net.wifiEnabled && root.availableNetworks.length === 0
            radius: 18
            color: "#161514"

            Text {
                anchors.centerIn: parent
                width: parent.width - 32
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.net.scanning
                    ? "Buscando redes cercanas..."
                    : (root.net.connectedSsid !== "" ? "No hay otras redes disponibles" : "No se encontraron redes Wi-Fi")
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: "#9C968B"
            }
        }

        // Scrollable available networks list
        ListView {
            id: netList
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.net.hasWifiDevice && root.net.wifiEnabled && root.availableNetworks.length > 0
            spacing: 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.availableNetworks

            delegate: Rectangle {
                id: netCard
                required property var modelData

                readonly property bool secured: root.isSecured(modelData.security)
                readonly property bool isConnecting: root.net.connectingSsid === modelData.ssid
                readonly property bool pwOpen: root.passwordTargetSsid === modelData.ssid

                width: netList.width
                implicitHeight: cardCol.implicitHeight + 20
                radius: 14
                color: (rowHover.containsMouse || pwOpen) ? "#1F1E1C" : "#161514"

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                onPwOpenChanged: {
                    if (pwOpen) {
                        pwInput.text = ""
                        Qt.callLater(() => {
                            if (typeof netCard !== "undefined" && netCard !== null && netCard.pwOpen) {
                                pwInput.forceActiveFocus()
                            }
                        })
                    } else {
                        pwInput.text = ""
                    }
                }

                MouseArea {
                    id: rowHover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                }

                ColumnLayout {
                    id: cardCol
                    anchors.fill: parent
                    anchors.topMargin: 10
                    anchors.bottomMargin: 10
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: netCard.pwOpen ? 10 : 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        WifiArcIcon {
                            width: 16
                            height: 16
                            bars: root.barsForSignal(netCard.modelData.signal)
                            activeColor: "#EAE3D2"
                            inactiveColor: Qt.rgba(0.918, 0.890, 0.824, 0.25)
                            dotColor: "#EAE3D2"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: netCard.modelData.ssid
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: "#EAE3D2"
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.net.formatSecurity(netCard.modelData.security)
                                    + " · " + netCard.modelData.signal + "% señal"
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: "#9C968B"
                            }
                        }

                        Text {
                            visible: netCard.secured
                            text: "󰌾"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 12
                            color: "#9C968B"
                        }

                        Rectangle {
                            visible: !netCard.pwOpen
                            implicitWidth: connTxt.implicitWidth + 20
                            implicitHeight: 28
                            radius: 14
                            color: netCard.isConnecting
                                ? "#1E352F"
                                : (connMouse.containsMouse ? "#32302D" : "#262523")

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            Text {
                                id: connTxt
                                anchors.centerIn: parent
                                text: netCard.isConnecting ? "Conectando..." : "Conectar"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: netCard.isConnecting ? "#4FD1A5" : "#EAE3D2"
                            }

                            MouseArea {
                                id: connMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !netCard.isConnecting
                                acceptedButtons: Qt.LeftButton
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (netCard.secured && !root.net.isSaved(netCard.modelData.ssid)) {
                                        root.openPasswordPrompt(netCard.modelData.ssid)
                                    } else {
                                        root.closePasswordPrompt()
                                        root.net.connect(netCard.modelData.ssid, "")
                                    }
                                }
                            }
                        }
                    }

                    // Smooth inline password expansion inside the same row
                    Item {
                        id: pwSection
                        Layout.fillWidth: true
                        implicitHeight: netCard.pwOpen ? pwCol.implicitHeight : 0
                        opacity: netCard.pwOpen ? 1.0 : 0.0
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

                        ColumnLayout {
                            id: pwCol
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: 10
                                color: "#0D0D0D"
                                border.width: 1
                                border.color: pwInput.activeFocus ? "#4FD1A5" : "#262523"

                                Behavior on border.color {
                                    enabled: !Config.reducedMotion
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    visible: pwInput.text.length === 0
                                    text: "Contraseña..."
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: "#9C968B"
                                }

                                TextInput {
                                    id: pwInput
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    echoMode: TextInput.Password
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: "#EAE3D2"
                                    selectionColor: "#4FD1A5"
                                    selectedTextColor: "#000000"
                                    clip: true

                                    Keys.onPressed: (event) => {
                                        if (event.key === Qt.Key_Escape) {
                                            root.closePasswordPrompt()
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                            if (pwInput.text.length > 0) {
                                                const pw = pwInput.text
                                                root.closePasswordPrompt()
                                                root.net.connect(netCard.modelData.ssid, pw)
                                            }
                                            event.accepted = true
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    implicitWidth: cancelTxt.implicitWidth + 22
                                    implicitHeight: 28
                                    radius: 14
                                    color: cancelMouse.containsMouse ? "#32302D" : "#262523"

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: cancelTxt
                                        anchors.centerIn: parent
                                        text: "Cancelar"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: "#EAE3D2"
                                    }

                                    MouseArea {
                                        id: cancelMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.closePasswordPrompt()
                                    }
                                }

                                Rectangle {
                                    readonly property bool canSubmit: pwInput.text.length > 0
                                    implicitWidth: submitTxt.implicitWidth + 22
                                    implicitHeight: 28
                                    radius: 14
                                    color: canSubmit
                                        ? (submitMouse.containsMouse ? "#62DBB4" : "#4FD1A5")
                                        : "#1E352F"
                                    opacity: canSubmit ? 1.0 : 0.6

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: submitTxt
                                        anchors.centerIn: parent
                                        text: "Conectar"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: canSubmit ? "#000000" : "#9C968B"
                                    }

                                    MouseArea {
                                        id: submitMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: parent.canSubmit
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            const pw = pwInput.text
                                            root.closePasswordPrompt()
                                            root.net.connect(netCard.modelData.ssid, pw)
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
}
