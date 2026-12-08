pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
import qs.core as Core

Singleton {
    id: root

    property MprisPlayer preferredPlayer: null
    property MprisPlayer _lastActivePlayer: null
    property real position: 0.0
    property bool _pendingPosQuery: false

    readonly property var players: Mpris.players ? Mpris.players.values : []
    readonly property int playersCount: players.length

    function isSpotifyPlayer(p) {
        if (!p) return false
        const hay = ((p.dbusName || "") + " " + (p.identity || "") + " " + (p.desktopEntry || "")).toLowerCase()
        return hay.indexOf("spotify") !== -1 || hay.indexOf("ncspot") !== -1
    }

    function isBrowserPlayer(p) {
        if (!p) return false
        const hay = ((p.dbusName || "") + " " + (p.identity || "") + " " + (p.desktopEntry || "")).toLowerCase()
        return hay.indexOf("zen") !== -1
            || hay.indexOf("firefox") !== -1
            || hay.indexOf("chromium") !== -1
            || hay.indexOf("chrome") !== -1
            || hay.indexOf("brave") !== -1
            || hay.indexOf("vivaldi") !== -1
            || hay.indexOf("opera") !== -1
            || hay.indexOf("edge") !== -1
            || hay.indexOf("plasma-browser-integration") !== -1
    }

    function isYoutubePlayer(p) {
        if (!p) return false
        const meta = p.metadata || {}
        const url = String(meta["xesam:url"] || "").toLowerCase()
        const art = String(p.trackArtUrl || "").toLowerCase()
        const titleStr = String(p.trackTitle || "")
        if (url.indexOf("youtube.com") !== -1 || url.indexOf("youtu.be") !== -1) return true
        if (art.indexOf("ytimg.com") !== -1 || art.indexOf("googleusercontent.com") !== -1) return true
        if (isBrowserPlayer(p) && /\s*-\s*youtube$/i.test(titleStr)) return true
        return false
    }

    function isPrioritySource(p) {
        return isSpotifyPlayer(p) || isYoutubePlayer(p)
    }

    function sourceLabelFor(p) {
        if (!p) return ""
        if (isSpotifyPlayer(p)) return "Spotify"
        if (isYoutubePlayer(p)) return "YouTube"
        return p.identity || Core.I18n.tr("Reproductor", "Player")
    }

    function cleanTitleFor(p) {
        if (!p) return ""
        let t = (p.trackTitle || "").trim()
        if (isYoutubePlayer(p)) {
            t = t.replace(/\s*-\s*YouTube$/i, "").trim()
        }
        return t !== "" ? t : Core.I18n.tr("Sin título", "Untitled")
    }

    readonly property MprisPlayer activePlayer: {
        if (preferredPlayer && players.indexOf(preferredPlayer) !== -1) {
            return preferredPlayer
        }

        let playingAny = null
        let lastFallback = null
        let priorityFallback = null
        let anyFallback = null

        for (let i = 0; i < players.length; i++) {
            const p = players[i]
            if (!p) continue
            const playing = p.playbackState === MprisPlaybackState.Playing || p.isPlaying
            const prio = isPrioritySource(p)

            if (playing) {
                if (prio) return p
                if (!playingAny) playingAny = p
            }
            if (p === _lastActivePlayer) lastFallback = p
            if (prio && !priorityFallback) priorityFallback = p
            if (!anyFallback) anyFallback = p
        }

        return playingAny || lastFallback || priorityFallback || anyFallback
    }

    readonly property int activePlayerIndex: activePlayer ? players.indexOf(activePlayer) : -1
    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool hasActivePlayer: hasPlayer
    readonly property string identity: activePlayer ? (activePlayer.identity || Core.I18n.tr("Reproductor", "Player")) : ""
    readonly property string sourceLabel: activePlayer ? sourceLabelFor(activePlayer) : ""
    readonly property string title: activePlayer ? cleanTitleFor(activePlayer) : ""
    readonly property string artist: activePlayer ? (activePlayer.trackArtist || "").trim() : ""
    readonly property string album: activePlayer ? (activePlayer.trackAlbum || "").trim() : ""
    readonly property string artUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""
    readonly property bool isPlaying: activePlayer
        ? (activePlayer.playbackState === MprisPlaybackState.Playing || activePlayer.isPlaying)
        : false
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

    function queryRealPosition() {
        if (!activePlayer) {
            position = 0.0
            return
        }
        const bus = activePlayer.dbusName || ""
        if (bus === "") {
            syncPosition()
            return
        }
        if (_posQueryProc.running) {
            _pendingPosQuery = true
            return
        }
        _posQueryProc.command = [
            "busctl", "--user", "get-property",
            bus, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Position"
        ]
        _posQueryProc.running = true
    }

    function scheduleResync() {
        queryRealPosition()
        _resync150.restart()
        _resync450.restart()
    }

    onActivePlayerChanged: {
        if (activePlayer) {
            const nextPlayer = activePlayer
            Qt.callLater(() => {
                if (root._lastActivePlayer !== nextPlayer) {
                    root._lastActivePlayer = nextPlayer
                }
            })
        }
        syncPosition()
        queryRealPosition()
    }

    onPlayersChanged: {
        if (preferredPlayer && players.indexOf(preferredPlayer) === -1) {
            preferredPlayer = null
        }
        if (_lastActivePlayer && players.indexOf(_lastActivePlayer) === -1) {
            _lastActivePlayer = null
        }
    }

    property Process _posQueryProc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (text || "").trim()
                const match = raw.match(/(-?\d+)/)
                if (match) {
                    const usecs = Number(match[1])
                    if (!isNaN(usecs)) {
                        root.position = Math.max(0.0, usecs / 1000000.0)
                        return
                    }
                }
                root.syncPosition()
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.syncPosition()
            }
            if (root._pendingPosQuery) {
                root._pendingPosQuery = false
                root.queryRealPosition()
            }
        }
    }

    property Timer _resync150: Timer {
        interval: 150
        repeat: false
        onTriggered: root.queryRealPosition()
    }

    property Timer _resync450: Timer {
        interval: 450
        repeat: false
        onTriggered: root.queryRealPosition()
    }

    property Connections _shellConn: Connections {
        target: Core.ShellState
        function onActiveModeChanged() {
            if (Core.ShellState.activeMode === "media") {
                root.syncPosition()
                root.queryRealPosition()
            }
        }
    }

    property Connections _playerConn: Connections {
        target: root.activePlayer
        function onPositionChanged() { root.syncPosition() }
        function onPostTrackChanged() { root.scheduleResync() }
        function onPlaybackStateChanged() { root.scheduleResync() }
    }

    // Poll real D-Bus MPRIS position while playing AND media popup is open
    property Timer _posTimer: Timer {
        interval: 1000
        running: root.hasPlayer && root.isPlaying && Core.ShellState.activeMode === "media"
        repeat: true
        onTriggered: root.queryRealPosition()
    }

    function formatTime(secs) {
        if (!secs || secs < 0 || isNaN(secs)) return "0:00"
        const total = Math.floor(secs)
        const hours = Math.floor(total / 3600)
        const mins = Math.floor((total % 3600) / 60)
        const rem = total % 60
        const secStr = rem < 10 ? ("0" + rem) : String(rem)
        if (hours > 0) {
            const minStr = mins < 10 ? ("0" + mins) : String(mins)
            return hours + ":" + minStr + ":" + secStr
        }
        return mins + ":" + secStr
    }

    function togglePlayPause() {
        if (!activePlayer) return
        if (activePlayer.canTogglePlaying) {
            activePlayer.togglePlaying()
        } else if (isPlaying && activePlayer.canPause) {
            activePlayer.pause()
        } else if (!isPlaying && activePlayer.canPlay) {
            activePlayer.play()
        }
        scheduleResync()
    }

    function playPause() {
        togglePlayPause()
    }

    function next() {
        if (activePlayer && activePlayer.canGoNext) {
            activePlayer.next()
            scheduleResync()
        }
    }

    function previous() {
        if (activePlayer && activePlayer.canGoPrevious) {
            activePlayer.previous()
            scheduleResync()
        }
    }

    function seek(posSeconds) {
        if (!canSeek) return
        const targetPos = Math.max(0.0, Math.min(length, posSeconds))
        activePlayer.position = targetPos
        position = targetPos
        scheduleResync()
    }

    function seekToRatio(ratio) {
        if (!canSeek) return
        seek(Math.max(0.0, Math.min(1.0, ratio)) * length)
    }

    function seekRatio(ratio) {
        seekToRatio(ratio)
    }

    function selectPlayer(player) {
        preferredPlayer = player
        syncPosition()
    }

    function cyclePlayer() {
        if (players.length <= 1) return
        const cur = activePlayerIndex >= 0 ? activePlayerIndex : 0
        const nextIdx = (cur + 1) % players.length
        preferredPlayer = players[nextIdx]
        syncPosition()
    }
}
