pragma Singleton
import Quickshell
import QtQuick
import qs.config

Singleton {
    id: root

    readonly property string lang: Config.sysUiLanguage === "en" ? "en" : "es"
    readonly property bool isEn: lang === "en"

    function tr(esText, enText) {
        return isEn ? enText : esText
    }
}
