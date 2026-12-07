pragma Singleton
import Quickshell
import QtQuick
import qs.config
import qs.core as Core

Singleton {
    id: root

    property date now: new Date()

    readonly property string timeText: Core.DateUtils.formatTime(now)
    readonly property string pillText: Core.DateUtils.formatPillText(now)
    readonly property string lockTimeText: Core.DateUtils.formatTime(now, { showSeconds: false })
    readonly property string lockDateText: Core.DateUtils.formatLongDate(now, Config.calendarLocale)

    function _computeNextInterval() {
        const d = new Date()
        if (Config.clockShowSeconds) {
            return Math.max(100, 1000 - d.getMilliseconds() + 20)
        }
        const msToMinute = (60 - d.getSeconds()) * 1000 - d.getMilliseconds() + 50
        return Math.max(100, msToMinute)
    }

    function syncNow() {
        root.now = new Date()
        tickTimer.interval = _computeNextInterval()
        tickTimer.restart()
    }

    Component.onCompleted: syncNow()

    Connections {
        target: Config
        function onClockShowSecondsChanged() {
            root.syncNow()
        }
    }

    Timer {
        id: tickTimer
        repeat: false
        running: false
        onTriggered: root.syncNow()
    }
}
