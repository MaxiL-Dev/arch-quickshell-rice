pragma Singleton
import Quickshell
import QtQuick
import qs.config

Singleton {
    id: root

    // Explicit Spanish & English labels independent of system locale
    readonly property var _weekdayInitialsEs: ["D", "L", "M", "X", "J", "V", "S"]
    readonly property var _weekdayInitialsEn: ["S", "M", "T", "W", "T", "F", "S"]

    readonly property var _weekdayShort3Es: ["DOM", "LUN", "MAR", "MIÉ", "JUE", "VIE", "SÁB"]
    readonly property var _weekdayShort3En: ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]

    readonly property var _weekdayShortTitleEs: ["Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"]
    readonly property var _weekdayShortTitleEn: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    readonly property var _weekdayNamesEs: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    readonly property var _weekdayNamesEn: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

    readonly property var _monthNamesEs: [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]
    readonly property var _monthNamesEn: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    readonly property var _monthShortEs: [
        "ene", "feb", "mar", "abr", "may", "jun",
        "jul", "ago", "sep", "oct", "nov", "dic"
    ]
    readonly property var _monthShortEn: [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ]

    // Reactive locale-aware arrays (defaulting to Config.calendarLocale)
    readonly property var weekdayInitials: _loc() === "en" ? _weekdayInitialsEn : _weekdayInitialsEs
    readonly property var weekdayShort3: _loc() === "en" ? _weekdayShort3En : _weekdayShort3Es
    readonly property var weekdayNames: _loc() === "en" ? _weekdayNamesEn : _weekdayNamesEs
    readonly property var monthNames: _loc() === "en" ? _monthNamesEn : _monthNamesEs

    function _loc(locale) {
        const l = locale !== undefined && locale !== "" ? locale : Config.calendarLocale
        return l === "en" ? "en" : "es"
    }

    function pad2(n) {
        const v = Math.floor(Number(n) || 0)
        return v < 10 ? ("0" + v) : String(v)
    }

    function dayInitial(date, locale) {
        const d = date || new Date()
        const arr = _loc(locale) === "en" ? _weekdayInitialsEn : _weekdayInitialsEs
        return arr[d.getDay()] || ""
    }

    function dayShort3(date, locale) {
        const d = date || new Date()
        const arr = _loc(locale) === "en" ? _weekdayShort3En : _weekdayShort3Es
        return arr[d.getDay()] || ""
    }

    function dayShortTitle(date, locale) {
        const d = date || new Date()
        const arr = _loc(locale) === "en" ? _weekdayShortTitleEn : _weekdayShortTitleEs
        return arr[d.getDay()] || ""
    }

    function monthName(monthIndex, locale) {
        const arr = _loc(locale) === "en" ? _monthNamesEn : _monthNamesEs
        return arr[monthIndex] || ""
    }

    function monthShortName(monthIndex, locale) {
        const arr = _loc(locale) === "en" ? _monthShortEn : _monthShortEs
        return arr[monthIndex] || ""
    }

    function monthYearLabel(monthIndex, year, locale) {
        return monthName(monthIndex, locale) + " " + year
    }

    function weekdayHeaders(firstDay, locale) {
        const fd = firstDay !== undefined ? firstDay : Config.calendarFirstDay
        const arr = _loc(locale) === "en" ? _weekdayInitialsEn : _weekdayInitialsEs
        const out = []
        for (let i = 0; i < 7; i++) {
            const dow = (fd + i + 7) % 7
            out.push({
                dow: dow,
                label: arr[dow] || "",
                isWeekend: dow === 0 || dow === 6
            })
        }
        return out
    }

    function formatTime(date, opts) {
        const d = date || new Date()
        const o = opts || ({})
        const use24h = o.use24h !== undefined ? !!o.use24h : Config.clockUse24h
        const showAmPm = o.showAmPm !== undefined ? !!o.showAmPm : Config.clockShowAmPm
        const showSeconds = o.showSeconds !== undefined ? !!o.showSeconds : Config.clockShowSeconds
        const leadingZero = o.leadingZero !== undefined ? !!o.leadingZero : Config.clockLeadingZero

        const rawH = d.getHours()
        let h = rawH
        let suffix = ""
        if (!use24h) {
            suffix = showAmPm ? (rawH >= 12 ? " PM" : " AM") : ""
            h = rawH % 12
            if (h === 0) h = 12
        }

        const hStr = leadingZero ? pad2(h) : String(h)
        const mStr = pad2(d.getMinutes())
        const sStr = showSeconds ? (":" + pad2(d.getSeconds())) : ""
        return hStr + ":" + mStr + sStr + suffix
    }

    function formatShortDate(date, locale) {
        const d = date || new Date()
        const loc = _loc(locale)
        if (loc === "en") {
            return dayShortTitle(d, "en") + ", " + monthShortName(d.getMonth(), "en") + " " + d.getDate()
        }
        return dayShortTitle(d, "es") + " " + d.getDate() + " " + monthShortName(d.getMonth(), "es")
    }

    function formatNumericDate(date, locale) {
        const d = date || new Date()
        const loc = _loc(locale)
        const day = pad2(d.getDate())
        const month = pad2(d.getMonth() + 1)
        return loc === "en" ? (month + "/" + day) : (day + "/" + month)
    }

    function formatPillText(date, opts) {
        const d = date || new Date()
        const o = opts || ({})
        const dateMode = o.dateMode !== undefined ? o.dateMode : Config.clockPillDateMode
        const loc = _loc(o.locale)
        const timeStr = formatTime(d, o)
        if (dateMode === "short") {
            return timeStr + " · " + formatShortDate(d, loc)
        }
        if (dateMode === "numeric") {
            return timeStr + " · " + formatNumericDate(d, loc)
        }
        return timeStr
    }

    function formatHoverDate(date, locale) {
        const d = date || new Date()
        return dayShort3(d, locale) + " " + pad2(d.getDate())
    }

    function formatLongDate(date, locale) {
        const d = date || new Date()
        const loc = _loc(locale)
        const dayArr = loc === "en" ? _weekdayNamesEn : _weekdayNamesEs
        const dayName = dayArr[d.getDay()] || ""
        const month = monthName(d.getMonth(), loc)
        if (loc === "en") {
            return dayName + ", " + month + " " + d.getDate()
        }
        return dayName + ", " + d.getDate() + " de " + month.toLowerCase()
    }
}
