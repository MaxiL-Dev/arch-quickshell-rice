pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root

    property MprisPlayer preferredPlayer: null
    property real position: 0.0

    readonly property var players: Mpris.players ? Mpris.players.values : []

    readonly property MprisPlayer activePlayer: {
        if (preferredPlayer && players.indexOf(preferredPlayer) !== -1) {
            return preferredPlayer
        }
        let fallback = null
        for (let i = 0; i < players.length; i++) {
            const p = players[i]
            if (!p) continue
            if (p.isPlaying) return p
            if (!fallback) fallback = p
        }
        return fallback
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property string identity: activePlayer ? (activePlayer.identity || "Reproductor") : ""
    readonly property string title: activePlayer ? (activePlayer.trackTitle || "Sin título") : ""
    readonly property string artist: activePlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string album: activePlayer ? (activePlayer.trackAlbum || "") : ""
    readonly property string artUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""
    readonly property bool isPlaying: activePlayer ? activePlayer.isPlaying : false
    readonly property real length: activePlayer && activePlayer.length > 0 ? activePlayer.length : 0.0
    readonly property real progress: length > 0 ? Math.max(0.0, Math.min(1.0, position / length)) : 0.0

    readonly property bool canPlay: activePlayer ? activePlayer.canPlay : false
    readonly property bool canPause: activePlayer ? activePlayer.canPause : false
    readonly property bool canTogglePlaying: activePlayer ? activePlayer.canTogglePlaying : false
    readonly property bool canGoNext: activePlayer ? activePlayer.canGoNext : false
    readonly property bool canGoPrevious: activePlayer ? activePlayer.canGoPrevious : false
    readonly property bool canSeek: activePlayer ? (activePlayer.canSeek && activePlayer.positionSupported && length > 0) : false

    function syncPosition() {
        if (!activePlayer || !activePlayer.positionSupported) {
            position = 0.0
            return
        }
        position = Math.max(0.0, activePlayer.position)
    }

    onActivePlayerChanged: syncPosition()

    property Connections _playerConn: Connections {
        target: root.activePlayer
        function onPositionChanged() { root.syncPosition() }
        function onPostTrackChanged() { root.syncPosition() }
        function onPlaybackStateChanged() { root.syncPosition() }
    }

    property Timer _posTimer: Timer {
        interval: 1000
        running: root.hasPlayer && root.isPlaying
        repeat: true
        onTriggered: {
            if (!root.activePlayer) return
            root.activePlayer.positionChanged()
            if (root.activePlayer.positionSupported) {
                root.position = Math.max(0.0, root.activePlayer.position)
            }
        }
    }

    function formatTime(secs) {
        if (!secs || secs < 0 || isNaN(secs)) return "0:00"
        const total = Math.floor(secs)
        const mins = Math.floor(total / 60)
        const rem = total % 60
        return mins + ":" + (rem < 10 ? "0" + rem : rem)
    }

    function playPause() {
        if (!activePlayer) return
        if (activePlayer.canTogglePlaying) {
            activePlayer.togglePlaying()
        } else if (activePlayer.isPlaying && activePlayer.canPause) {
            activePlayer.pause()
        } else if (!activePlayer.isPlaying && activePlayer.canPlay) {
            activePlayer.play()
        }
    }

    function next() {
        if (activePlayer && activePlayer.canGoNext) {
            activePlayer.next()
        }
    }

    function previous() {
        if (activePlayer && activePlayer.canGoPrevious) {
            activePlayer.previous()
        }
    }

    function seek(posSeconds) {
        if (!canSeek) return
        const targetPos = Math.max(0.0, Math.min(length, posSeconds))
        activePlayer.position = targetPos
        position = targetPos
    }

    function seekRatio(ratio) {
        if (!canSeek) return
        seek(Math.max(0.0, Math.min(1.0, ratio)) * length)
    }

    function selectPlayer(player) {
        preferredPlayer = player
        syncPosition()
    }
}
