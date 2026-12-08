pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import qs.core as Core

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property PwNode defaultSink: sink
    readonly property PwNode defaultSource: source

    readonly property bool ready: sink !== null && sink.ready && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0.0
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool muted: ready ? sink.audio.muted : false

    readonly property bool sourceReady: source !== null && source.ready && source.audio !== null
    readonly property real sourceVolume: sourceReady ? source.audio.volume : 0.0
    readonly property int sourceVolumePercent: Math.round(sourceVolume * 100)
    readonly property bool sourceMuted: sourceReady ? source.audio.muted : false

    readonly property var sinks: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : []
        const out = []
        for (let i = 0; i < list.length; i++) {
            const n = list[i]
            if (n && n.audio && n.isSink && !n.isStream) {
                out.push(n)
            }
        }
        return out
    }

    readonly property var sources: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : []
        const out = []
        for (let i = 0; i < list.length; i++) {
            const n = list[i]
            if (!n || !n.audio || n.isSink || n.isStream) continue
            const mediaClass = n.properties ? (n.properties["media.class"] || "") : ""
            const rawName = (n.name || (n.properties ? (n.properties["node.name"] || "") : "")).toLowerCase()
            if (mediaClass === "Audio/Sink" || rawName.endsWith(".monitor")) continue
            out.push(n)
        }
        return out
    }

    readonly property var appStreams: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : []
        const out = []
        for (let i = 0; i < list.length; i++) {
            const n = list[i]
            if (!n || !n.audio || !n.isStream) continue
            const mediaClass = n.properties ? (n.properties["media.class"] || "") : ""
            if ((n.isSink || mediaClass === "Stream/Output/Audio") && mediaClass !== "Stream/Input/Audio") {
                out.push(n)
            }
        }
        return out
    }

    readonly property string icon: {
        if (muted || volumePercent === 0) return "󰖁"
        if (volumePercent < 35) return "󰕿"
        if (volumePercent < 70) return "󰖀"
        return "󰕾"
    }

    readonly property string sourceIcon: sourceMuted ? "󰍭" : "󰍬"

    signal osdTriggered(string label, string glyph, int percent, bool isMuted)

    property bool _initialized: false
    property int _lastVol: -1
    property bool _lastMuted: false

    // Track all audio nodes so sinks, sources, and app streams remain bound
    property PwObjectTracker _allTracker: PwObjectTracker {
        objects: {
            const list = Pipewire.nodes ? Pipewire.nodes.values : []
            const tracked = []
            for (let i = 0; i < list.length; i++) {
                const n = list[i]
                if (n && n.audio) tracked.push(n)
            }
            if (Pipewire.defaultAudioSink) tracked.push(Pipewire.defaultAudioSink)
            if (Pipewire.defaultAudioSource) tracked.push(Pipewire.defaultAudioSource)
            return tracked
        }
    }

    property Connections _sinkConn: Connections {
        target: root.sink && root.sink.audio ? root.sink.audio : null
        function onVolumesChanged() { root._notifyIfChanged() }
        function onMutedChanged() { root._notifyIfChanged() }
    }

    onSinkChanged: {
        if (ready) {
            _lastVol = volumePercent
            _lastMuted = muted
            _initialized = true
        } else {
            _initialized = false
        }
    }

    onReadyChanged: {
        if (ready && !_initialized) {
            _lastVol = volumePercent
            _lastMuted = muted
            _initialized = true
        }
    }

    function _notifyIfChanged() {
        if (!ready) return
        if (!_initialized) {
            _lastVol = volumePercent
            _lastMuted = muted
            _initialized = true
            return
        }
        if (volumePercent !== _lastVol || muted !== _lastMuted) {
            _lastVol = volumePercent
            _lastMuted = muted
            osdTriggered(muted ? Core.I18n.tr("Silencio", "Muted") : Core.I18n.tr("Volumen", "Volume"), icon, volumePercent, muted)
        }
    }

    function nodeLabel(node) {
        if (!node) return Core.I18n.tr("Desconocido", "Unknown")
        if (node.nickname && node.nickname !== "") return node.nickname
        if (node.description && node.description !== "") return node.description
        if (node.properties && node.properties["application.name"]) {
            return node.properties["application.name"]
        }
        return node.name || (Core.I18n.tr("Nodo ", "Node ") + node.id)
    }

    function appLabel(node) {
        if (!node) return Core.I18n.tr("Aplicación", "Application")
        if (node.properties && node.properties["application.name"] && node.properties["application.name"] !== "") {
            return node.properties["application.name"]
        }
        if (node.nickname && node.nickname !== "") return node.nickname
        if (node.description && node.description !== "") return node.description
        return node.name || ("Stream " + node.id)
    }

    function sinkGlyph(node) {
        if (!node) return "󰕾"
        const props = node.properties || {}
        const hay = (
            (node.name || "") + " "
            + (node.nickname || "") + " "
            + (node.description || "") + " "
            + (props["device.icon-name"] || "") + " "
            + (props["device.api"] || "") + " "
            + (props["device.bus"] || "")
        ).toLowerCase()

        if (hay.indexOf("headphone") !== -1 || hay.indexOf("headset") !== -1 || hay.indexOf("earphone") !== -1 || hay.indexOf("handsfree") !== -1) {
            return "󰋋"
        }
        if (hay.indexOf("bluez") !== -1 || hay.indexOf("bluetooth") !== -1) {
            return "󰂯"
        }
        if (hay.indexOf("hdmi") !== -1 || hay.indexOf("displayport") !== -1 || hay.indexOf("monitor") !== -1) {
            return "󰍹"
        }
        return "󰕾"
    }

    property Process _wpctlProc: Process {
        id: wpctlProc
    }

    function setVolume(val) {
        if (!ready) return
        sink.audio.volume = Math.max(0.0, Math.min(1.0, val))
    }

    function stepVolume(delta) {
        if (!ready) return
        setVolume(volume + delta)
    }

    function toggleMute() {
        if (!ready) return
        sink.audio.muted = !sink.audio.muted
    }

    function setSourceVolume(val) {
        if (!sourceReady) return
        source.audio.volume = Math.max(0.0, Math.min(1.0, val))
    }

    function toggleSourceMute() {
        if (!sourceReady) return
        source.audio.muted = !source.audio.muted
    }

    function setDefaultSink(node) {
        if (!node) return
        try {
            Pipewire.preferredDefaultAudioSink = node
        } catch (e) {
            wpctlProc.command = ["wpctl", "set-default", String(node.id)]
            wpctlProc.running = true
        }
    }

    function setDefaultSource(node) {
        if (!node) return
        try {
            Pipewire.preferredDefaultAudioSource = node
        } catch (e) {
            wpctlProc.command = ["wpctl", "set-default", String(node.id)]
            wpctlProc.running = true
        }
    }

    function setStreamVolume(node, val) {
        if (!node || !node.ready || !node.audio) return
        node.audio.volume = Math.max(0.0, Math.min(1.0, val))
    }

    function toggleStreamMute(node) {
        if (!node || !node.ready || !node.audio) return
        node.audio.muted = !node.audio.muted
    }

    function setAppVolume(node, val) {
        setStreamVolume(node, val)
    }

    function toggleAppMute(node) {
        toggleStreamMute(node)
    }
}
