import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.services as Services

Item {
    id: root

    readonly property string timeText: Services.ClockService.timeText

    readonly property var weekDays: {
        const now = Services.ClockService.now
        const firstDay = Config.calendarFirstDay
        const locale = Config.calendarLocale
        const highlightWeekends = Config.calendarHighlightWeekends
        const showAdjacent = Config.calendarShowAdjacentDays

        const currentDow = now.getDay()
        const offsetFromStart = (currentDow - firstDay + 7) % 7
        const startDate = new Date(now.getFullYear(), now.getMonth(), now.getDate() - offsetFromStart)

        const list = []
        for (let i = 0; i < 7; i++) {
            const d = new Date(startDate.getFullYear(), startDate.getMonth(), startDate.getDate() + i)
            const isToday = (i === offsetFromStart)
            const inMonth = (d.getMonth() === now.getMonth() && d.getFullYear() === now.getFullYear())
            const dow = d.getDay()
            const isWeekend = highlightWeekends && (dow === 0 || dow === 6)
            const dist = Math.abs(i - offsetFromStart)
            const colOpacity = isToday ? 1.0 : (dist === 1 ? 0.88 : (dist === 2 ? 0.72 : 0.56))

            list.push({
                isToday: isToday,
                inMonth: inMonth,
                showText: inMonth || showAdjacent,
                isWeekend: isWeekend,
                label: isToday ? Core.DateUtils.dayShort3(d, locale) : Core.DateUtils.dayInitial(d, locale),
                dayNum: d.getDate(),
                colOpacity: inMonth ? colOpacity : (colOpacity * 0.55)
            })
        }
        return list
    }

    onVisibleChanged: {
        if (visible) {
            Services.ClockService.syncNow()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 10
        anchors.bottomMargin: 10
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 6

        // Top clock (hidden when Config.clockWeekShowBigClock is false)
        Text {
            Layout.alignment: Qt.AlignHCenter
            visible: Config.clockWeekShowBigClock
            text: root.timeText
            font.family: Theme.fontFamily
            font.pixelSize: 23
            font.weight: Font.DemiBold
            font.italic: false
            color: Theme.fg
        }

        // Bottom 7-day strip aligned to Config.calendarFirstDay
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
                        visible: dayCell.modelData.showText

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dayCell.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: dayCell.modelData.isToday ? Font.DemiBold : Font.Medium
                            font.italic: false
                            color: {
                                if (dayCell.modelData.isToday) return Theme.fg
                                if (dayCell.modelData.isWeekend) return Theme.colors.urgent
                                return Theme.fgMuted
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dayCell.modelData.dayNum
                            font.family: Theme.fontFamily
                            font.pixelSize: dayCell.modelData.isToday ? 18 : 13
                            font.weight: dayCell.modelData.isToday ? Font.Bold : Font.Medium
                            font.italic: false
                            color: {
                                if (dayCell.modelData.isToday) return Theme.colors.accent
                                if (dayCell.modelData.isWeekend) return Theme.colors.urgent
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
