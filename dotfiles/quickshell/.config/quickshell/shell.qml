//@ pragma UseQApplication
import Quickshell
import qs.config
import qs.core as Core
import qs.services as Services
import qs.modules.island

Scope {
    id: root

    // Retain Config & Theme singletons at startup
    readonly property var _config: Config
    readonly property var _theme: Theme
    readonly property var _notifications: Services.Notifications

    Core.IpcRouter {
        id: ipcRouter
    }

    IslandWindow {}
}
