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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        // Header: < Month Year >
        RowLayout {
            Layout.fillWidth: true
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
                    font.family: Theme.fontFamily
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
                    font.family: Theme.fontFamily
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
                    font.family: Theme.fontFamily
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

        // Weekday headers (D L M X J V S)
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 3
            columnSpacing: 2

            Repeater {
                model: Core.DateUtils.weekdayInitials

                Text {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.weekdayMuted
                }
            }

            // 6x7 fixed 42 cells
            Repeater {
                model: root.calendarCells

                Item {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28

                    Rectangle {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        radius: 14
                        color: modelData.isToday
                            ? Theme.colors.accent
                            : (dayMouse.containsMouse && modelData.inMonth ? Theme.surfaceHover : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: modelData.day
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: modelData.isToday ? Font.Bold : Font.Medium
                            color: modelData.isToday
                                ? Theme.bg
                                : (modelData.inMonth ? Theme.fg : Theme.dayOutOfMonth)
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
}
