import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core

Item {
    id: root

    property int displayMonth: (new Date()).getMonth()
    property int displayYear: (new Date()).getFullYear()
    property int todayDay: (new Date()).getDate()
    property int todayMonth: (new Date()).getMonth()
    property int todayYear: (new Date()).getFullYear()

    readonly property bool isCurrentMonth: displayMonth === todayMonth && displayYear === todayYear

    readonly property var calendarCells: {
        const firstDay = new Date(displayYear, displayMonth, 1)
        const startOffset = firstDay.getDay() // 0 = Sunday
        const daysInMonth = new Date(displayYear, displayMonth + 1, 0).getDate()
        const daysInPrevMonth = new Date(displayYear, displayMonth, 0).getDate()

        const cells = []
        // Leading days from previous month
        for (let i = startOffset - 1; i >= 0; i--) {
            cells.push({
                day: daysInPrevMonth - i,
                inMonth: false,
                isToday: false
            })
        }

        // Current month days
        for (let d = 1; d <= daysInMonth; d++) {
            const isToday = (d === todayDay && displayMonth === todayMonth && displayYear === todayYear)
            cells.push({
                day: d,
                inMonth: true,
                isToday: isToday
            })
        }

        // Trailing days to complete 6 rows (42 fixed cells)
        let nextDay = 1
        while (cells.length < 42) {
            cells.push({
                day: nextDay++,
                inMonth: false,
                isToday: false
            })
        }
        return cells
    }

    function prevMonth() {
        if (displayMonth === 0) {
            displayMonth = 11
            displayYear -= 1
        } else {
            displayMonth -= 1
        }
    }

    function nextMonth() {
        if (displayMonth === 11) {
            displayMonth = 0
            displayYear += 1
        } else {
            displayMonth += 1
        }
    }

    function goToday() {
        const now = new Date()
        todayDay = now.getDate()
        todayMonth = now.getMonth()
        todayYear = now.getFullYear()
        displayMonth = todayMonth
        displayYear = todayYear
    }

    onVisibleChanged: {
        if (visible) {
            goToday()
        }
    }

    // Absorb left-clicks on empty area; right-clicks pass to stageContainer TapHandler (stepBack)
    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
    }

    Column {
        anchors.centerIn: parent
        width: 262
        spacing: 0

        // Header: < Month Year >
        RowLayout {
            width: 262
            height: 28
            spacing: 8

            Rectangle {
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: prevMouse.containsMouse ? Theme.surfaceHover : Theme.navButtonBg

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "←"
                    font.family: Theme.fonts.ui
                    font.italic: false
                    font.pixelSize: 13
                    color: Theme.fg
                }

                MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.prevMonth()
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 28

                Text {
                    anchors.centerIn: parent
                    text: Core.DateUtils.monthYearLabel(root.displayMonth, root.displayYear)
                    font.family: Theme.fonts.ui
                    font.italic: false
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: titleMouse.containsMouse && !root.isCurrentMonth ? Theme.colors.accent : Theme.fg
                }

                MouseArea {
                    id: titleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: !root.isCurrentMonth ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!root.isCurrentMonth) {
                            root.goToday()
                        }
                    }
                }
            }

            Rectangle {
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: nextMouse.containsMouse ? Theme.surfaceHover : Theme.navButtonBg

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: "→"
                    font.family: Theme.fonts.ui
                    font.italic: false
                    font.pixelSize: 13
                    color: Theme.fg
                }

                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.nextMonth()
                }
            }
        }

        Item { width: 1; height: 10 }

        // Weekday headers: 7 fixed 34x24 cells with 4px spacing (total width 262px)
        Row {
            width: 262
            height: 24
            spacing: 4

            Repeater {
                model: Core.DateUtils.weekdayInitials

                Item {
                    required property string modelData
                    width: 34
                    height: 24

                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        font.family: Theme.fonts.ui
                        font.italic: false
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.weekdayMuted
                    }
                }
            }
        }

        Item { width: 1; height: 4 }

        // 6x7 fixed 42 day cells (each 34x34, 4px spacing, total 262x224)
        Grid {
            width: 262
            height: 224
            columns: 7
            columnSpacing: 4
            rowSpacing: 4

            Repeater {
                model: root.calendarCells

                Item {
                    required property var modelData
                    width: 34
                    height: 34

                    Rectangle {
                        anchors.centerIn: parent
                        width: 30
                        height: 30
                        radius: 15
                        color: modelData.isToday
                            ? Theme.colors.accent
                            : (dayMouse.containsMouse && modelData.inMonth ? Theme.surfaceHover : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: modelData.day
                            font.family: Theme.fonts.ui
                            font.italic: false
                            font.pixelSize: 12
                            font.weight: modelData.isToday ? Font.Bold : Font.Medium
                            color: modelData.isToday
                                ? Theme.bg
                                : (modelData.inMonth ? Theme.fg : Theme.dayOutOfMonth)
                        }
                    }

                    MouseArea {
                        id: dayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                }
            }
        }
    }
}
