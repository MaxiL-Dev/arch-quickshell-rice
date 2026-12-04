import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

FocusScope {
    id: root

    signal backRequested()

    clip: true
    readonly property var net: Services.NetworkService
    property string passwordTargetSsid: ""
    readonly property var availableNetworks: net.availableNetworks || []
    property var _activePwInput: null

    function focusInput() {
        if (passwordTargetSsid !== "" && _activePwInput) {
            Qt.callLater(() => {
                if (passwordTargetSsid !== "" && _activePwInput && _activePwInput.visible) {
                    _activePwInput.forceActiveFocus()
                }
            })
        }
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
        Core.ShellState.textInputFocused = true
    }

    function closePasswordPrompt() {
        passwordTargetSsid = ""
        _activePwInput = null
        Core.ShellState.textInputFocused = false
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
        Core.ShellState.textInputFocused = false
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
                color: backBtnMouse.containsMouse ? Theme.border : Theme.surfaceHover

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅁"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 15
                    color: Theme.fg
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
                color: Theme.fg
            }

            // Pill toggle switch (44x24, radius: 12)
            Rectangle {
                id: wifiSwitch
                readonly property bool isOn: root.net.hasWifiDevice && root.net.wifiEnabled

                implicitWidth: 44
                implicitHeight: 24
                radius: 12
                color: isOn ? Theme.accent : Theme.border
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
                    color: wifiSwitch.isOn ? Theme.accentFg : Theme.fgMuted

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
            color: Theme.surface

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
                    color: Theme.accent

                    WifiArcIcon {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        bars: root.net.wifiBars
                        activeColor: Theme.accentFg
                        inactiveColor: Qt.rgba(Theme.accentFg.r, Theme.accentFg.g, Theme.accentFg.b, 0.28)
                        dotColor: Theme.accentFg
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
                        color: Theme.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Conectado · "
                            + (root.net.connectedSecurity !== "" ? root.net.connectedSecurity : "Segura")
                            + " · " + root.net.connectedSignal + "% señal"
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.fgMuted
                    }
                }

                Rectangle {
                    implicitWidth: discTxt.implicitWidth + 28
                    implicitHeight: 30
                    radius: 15
                    color: discMouse.containsMouse ? Qt.lighter(Theme.border, 1.25) : Theme.border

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
                        color: Theme.fg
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
            color: Theme.surface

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
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)

                    Text {
                        anchors.centerIn: parent
                        text: "󰈀"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 18
                        color: Theme.accent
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
                        color: Theme.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Conectado · Cableado"
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.fgMuted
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
            color: Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.16)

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
                color: Theme.urgent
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
                color: Theme.fgMuted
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
                    color: Theme.accent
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
                    color: Theme.fgMuted
                }
            }

            // Refresh button when idle
            Rectangle {
                visible: !root.net.scanning
                implicitWidth: refreshRow.implicitWidth + 14
                implicitHeight: 22
                radius: 11
                color: refreshMouse.containsMouse ? Theme.surfaceHover : "transparent"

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
                        color: refreshMouse.containsMouse ? Theme.fg : Theme.fgMuted
                    }

                    Text {
                        text: "Actualizar"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: refreshMouse.containsMouse ? Theme.fg : Theme.fgMuted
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
            implicitHeight: 136
            visible: !root.net.hasWifiDevice || !root.net.wifiEnabled
            radius: 18
            color: Theme.surface

            Column {
                anchors.centerIn: parent
                width: parent.width - 32
                spacing: 6

                WifiArcIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 22
                    height: 22
                    bars: -1
                    activeColor: Theme.fgMuted
                    inactiveColor: Qt.rgba(Theme.fgMuted.r, Theme.fgMuted.g, Theme.fgMuted.b, 0.35)
                    dotColor: Theme.fgMuted
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.net.hasWifiDevice ? "Wi-Fi desactivado" : "Sin adaptador Wi-Fi disponible"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.fg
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
                    color: Theme.fgMuted
                }
            }
        }

        // Empty state when Wi-Fi is enabled but no other networks were found
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 84
            visible: root.net.hasWifiDevice && root.net.wifiEnabled && root.availableNetworks.length === 0
            radius: 18
            color: Theme.surface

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
                color: Theme.fgMuted
            }
        }

        // Top-alignment spacer for short/empty states inside fixed 494px panel
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.net.hasWifiDevice || !root.net.wifiEnabled || root.availableNetworks.length === 0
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
                color: (rowHover.containsMouse || pwOpen) ? Theme.surfaceHover : Theme.surface

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                onPwOpenChanged: {
                    if (pwOpen) {
                        pwInput.text = ""
                        root._activePwInput = pwInput
                        Qt.callLater(() => {
                            if (typeof netCard !== "undefined" && netCard !== null && netCard.pwOpen && pwSection.visible) {
                                pwInput.forceActiveFocus()
                            }
                        })
                    } else {
                        if (root._activePwInput === pwInput) {
                            root._activePwInput = null
                        }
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
                            activeColor: Theme.fg
                            inactiveColor: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.25)
                            dotColor: Theme.fg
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
                                color: Theme.fg
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.net.formatSecurity(netCard.modelData.security)
                                    + " · " + netCard.modelData.signal + "% señal"
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.fgMuted
                            }
                        }

                        Text {
                            visible: netCard.secured
                            text: "󰌾"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 12
                            color: Theme.fgMuted
                        }

                        Rectangle {
                            visible: !netCard.pwOpen
                            implicitWidth: connTxt.implicitWidth + 20
                            implicitHeight: 28
                            radius: 14
                            color: netCard.isConnecting
                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                                : (connMouse.containsMouse ? Qt.lighter(Theme.border, 1.25) : Theme.border)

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
                                color: netCard.isConnecting ? Theme.accent : Theme.fg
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

                        onVisibleChanged: {
                            if (visible && netCard.pwOpen) {
                                Qt.callLater(() => {
                                    if (typeof netCard !== "undefined" && netCard !== null && netCard.pwOpen) {
                                        pwInput.forceActiveFocus()
                                    }
                                })
                            }
                        }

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
                                color: Theme.trackBg
                                border.width: 1
                                border.color: pwInput.activeFocus ? Theme.accent : Theme.border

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
                                    color: Theme.fgMuted
                                }

                                TextInput {
                                    id: pwInput
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    focus: netCard.pwOpen
                                    echoMode: TextInput.Password
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: Theme.fg
                                    selectionColor: Theme.accent
                                    selectedTextColor: Theme.accentFg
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
                                    color: cancelMouse.containsMouse ? Qt.lighter(Theme.border, 1.25) : Theme.border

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
                                        color: Theme.fg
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
                                        ? (submitMouse.containsMouse ? Qt.lighter(Theme.accent, 1.12) : Theme.accent)
                                        : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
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
                                        color: canSubmit ? Theme.accentFg : Theme.fgMuted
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
