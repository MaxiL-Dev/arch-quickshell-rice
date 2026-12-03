pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: sink !== null && sink.ready && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool muted: ready ? sink.audio.muted : false

    readonly property bool sourceReady: source !== null && source.ready && source.audio !== null
    readonly property bool sourceMuted: sourceReady ? source.audio.muted : false

    readonly property string icon: {
        if (muted || volumePercent === 0) return "󰖁"
        if (volumePercent < 35) return "󰕿"
        if (volumePercent < 70) return "󰖀"
        return "󰕾"
    }

    signal osdTriggered(string label, string glyph, int percent, bool isMuted)

    property bool _initialized: false
    property real _lastVol: -1
    property bool _lastMuted: false

    property PwObjectTracker _tracker: PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink, Pipewire.defaultAudioSource ]
    }

    property Connections _sinkConn: Connections {
        target: root.sink && root.sink.audio ? root.sink.audio : null
        function onVolumesChanged() {
            root._notifyIfChanged()
        }
        function onMutedChanged() {
            root._notifyIfChanged()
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
            osdTriggered(muted ? "Silencio" : "Volumen", icon, volumePercent, muted)
        }
    }

    function setVolume(val) {
        if (!ready) return
        const clamped = Math.max(0.0, Math.min(1.0, val))
        sink.audio.volume = clamped
    }

    function stepVolume(delta) {
        if (!ready) return
        setVolume(volume + delta)
    }

    function toggleMute() {
        if (!ready) return
        sink.audio.muted = !sink.audio.muted
    }

    function toggleSourceMute() {
        if (!sourceReady) return
        source.audio.muted = !source.audio.muted
    }
}
