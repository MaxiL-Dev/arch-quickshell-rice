import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root

    property string label: ""
    property string description: ""
    property real value: 0
    property real minVal: 0
    property real maxVal: 100
    property real stepSize: 1
    property string unit: ""
    property string valueText: ""
    property bool interactive: true

    signal moved(real newValue)

    readonly property real span: Math.max(0.0001, maxVal - minVal)
    readonly property real ratio: Math.max(0.0, Math.min(1.0, (value - minVal) / span))
    readonly property string formattedValue: {
        if (valueText !== "") return valueText
        const v = stepSize >= 1 ? Math.round(value) : Math.round(value * 10) / 10
        return unit !== "" ? (v + " " + unit) : String(v)
    }

    Layout.fillWidth: true
    implicitHeight: contentCol.implicitHeight + 22
    opacity: interactive ? 1.0 : 0.48

    // Automatic 1px hairline divider for rows after the first visible row in SettingsGroup
    Rectangle {
        visible: root.y > 1
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        height: 1
        color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.08)
    }

    ColumnLayout {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.label
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    font.italic: false
                    color: Theme.colors.fg
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.description !== ""
                    text: root.description
                    wrapMode: Text.WordWrap
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.italic: false
                    color: Theme.colors.fgMuted
                }
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: root.formattedValue
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
                font.italic: false
                color: Theme.colors.fgMuted
            }
        }

        // Full-width thin slider track (4px) + 14x14px circular thumb
        Item {
            id: sliderHit
            Layout.fillWidth: true
            implicitHeight: 20

            readonly property real usableWidth: Math.max(1, width - thumb.width)

            Rectangle {
                id: track
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                height: 4
                radius: 2
                color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.max(0, Math.min(parent.width, thumb.x + thumb.width / 2))
                    radius: 2
                    color: Theme.colors.accent
                }
            }

            Rectangle {
                id: thumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(root.ratio * sliderHit.usableWidth)
                color: Theme.colors.fg
                scale: (dragMouse.pressed || dragMouse.containsMouse) && !Config.reducedMotion ? 1.12 : 1.0

                Behavior on x {
                    enabled: !dragMouse.pressed && !Config.reducedMotion
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }

                Behavior on scale {
                    enabled: !Config.reducedMotion
                    NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: dragMouse
                anchors.fill: parent
                enabled: root.interactive
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                function commitPosition(mx) {
                    const clampedX = Math.max(0, Math.min(sliderHit.usableWidth, mx - thumb.width / 2))
                    const nextRatio = clampedX / sliderHit.usableWidth
                    const raw = root.minVal + nextRatio * root.span
                    const stepped = root.stepSize > 0
                        ? Math.round(raw / root.stepSize) * root.stepSize
                        : raw
                    const rounded = Math.round(stepped * 1000) / 1000
                    const clampedVal = Math.max(root.minVal, Math.min(root.maxVal, rounded))
                    root.moved(clampedVal)
                }

                onPressed: (mouse) => commitPosition(mouse.x)
                onPositionChanged: (mouse) => {
                    if (pressed) commitPosition(mouse.x)
                }
                onWheel: (wheel) => {
                    const step = root.stepSize > 0 ? root.stepSize : root.span / 20
                    const delta = wheel.angleDelta.y > 0 ? step : -step
                    const rounded = Math.round((root.value + delta) * 1000) / 1000
                    const nextVal = Math.max(root.minVal, Math.min(root.maxVal, rounded))
                    root.moved(nextVal)
                }
            }
        }
    }
}
