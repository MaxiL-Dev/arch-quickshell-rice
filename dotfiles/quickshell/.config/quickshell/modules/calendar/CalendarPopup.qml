import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

Item {
    id: root

    property int displayMonth: (new Date()).getMonth()
    property int displayYear: (new Date()).getFullYear()
    property int todayDay: (new Date()).getDate()
    property int todayMonth: (new Date()).getMonth()
    property int todayYear: (new Date()).getFullYear()

    readonly property var monthNames: [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]

    readonly property var weekdayHeaders: ["D", "L", "M", "X", "J", "V", "S"]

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

        // Trailing days to complete 6 rows (42 cells)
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
            const now = new Date()
            todayDay = now.getDate()
            todayMonth = now.getMonth()
            todayYear = now.getFullYear()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Config.innerPadding + 4
        spacing: 10

        // Header: < Month Year > + quick "Hoy" button
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            IconButton {
                size: 28
                icon: "󰅁"
                iconSize: Theme.fontSizeSm
                onClicked: root.prevMonth()
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.monthNames[root.displayMonth] + " " + root.displayYear
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMd
                font.bold: true
                color: Theme.fg
            }

            Rectangle {
                visible: !root.isCurrentMonth
                implicitWidth: todayBtnLabel.implicitWidth + 14
                implicitHeight: 24
                radius: 12
                color: todayMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: Theme.accent

                Text {
                    id: todayBtnLabel
                    anchors.centerIn: parent
                    text: "Hoy"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    font.bold: true
                    color: Theme.accent
                }

                MouseArea {
                    id: todayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToday()
                }
            }

            IconButton {
                size: 28
                icon: "󰅂"
                iconSize: Theme.fontSizeSm
                onClicked: root.nextMonth()
            }
        }

        // Weekday headers (D L M X J V S)
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 4
            columnSpacing: 4

            Repeater {
                model: root.weekdayHeaders

                Text {
                    required property string modelData
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    font.bold: true
                    color: Theme.fgMuted
                }
            }

            // 42 day cells
            Repeater {
                model: root.calendarCells

                Item {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30

                    Rectangle {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        radius: 14
                        color: modelData.isToday
                            ? Theme.accent
                            : (dayMouse.containsMouse && modelData.inMonth ? Theme.surfaceHover : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: modelData.day
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: modelData.isToday
                            color: modelData.isToday
                                ? Theme.accentFg
                                : (modelData.inMonth ? Theme.fg : Theme.fgMuted)
                            opacity: modelData.inMonth || modelData.isToday ? 1.0 : 0.38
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
