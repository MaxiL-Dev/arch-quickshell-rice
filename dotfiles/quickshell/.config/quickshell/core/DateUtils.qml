pragma Singleton
import Quickshell
import QtQuick

Singleton {
    id: root

    // Explicit Spanish labels independent of system locale
    readonly property var weekdayInitials: ["D", "L", "M", "X", "J", "V", "S"]
    readonly property var weekdayShort3: ["DOM", "LUN", "MAR", "MIÉ", "JUE", "VIE", "SÁB"]
    readonly property var weekdayNames: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    readonly property var monthNames: [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]

    function dayInitial(date) {
        const d = date || new Date()
        return weekdayInitials[d.getDay()] || ""
    }

    function dayShort3(date) {
        const d = date || new Date()
        return weekdayShort3[d.getDay()] || ""
    }

    function monthName(monthIndex) {
        return monthNames[monthIndex] || ""
    }

    function monthYearLabel(monthIndex, year) {
        return monthName(monthIndex) + " " + year
    }

    function formatTime(date) {
        const d = date || new Date()
        return Qt.formatDateTime(d, "HH:mm")
    }

    function formatHoverDate(date) {
        const d = date || new Date()
        const day = d.getDate()
        return dayShort3(d) + " " + (day < 10 ? "0" + day : day)
    }

    function formatLongDate(date) {
        const d = date || new Date()
        const dayName = weekdayNames[d.getDay()] || ""
        const month = (monthNames[d.getMonth()] || "").toLowerCase()
        return dayName + ", " + d.getDate() + " de " + month
    }
}
