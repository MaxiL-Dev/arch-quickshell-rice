import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services
import "../components"

ColumnLayout {
    id: root

    width: parent ? parent.width : 640
    spacing: 14

    SettingsHeroCard {
        icon: "󰂚"
        title: "Notificaciones"
        subtitle: "No molestar, avisos en la isla, privacidad e historial."
    }

    SettingsGroup {
        title: "Silencio y comportamiento"

        SettingsToggleRow {
            label: "No molestar"
            description: "Silencia los avisos emergentes (sincronizado en vivo con el Centro de Control)."
            checked: Services.NotificationService.dnd
            onToggled: Services.NotificationService.toggleDnd()
        }

        SettingsToggleRow {
            label: "Silenciar en Modo Juego"
            description: "Activa el silencio automáticamente mientras el Modo Juego está activo."
            checked: Config.notifAutoDndGameMode
            onToggled: (next) => {
                Config.notifAutoDndGameMode = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Permitir urgentes en silencio"
            description: "Muestra igualmente las notificaciones críticas aunque No molestar esté activo."
            checked: Config.notifAllowCriticalInDnd
            onToggled: (next) => {
                Config.notifAllowCriticalInDnd = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Pausar tiempo al pasar el mouse"
            description: "Detiene el cierre automático y la barra de tiempo mientras el cursor está sobre el aviso."
            checked: Config.notifPauseOnHover
            onToggled: (next) => {
                Config.notifPauseOnHover = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Descartar al hacer clic"
            description: "Cierra el aviso emergente al hacer clic izquierdo sobre él."
            checked: Config.notifClickToDismiss
            onToggled: (next) => {
                Config.notifClickToDismiss = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Avisos en la isla"

        SettingsToggleRow {
            label: "Mostrar avisos emergentes"
            description: "Despliega cápsulas de notificación en la isla superior cuando llegan avisos."
            checked: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifShowPopups = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Duración en pantalla"
            description: Config.notifShowPopups
                ? "Tiempo predeterminado antes de ocultar automáticamente cada aviso."
                : "Deshabilitado mientras los avisos emergentes están apagados."
            value: Config.notifTimeoutSec
            minVal: 2
            maxVal: 15
            stepSize: 1
            unit: "s"
            interactive: Config.notifShowPopups
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifTimeoutSec !== next) {
                    Config.notifTimeoutSec = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: "Forzar duración configurada"
            description: Config.notifShowPopups
                ? "Ignora la duración enviada por las aplicaciones y aplica siempre el tiempo configurado."
                : "Deshabilitado mientras los avisos emergentes están apagados."
            checked: Config.notifOverrideAppTimeout
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifOverrideAppTimeout = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Ancho del aviso"
            description: "Ancho de la cápsula de notificación al aparecer en la isla."
            value: Config.notifToastWidth
            minVal: 320
            maxVal: 500
            stepSize: 10
            unit: "px"
            interactive: Config.notifShowPopups
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifToastWidth !== next) {
                    Config.notifToastWidth = next
                    Config.save()
                }
            }
        }

        SettingsSliderRow {
            label: "Líneas máximas del texto"
            description: "Cantidad máxima de líneas visibles para el cuerpo del mensaje."
            value: Config.notifMaxBodyLines
            minVal: 1
            maxVal: 4
            stepSize: 1
            interactive: Config.notifShowPopups
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifMaxBodyLines !== next) {
                    Config.notifMaxBodyLines = next
                    Config.save()
                }
            }
        }

        SettingsToggleRow {
            label: "Mostrar ícono de la aplicación"
            description: "Muestra el ícono o imagen de la aplicación en el lado izquierdo del aviso."
            checked: Config.notifShowIcons
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifShowIcons = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Ocultar vista previa (Privacidad)"
            description: "Esconde el contenido del mensaje en el aviso emergente."
            checked: Config.notifHidePreview
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifHidePreview = next
                Config.save()
            }
        }

        SettingsToggleRow {
            label: "Barra de tiempo restante"
            description: "Muestra una barra fina inferior que indica cuánto tiempo queda antes de ocultarse."
            checked: Config.notifShowProgressBar
            interactive: Config.notifShowPopups
            onToggled: (next) => {
                Config.notifShowProgressBar = next
                Config.save()
            }
        }
    }

    SettingsGroup {
        title: "Historial"

        SettingsToggleRow {
            label: "Guardar historial en Centro de Control"
            description: "Conserva los avisos recibidos para consultarlos luego desde el satélite derecho."
            checked: Config.notifSaveHistory
            onToggled: (next) => {
                Config.notifSaveHistory = next
                Config.save()
            }
        }

        SettingsSliderRow {
            label: "Máximo de notificaciones guardadas"
            description: Config.notifSaveHistory
                ? "Cantidad máxima de notificaciones almacenadas en el historial."
                : "Deshabilitado mientras el historial está desactivado."
            value: Config.notifMaxHistory
            minVal: 5
            maxVal: 50
            stepSize: 1
            interactive: Config.notifSaveHistory
            onMoved: (v) => {
                const next = Math.round(v)
                if (Config.notifMaxHistory !== next) {
                    Config.notifMaxHistory = next
                    Config.save()
                }
            }
        }

        SettingsActionRow {
            label: "Vaciar historial de notificaciones"
            description: {
                const count = Services.NotificationService.count
                if (count === 0) return "Historial vacío."
                return count === 1 ? "1 guardada." : (count + " guardadas.")
            }
            actionLabel: "Vaciar"
            destructive: Services.NotificationService.count > 0
            interactive: Services.NotificationService.count > 0
            onTriggered: Services.NotificationService.clearAll()
        }
    }

    SettingsGroup {
        title: "Pruebas y mantenimiento"

        SettingsActionRow {
            label: "Enviar notificación de prueba"
            description: "Lanza un aviso de ejemplo para comprobar ancho, duración, privacidad y barra."
            actionLabel: "Probar"
            onTriggered: Services.NotificationService.sendTestNotification()
        }

        SettingsActionRow {
            label: "Restablecer valores de Notificaciones"
            description: "Devuelve el silencio, diseño del aviso e historial a sus valores por defecto."
            actionLabel: "Restablecer"
            onTriggered: Config.resetNotificationsDefaults()
        }
    }
}
