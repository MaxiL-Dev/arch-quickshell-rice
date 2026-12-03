import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

Item {
    id: root

    property string timeText: ""
    property var weekDays: []

    function refreshClockAndWeek() {
        const now = new Date()
        timeText = Core.DateUtils.formatTime(now)

        const list = []
        for (let offset = -3; offset <= 3; offset++) {
            const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + offset)
            const absOff = Math.abs(offset)
            const colOpacity = absOff === 0 ? 1.0 : (absOff === 1 ? 0.85 : (absOff === 2 ? 0.45 : 0.15))
            const isToday = (offset === 0)
            const isSunday = (d.getDay() === 0)

            list.push({
                offset: offset,
                isToday: isToday,
                isSunday: isSunday,
                label: isToday ? Core.DateUtils.dayShort3(d) : Core.DateUtils.dayInitial(d),
                dayNum: d.getDate(),
                colOpacity: colOpacity
            })
        }
        weekDays = list
    }

    onVisibleChanged: {
        if (visible) {
            refreshClockAndWeek()
        }
    }

    Component.onCompleted: refreshClockAndWeek()

    Timer {
        interval: 1000
        running: root.visible
        repeat: true
        onTriggered: root.refreshClockAndWeek()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 10
        anchors.bottomMargin: 10
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 6

        // Top clock (HH:mm)
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.timeText
            font.family: Theme.fontFamily
            font.pixelSize: 23
            font.weight: Font.DemiBold
            color: Theme.fg
        }

        // Bottom 7-day strip (today - 3 .. today + 3)
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4

            Repeater {
                model: root.weekDays

                Item {
                    id: dayCell
                    required property var modelData

                    width: modelData.isToday ? Math.max(42, todayInner.implicitWidth + 14) : 26
                    height: 52
                    opacity: modelData.colOpacity

                    // Subtle vertical capsule for today
                    Rectangle {
                        anchors.fill: parent
                        visible: dayCell.modelData.isToday
                        radius: 10
                        color: Theme.surface
                    }

                    Column {
                        id: todayInner
                        anchors.centerIn: parent
                        spacing: dayCell.modelData.isToday ? 2 : 4

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dayCell.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: dayCell.modelData.isToday ? Font.DemiBold : Font.Medium
                            color: {
                                if (dayCell.modelData.isToday) return Theme.fg
                                if (dayCell.modelData.isSunday) return Theme.colors.urgent
                                return Theme.fgMuted
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dayCell.modelData.dayNum
                            font.family: Theme.fontFamily
                            font.pixelSize: dayCell.modelData.isToday ? 18 : 13
                            font.weight: dayCell.modelData.isToday ? Font.Bold : Font.Medium
                            color: {
                                if (dayCell.modelData.isToday) return Theme.colors.accent
                                if (dayCell.modelData.isSunday) return Theme.colors.urgent
                                return Theme.fg
                            }
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                Core.ShellState.collapse("center")
            } else {
                Core.ShellState.expand("center")
            }
        }
    }
}
