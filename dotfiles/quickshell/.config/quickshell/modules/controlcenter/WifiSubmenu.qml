import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

FocusScope {
    id: root

    signal backRequested()

    property real uiScale: 1.0
    function s(px) { return Math.round(px * uiScale) }
    function sf(px) { return Math.max(9, Math.round(px * uiScale)) }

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
        spacing: root.s(12)

        // Top header: < button + "Wi-Fi" title + pill toggle switch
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
                        root.closePasswordPrompt()
                        root.backRequested()
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Wi-Fi"
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(15)
                font.weight: Font.DemiBold
                font.italic: false
                color: Theme.fg
            }

            // Pill toggle switch (scaled proportionally)
            Rectangle {
                id: wifiSwitch
                readonly property bool isOn: root.net.hasWifiDevice && root.net.wifiEnabled
                readonly property int swW: root.s(44)
                readonly property int swH: root.s(24)
                readonly property int thumbSz: root.s(18)
                readonly property int thumbPad: Math.round((swH - thumbSz) / 2)

                implicitWidth: swW
                implicitHeight: swH
                radius: Math.round(swH / 2)
                antialiasing: true
                color: isOn ? Theme.accent : Theme.border
                opacity: root.net.hasWifiDevice ? 1.0 : 0.45

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    width: wifiSwitch.thumbSz
                    height: wifiSwitch.thumbSz
                    radius: Math.round(wifiSwitch.thumbSz / 2)
                    antialiasing: true
                    y: wifiSwitch.thumbPad
                    x: wifiSwitch.isOn ? (parent.width - width - wifiSwitch.thumbPad) : wifiSwitch.thumbPad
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
            implicitHeight: connCardRow.implicitHeight + root.s(24)
            radius: root.s(18)
            antialiasing: true
            color: Theme.surface

            RowLayout {
                id: connCardRow
                anchors.fill: parent
                anchors.topMargin: root.s(12)
                anchors.bottomMargin: root.s(12)
                anchors.leftMargin: root.s(14)
                anchors.rightMargin: root.s(14)
                spacing: root.s(12)

                Rectangle {
                    readonly property int iconSz: root.s(40)
                    Layout.preferredWidth: iconSz
                    Layout.preferredHeight: iconSz
                    radius: Math.round(iconSz / 2)
                    antialiasing: true
                    color: Theme.accent

                    WifiArcIcon {
                        anchors.centerIn: parent
                        width: root.s(18)
                        height: root.s(18)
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
                        font.pixelSize: root.sf(13)
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: Theme.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Core.I18n.tr("Conectado · ", "Connected · ")
                            + (root.net.connectedSecurity !== "" ? root.net.connectedSecurity : Core.I18n.tr("Segura", "Secured"))
                            + " · " + root.net.connectedSignal + Core.I18n.tr("% señal", "% signal")
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(11)
                        font.italic: false
                        color: Theme.fgMuted
                    }
                }

                Rectangle {
                    readonly property int btnH: root.s(30)
                    implicitWidth: discTxt.implicitWidth + root.s(28)
                    implicitHeight: btnH
                    radius: Math.round(btnH / 2)
                    antialiasing: true
                    color: discMouse.containsMouse ? Qt.lighter(Theme.border, 1.25) : Theme.border

                    Behavior on color {
                        enabled: !Config.reducedMotion
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: discTxt
                        anchors.centerIn: parent
                        text: Core.I18n.tr("Desconectar", "Disconnect")
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(12)
                        font.weight: Font.Medium
                        font.italic: false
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
            implicitHeight: wiredRow.implicitHeight + root.s(24)
            radius: root.s(18)
            antialiasing: true
            color: Theme.surface

            RowLayout {
                id: wiredRow
                anchors.fill: parent
                anchors.topMargin: root.s(12)
                anchors.bottomMargin: root.s(12)
                anchors.leftMargin: root.s(14)
                anchors.rightMargin: root.s(14)
                spacing: root.s(12)

                Rectangle {
                    readonly property int iconSz: root.s(40)
                    Layout.preferredWidth: iconSz
                    Layout.preferredHeight: iconSz
                    radius: Math.round(iconSz / 2)
                    antialiasing: true
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)

                    Text {
                        anchors.centerIn: parent
                        text: "󰈀"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: root.sf(18)
                        font.italic: false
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
                        font.pixelSize: root.sf(13)
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: Theme.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Core.I18n.tr("Conectado · Cableado", "Connected · Wired")
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(11)
                        font.italic: false
                        color: Theme.fgMuted
                    }
                }
            }
        }

        // Error banner
        Rectangle {
            Layout.fillWidth: true
            visible: root.net.lastError !== ""
            implicitHeight: errTxt.implicitHeight + root.s(14)
            radius: root.s(12)
            antialiasing: true
            color: Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.16)

            Text {
                id: errTxt
                anchors.fill: parent
                anchors.topMargin: root.s(7)
                anchors.bottomMargin: root.s(7)
                anchors.leftMargin: root.s(12)
                anchors.rightMargin: root.s(12)
                text: root.net.lastError
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(11)
                font.italic: false
                color: Theme.urgent
            }
        }

        // Available networks section header
        RowLayout {
            Layout.fillWidth: true
            visible: root.net.hasWifiDevice && root.net.wifiEnabled
            spacing: root.s(8)

            Text {
                Layout.fillWidth: true
                text: Core.I18n.tr("Redes", "Networks")
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(12)
                font.weight: Font.Medium
                font.italic: false
                color: Theme.fgMuted
            }

            // Scanning pulse indicator
            RowLayout {
                visible: root.net.scanning
                spacing: root.s(6)

                Rectangle {
                    id: scanDot
                    readonly property int dotSz: Math.max(4, root.s(6))
                    width: dotSz
                    height: dotSz
                    radius: dotSz / 2
                    antialiasing: true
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
                    text: Core.I18n.tr("Escaneando", "Scanning")
                    font.family: Theme.fontFamily
                    font.pixelSize: root.sf(11)
                    font.italic: false
                    color: Theme.fgMuted
                }
            }

            // Refresh button when idle
            Rectangle {
                visible: !root.net.scanning
                readonly property int btnH: root.s(22)
                implicitWidth: refreshRow.implicitWidth + root.s(14)
                implicitHeight: btnH
                radius: Math.round(btnH / 2)
                antialiasing: true
                color: refreshMouse.containsMouse ? Theme.surfaceHover : "transparent"

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                RowLayout {
                    id: refreshRow
                    anchors.centerIn: parent
                    spacing: root.s(4)

                    Text {
                        text: "󰑐"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: root.sf(12)
                        font.italic: false
                        color: refreshMouse.containsMouse ? Theme.fg : Theme.fgMuted
                    }

                    Text {
                        text: Core.I18n.tr("Actualizar", "Refresh")
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(11)
                        font.italic: false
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
            implicitHeight: root.s(136)
            visible: !root.net.hasWifiDevice || !root.net.wifiEnabled
            radius: root.s(18)
            antialiasing: true
            color: Theme.surface

            Column {
                anchors.centerIn: parent
                width: parent.width - root.s(32)
                spacing: root.s(6)

                WifiArcIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: root.s(22)
                    height: root.s(22)
                    bars: -1
                    activeColor: Theme.fgMuted
                    inactiveColor: Qt.rgba(Theme.fgMuted.r, Theme.fgMuted.g, Theme.fgMuted.b, 0.35)
                    dotColor: Theme.fgMuted
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.net.hasWifiDevice
                        ? Core.I18n.tr("Wi-Fi desactivado", "Wi-Fi off")
                        : Core.I18n.tr("Sin adaptador Wi-Fi disponible", "No Wi-Fi adapter available")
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
                    text: root.net.hasWifiDevice
                        ? Core.I18n.tr("Activá el interruptor para buscar redes cercanas.", "Turn on the switch to scan for nearby networks.")
                        : Core.I18n.tr("Este equipo no tiene interfaz inalámbrica disponible.", "This device has no wireless interface available.")
                    font.family: Theme.fontFamily
                    font.pixelSize: root.sf(11)
                    font.italic: false
                    color: Theme.fgMuted
                }
            }
        }

        // Empty state when Wi-Fi is enabled but no other networks were found
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: root.s(84)
            visible: root.net.hasWifiDevice && root.net.wifiEnabled && root.availableNetworks.length === 0
            radius: root.s(18)
            antialiasing: true
            color: Theme.surface

            Text {
                anchors.centerIn: parent
                width: parent.width - root.s(32)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.net.scanning
                    ? Core.I18n.tr("Buscando redes cercanas...", "Scanning for nearby networks...")
                    : (root.net.connectedSsid !== ""
                        ? Core.I18n.tr("No hay otras redes disponibles", "No other networks available")
                        : Core.I18n.tr("No se encontraron redes Wi-Fi", "No Wi-Fi networks found"))
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(12)
                font.italic: false
                color: Theme.fgMuted
            }
        }

        // Top-alignment spacer for short/empty states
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
            spacing: root.s(8)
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
                implicitHeight: cardCol.implicitHeight + root.s(20)
                radius: root.s(14)
                antialiasing: true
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
                    anchors.topMargin: root.s(10)
                    anchors.bottomMargin: root.s(10)
                    anchors.leftMargin: root.s(12)
                    anchors.rightMargin: root.s(12)
                    spacing: netCard.pwOpen ? root.s(10) : 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.s(10)

                        WifiArcIcon {
                            width: root.s(16)
                            height: root.s(16)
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
                                font.pixelSize: root.sf(13)
                                font.weight: Font.Medium
                                font.italic: false
                                color: Theme.fg
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.net.formatSecurity(netCard.modelData.security)
                                    + " · " + netCard.modelData.signal + Core.I18n.tr("% señal", "% signal")
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: root.sf(11)
                                font.italic: false
                                color: Theme.fgMuted
                            }
                        }

                        Text {
                            visible: netCard.secured
                            text: "󰌾"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: root.sf(12)
                            font.italic: false
                            color: Theme.fgMuted
                        }

                        Rectangle {
                            visible: !netCard.pwOpen
                            readonly property int btnH: root.s(28)
                            implicitWidth: connTxt.implicitWidth + root.s(20)
                            implicitHeight: btnH
                            radius: Math.round(btnH / 2)
                            antialiasing: true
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
                                text: netCard.isConnecting
                                    ? Core.I18n.tr("Conectando...", "Connecting...")
                                    : Core.I18n.tr("Conectar", "Connect")
                                font.family: Theme.fontFamily
                                font.pixelSize: root.sf(11)
                                font.weight: Font.Medium
                                font.italic: false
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
                            spacing: root.s(8)

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: root.s(34)
                                radius: root.s(10)
                                antialiasing: true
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
                                    anchors.leftMargin: root.s(10)
                                    anchors.rightMargin: root.s(10)
                                    visible: pwInput.text.length === 0
                                    text: Core.I18n.tr("Contraseña...", "Password...")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(12)
                                    font.italic: false
                                    color: Theme.fgMuted
                                }

                                TextInput {
                                    id: pwInput
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: root.s(10)
                                    anchors.rightMargin: root.s(10)
                                    focus: netCard.pwOpen
                                    echoMode: TextInput.Password
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(12)
                                    font.italic: false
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
                                spacing: root.s(8)

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    readonly property int btnH: root.s(28)
                                    implicitWidth: cancelTxt.implicitWidth + root.s(22)
                                    implicitHeight: btnH
                                    radius: Math.round(btnH / 2)
                                    antialiasing: true
                                    color: cancelMouse.containsMouse ? Qt.lighter(Theme.border, 1.25) : Theme.border

                                    Behavior on color {
                                        enabled: !Config.reducedMotion
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: cancelTxt
                                        anchors.centerIn: parent
                                        text: Core.I18n.tr("Cancelar", "Cancel")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(11)
                                        font.weight: Font.Medium
                                        font.italic: false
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
                                    readonly property int btnH: root.s(28)
                                    implicitWidth: submitTxt.implicitWidth + root.s(22)
                                    implicitHeight: btnH
                                    radius: Math.round(btnH / 2)
                                    antialiasing: true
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
                                        text: Core.I18n.tr("Conectar", "Connect")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: root.sf(11)
                                        font.weight: Font.DemiBold
                                        font.italic: false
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
