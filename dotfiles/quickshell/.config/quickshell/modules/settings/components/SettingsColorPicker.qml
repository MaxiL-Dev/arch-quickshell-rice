import QtQuick
import QtQuick.Layouts
import qs.config

ColumnLayout {
    id: root

    property string colorHex: "#4FD1A5"
    property var swatches: []
    property bool showAutoButton: false
    property bool isAuto: false
    property string autoLabel: "Auto"

    signal colorPicked(string hex)
    signal autoRequested()

    property real hue: 0.44
    property real sat: 0.62
    property real val: 0.82
    property bool _internalUpdate: false

    spacing: 8

    function _clamp01(v) {
        return Math.max(0.0, Math.min(1.0, Number(v) || 0.0))
    }

    function _normalizeHex(hex) {
        const s = String(hex || "").trim()
        if (/^#[0-9A-Fa-f]{6}$/.test(s)) return s.toUpperCase()
        if (/^[0-9A-Fa-f]{6}$/.test(s)) return "#" + s.toUpperCase()
        return ""
    }

    function _hsvToHex(h, s, v) {
        const hh = ((h % 1) + 1) % 1
        const ss = _clamp01(s)
        const vv = _clamp01(v)
        const i = Math.floor(hh * 6)
        const f = hh * 6 - i
        const p = vv * (1 - ss)
        const q = vv * (1 - f * ss)
        const t = vv * (1 - (1 - f) * ss)
        let r = 0, g = 0, b = 0
        switch (i % 6) {
        case 0: r = vv; g = t; b = p; break
        case 1: r = q; g = vv; b = p; break
        case 2: r = p; g = vv; b = t; break
        case 3: r = p; g = q; b = vv; break
        case 4: r = t; g = p; b = vv; break
        case 5: r = vv; g = p; b = q; break
        }
        const rr = Math.max(0, Math.min(255, Math.round(r * 255))).toString(16).padStart(2, "0")
        const gg = Math.max(0, Math.min(255, Math.round(g * 255))).toString(16).padStart(2, "0")
        const bb = Math.max(0, Math.min(255, Math.round(b * 255))).toString(16).padStart(2, "0")
        return ("#" + rr + gg + bb).toUpperCase()
    }

    function _hexToRgbText(hex) {
        const h = _normalizeHex(hex)
        if (h === "") return ""
        const r = parseInt(h.slice(1, 3), 16)
        const g = parseInt(h.slice(3, 5), 16)
        const b = parseInt(h.slice(5, 7), 16)
        return r + ", " + g + ", " + b
    }

    function syncFromHex(hex) {
        const h = _normalizeHex(hex)
        if (h === "") return
        const r = parseInt(h.slice(1, 3), 16) / 255.0
        const g = parseInt(h.slice(3, 5), 16) / 255.0
        const b = parseInt(h.slice(5, 7), 16) / 255.0
        const maxC = Math.max(r, g, b)
        const minC = Math.min(r, g, b)
        const d = maxC - minC

        _internalUpdate = true
        if (d > 0.0001) {
            let nextH = 0
            if (maxC === r) nextH = ((g - b) / d + (g < b ? 6 : 0)) / 6.0
            else if (maxC === g) nextH = ((b - r) / d + 2) / 6.0
            else nextH = ((r - g) / d + 4) / 6.0
            root.hue = _clamp01(nextH)
        }
        root.sat = maxC > 0.0001 ? _clamp01(d / maxC) : 0.0
        root.val = _clamp01(maxC)
        if (hexInput.text.toUpperCase() !== h) {
            hexInput.text = h
        }
        _internalUpdate = false
    }

    function _emitFromHsv() {
        const nextHex = _hsvToHex(root.hue, root.sat, root.val)
        _internalUpdate = true
        if (hexInput.text.toUpperCase() !== nextHex) {
            hexInput.text = nextHex
        }
        _internalUpdate = false
        root.colorPicked(nextHex)
    }

    onColorHexChanged: {
        if (!_internalUpdate) {
            syncFromHex(colorHex)
        }
    }

    Component.onCompleted: syncFromHex(colorHex)

    // 2D Saturation / Value canvas (pure QtQuick gradients, software-renderer safe)
    Rectangle {
        id: svBox
        Layout.fillWidth: true
        implicitHeight: 112
        radius: 10
        clip: true
        antialiasing: true
        color: Qt.hsva(root.hue, 1.0, 1.0, 1.0)
        border.width: 1
        border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)

        // Horizontal white -> transparent (saturation)
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 9
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#FFFFFFFF" }
                GradientStop { position: 1.0; color: "#00FFFFFF" }
            }
        }

        // Vertical transparent -> black (value)
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 9
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#00000000" }
                GradientStop { position: 1.0; color: "#FF000000" }
            }
        }

        // Reticle
        Rectangle {
            x: Math.round(root.sat * svBox.width) - width / 2
            y: Math.round((1.0 - root.val) * svBox.height) - height / 2
            width: 14
            height: 14
            radius: 7
            antialiasing: true
            color: "transparent"
            border.width: 2
            border.color: "#FFFFFF"

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: 5
                antialiasing: true
                color: root._hsvToHex(root.hue, root.sat, root.val)
                border.width: 1
                border.color: "#000000"
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton

            function pick(mx, my) {
                if (svBox.width <= 0 || svBox.height <= 0) return
                root.sat = root._clamp01(mx / svBox.width)
                root.val = root._clamp01(1.0 - (my / svBox.height))
                root._emitFromHsv()
            }

            onPressed: (mouse) => pick(mouse.x, mouse.y)
            onPositionChanged: (mouse) => { if (pressed) pick(mouse.x, mouse.y) }
        }
    }

    // Horizontal Hue spectrum slider
    Item {
        id: hueTrack
        Layout.fillWidth: true
        implicitHeight: 18

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 12
            radius: 6
            antialiasing: true
            border.width: 1
            border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.000; color: "#FF0000" }
                GradientStop { position: 0.167; color: "#FFFF00" }
                GradientStop { position: 0.333; color: "#00FF00" }
                GradientStop { position: 0.500; color: "#00FFFF" }
                GradientStop { position: 0.667; color: "#0000FF" }
                GradientStop { position: 0.833; color: "#FF00FF" }
                GradientStop { position: 1.000; color: "#FF0000" }
            }
        }

        Rectangle {
            x: Math.max(0, Math.min(hueTrack.width - width, Math.round(root.hue * hueTrack.width - width / 2)))
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            antialiasing: true
            color: Qt.hsva(root.hue, 1.0, 1.0, 1.0)
            border.width: 2
            border.color: "#FFFFFF"
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton

            function pickHue(mx) {
                if (hueTrack.width <= 0) return
                root.hue = Math.max(0.0, Math.min(0.999, mx / hueTrack.width))
                root._emitFromHsv()
            }

            onPressed: (mouse) => pickHue(mouse.x)
            onPositionChanged: (mouse) => { if (pressed) pickHue(mouse.x) }
        }
    }

    // Swatch preview + Hex input + RGB readout + optional Auto button
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            width: 26
            height: 26
            radius: 8
            antialiasing: true
            color: root._normalizeHex(root.colorHex) || root._hsvToHex(root.hue, root.sat, root.val)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.25)
        }

        Rectangle {
            implicitWidth: 94
            implicitHeight: 28
            radius: 8
            antialiasing: true
            color: Theme.colors.surface
            border.width: 1
            border.color: hexInput.activeFocus
                ? Theme.colors.accent
                : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)

            TextInput {
                id: hexInput
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                text: root.colorHex
                maximumLength: 7
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.italic: false
                color: Theme.colors.fg
                selectionColor: Theme.colors.accent
                selectedTextColor: Theme.colors.accentFg
                clip: true

                onTextChanged: {
                    if (root._internalUpdate) return
                    const norm = root._normalizeHex(text)
                    if (norm !== "") {
                        root.syncFromHex(norm)
                        root.colorPicked(norm)
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "RGB " + root._hexToRgbText(root._normalizeHex(root.colorHex) || root._hsvToHex(root.hue, root.sat, root.val))
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.italic: false
            color: Theme.colors.fgMuted
        }

        Rectangle {
            visible: root.showAutoButton
            implicitWidth: autoBtnTxt.implicitWidth + 16
            implicitHeight: 26
            radius: 7
            antialiasing: true
            color: root.isAuto
                ? Theme.colors.accent
                : (autoBtnMouse.containsMouse
                    ? Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.16)
                    : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08))

            Text {
                id: autoBtnTxt
                anchors.centerIn: parent
                text: root.autoLabel
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: root.isAuto ? Font.DemiBold : Font.Medium
                font.italic: false
                color: root.isAuto ? Theme.colors.accentFg : Theme.colors.fg
            }

            MouseArea {
                id: autoBtnMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                cursorShape: Qt.PointingHandCursor
                onClicked: root.autoRequested()
            }
        }
    }

    // Optional curated swatches strip
    Flow {
        visible: root.swatches && root.swatches.length > 0
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: root.swatches

            Rectangle {
                id: swItem
                required property string modelData
                readonly property bool sel: root._normalizeHex(root.colorHex) === root._normalizeHex(modelData)
                width: 20
                height: 20
                radius: 10
                antialiasing: true
                color: modelData
                border.width: sel ? 2 : 1
                border.color: sel ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.18)

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const norm = root._normalizeHex(swItem.modelData)
                        if (norm !== "") {
                            root.syncFromHex(norm)
                            root.colorPicked(norm)
                        }
                    }
                }
            }
        }
    }
}
