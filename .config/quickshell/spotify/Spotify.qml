// Spotify: playback state and controls, shared by the Spotify window and the music widget.
//
// Sound comes from Spotify Soloist, Spotify's own background player (soloist.service).
// Its state is streamed by `soloist ctl trace`, simple commands go through `soloist ctl`.
// Lists, search, likes and "play this" use the Spotify Web API (sign-in: spotify-auth.py).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/soloist"
    readonly property string deviceName: "Quickshell"    // --device-name in soloist.service

    // ---------- Playback state ----------
    property bool connected: false      // soloist is running
    property bool isActive: false       // this computer is the one playing, not the phone
    property string status: "idle"      // idle, playing, paused, buffering
    property var track: null            // see fromEntity()
    property string contextUri: ""
    property int volume: 0
    property bool shuffle: false
    property string repeat: "off"       // off, context, track
    property var upcoming: []
    readonly property bool playing: status === "playing" || status === "buffering"
    readonly property real duration: track?.duration ?? 0

    property var anchor: ({ position_ms: 0, timestamp_ms: 0, speed: 0 })
    property real now: Date.now()
    readonly property real position: Math.max(0, Math.min(duration,
        anchor.position_ms + (playing ? Math.max(0, now - anchor.timestamp_ms) * anchor.speed : 0)))
    Timer { running: root.playing; interval: 500; repeat: true; onTriggered: root.now = Date.now() }

    function fromEntity(e) {
        if (!e) return null
        const d = e.decorations ?? {}, covers = d.visual_identity?.cover ?? []
        const creators = (d.creators ?? []).map(c => c.entity)
        return {
            uri: e.uri,
            name: d.identity?.name ?? "",
            artists: creators.map(c => c.decorations?.identity?.name ?? "").join(", "),
            album: d.parent?.entity?.decorations?.identity?.name ?? "",
            cover: (covers.find(c => c.size === "default") ?? covers[0])?.url ?? "",
            coverLarge: (covers.find(c => c.size === "large") ?? covers[0])?.url ?? "",
            duration: d.playback?.duration_ms ?? 0
        }
    }
    function setAnchor(p) { if (p) { now = Date.now(); anchor = p } }
    function setOptions(o) { if (o) { shuffle = o.shuffle; repeat = o.repeat } }

    function handle(e) {
        switch (e.type) {
        case "auth_state":
        case "device_changed": isActive = e.is_active; break
        case "playback_state":
            isActive = e.is_active
            track = fromEntity(e.item)
            contextUri = e.context?.uri ?? ""
            volume = e.volume
            setOptions(e.options)
            setAnchor(e.position)
            status = e.status
            break
        case "track_changed": track = fromEntity(e.item); break
        case "playback_changed": status = e.status; now = Date.now(); break
        case "position_sync": setAnchor(e.position); break
        case "volume_changed": if (!volumeTimer.running) volume = e.volume; break
        case "options_changed": setOptions(e.options); break
        case "context_changed": contextUri = e.context?.uri ?? ""; break
        case "queue_changed": upcoming = e.upcoming.map(q => fromEntity(q.item)); break
        }
    }

    Process {
        id: trace
        running: true
        command: [root.bin, "ctl", "trace"]
        // Every line is "<time> <json>"
        stdout: SplitParser {
            onRead: line => {
                const i = line.indexOf("{")
                if (i < 0) return
                root.connected = true
                try { root.handle(JSON.parse(line.slice(i))) } catch (e) { console.warn("soloist:", e) }
            }
        }
        onRunningChanged: if (!running) {
            root.connected = false
            root.isActive = false
            root.status = "idle"
            retry.restart()
        }
    }
    Timer { id: retry; interval: 10000; onTriggered: trace.running = true }
    function reconnect() { if (!trace.running) trace.running = true }

    // ---------- Controls ----------
    function ctl(...args) { Quickshell.execDetached([bin, "ctl", ...args.map(String)]) }

    function toggle() {
        if (playing) ctl("pause")
        else if (isActive && track) ctl("play")
        // Paused on the phone: bring the music here
        else withDevice(id => api("PUT", "/me/player", { device_ids: [id], play: true }))
    }
    function next() { ctl("next") }
    function previous() { ctl("prev") }
    function seek(ms) {
        ms = Math.round(Math.max(0, Math.min(duration, ms)))
        setAnchor({ position_ms: ms, timestamp_ms: Date.now(), speed: anchor.speed })
        ctl("seek", ms)
    }
    function toggleShuffle() { ctl("shuffle", shuffle ? "off" : "on") }
    function cycleRepeat() { ctl("repeat", repeat === "off" ? "context" : repeat === "context" ? "track" : "off") }
    function addToQueue(uri) { ctl("add-to-queue", uri) }
    // The queue has no "jump to": skip as many times as needed
    function skipTo(index) {
        const n = Math.min(10, index + 1)
        Quickshell.execDetached(["sh", "-c", 'i=0; while [ $i -lt "$2" ]; do "$1" ctl next || exit; i=$((i+1)); sleep 0.15; done', "sh", bin, String(n)])
    }
    function setVolume(v) {
        volume = Math.round(Math.max(0, Math.min(100, v)))
        if (!volumeTimer.running) volumeTimer.start()
    }
    Timer { id: volumeTimer; interval: 80; onTriggered: root.ctl("volume", root.volume) }

    // context: an album, playlist or artist, started at the track `uri` (optional)
    function playContext(context, uri) {
        play(uri ? { context_uri: context, offset: { uri: uri } } : { context_uri: context })
    }
    // A plain list of tracks, for example search results or liked songs
    function playTracks(uris, index) {
        const start = Math.max(0, Math.min(index, uris.length - 100))
        play({ uris: uris.slice(start, start + 100), offset: { position: index - start } })
    }
    function play(body) { withDevice(id => api("PUT", "/me/player/play?device_id=" + id, body)) }

    property string deviceId: ""
    function withDevice(callback) {
        if (deviceId) return callback(deviceId)
        api("GET", "/me/player/devices", null, reply => {
            deviceId = reply.devices.find(d => d.name === deviceName)?.id ?? ""
            if (deviceId) callback(deviceId)
            else error = connected ? "Spotify does not see this computer yet, try again" : "Soloist is not running"
        })
    }
    onConnectedChanged: deviceId = ""

    // ---------- Web API ----------
    property string error: ""
    property bool signedIn: true
    property string token: ""
    property real expires: 0
    property var waiting: []

    Process {
        id: tokenProc
        command: ["python3", Quickshell.shellDir + "/spotify/spotify-auth.py", "token"]
        stdout: StdioCollector { id: tokenOut }
        onExited: code => {
            const callbacks = root.waiting
            root.waiting = []
            root.signedIn = code !== 2
            if (code !== 0) {
                root.error = code === 2 ? "Not signed in to Spotify" : "No connection to Spotify"
                return
            }
            const reply = JSON.parse(tokenOut.text)
            root.token = reply.token
            root.expires = reply.expires
            callbacks.forEach(c => c())
        }
    }
    function withToken(callback) {
        if (token && Date.now() / 1000 < expires - 60) return callback()
        waiting.push(callback)
        tokenProc.running = true
    }

    // done(reply) is called on success only; failures end up in `error`
    function api(method, path, body, done, retried) {
        withToken(() => {
            const xhr = new XMLHttpRequest()
            xhr.onreadystatechange = () => {
                if (xhr.readyState !== XMLHttpRequest.DONE) return
                if (xhr.status >= 200 && xhr.status < 300) {
                    error = ""
                    if (!done) return
                    let reply = null
                    try { reply = JSON.parse(xhr.responseText) } catch (e) {}   // many replies are empty
                    done(reply)
                } else if (xhr.status === 401 && !retried) {
                    token = ""
                    api(method, path, body, done, true)
                } else {
                    if (xhr.status === 404) deviceId = ""
                    let message = ""
                    try { message = JSON.parse(xhr.responseText).error.message } catch (e) {}
                    error = xhr.status === 0 ? "No connection to Spotify"
                        : xhr.status === 429 ? "Too many requests, try again later"
                        : "Spotify: " + (message || "error " + xhr.status)
                    console.warn("spotify:", method, path.split("?")[0], xhr.status, message)
                }
            }
            xhr.open(method, "https://api.spotify.com/v1" + path)
            xhr.setRequestHeader("Authorization", "Bearer " + token)
            if (body) xhr.setRequestHeader("Content-Type", "application/json")
            xhr.send(body ? JSON.stringify(body) : method === "GET" ? undefined : "")
        })
    }

    // ---------- Likes ----------
    property var liked: ({})             // track uri -> bool, only what has been looked up
    readonly property bool currentLiked: liked[track?.uri] ?? false
    function setLiked(uri, value) { liked = Object.assign({}, liked, { [uri]: value }) }
    function checkLiked() {
        const uri = track?.uri ?? ""
        if (!uri.startsWith("spotify:track:") || uri in liked) return
        api("GET", "/me/library/contains?uris=" + encodeURIComponent(uri), null, reply => setLiked(uri, reply[0]))
    }
    function toggleLike() {
        const uri = track?.uri ?? ""
        if (!uri.startsWith("spotify:track:")) return
        const value = !currentLiked
        api(value ? "PUT" : "DELETE", "/me/library?uris=" + encodeURIComponent(uri), null, () => setLiked(uri, value))
    }

    // ---------- The same shape as an MPRIS player, for the music widget ----------
    // (Soloist has no MPRIS support of its own)
    readonly property QtObject player: QtObject {
        readonly property string dbusName: "soloist"
        readonly property string identity: "Spotify"
        readonly property bool isPlaying: root.playing
        readonly property string trackTitle: root.track?.name ?? ""
        readonly property string trackArtist: root.track?.artists ?? ""
        readonly property string trackAlbum: root.track?.album ?? ""
        readonly property string trackArtUrl: root.track?.coverLarge ?? ""
        readonly property real position: root.position / 1000
        readonly property real length: root.duration / 1000
        readonly property bool lengthSupported: true
        readonly property bool canSeek: root.duration > 0
        readonly property bool canTogglePlaying: true
        readonly property bool canGoNext: true
        readonly property bool canGoPrevious: true
        readonly property bool shuffleSupported: true
        readonly property bool shuffle: root.shuffle
        readonly property bool loopSupported: true
        readonly property int loopState: root.repeat === "track" ? MprisLoopState.Track
            : root.repeat === "context" ? MprisLoopState.Playlist : MprisLoopState.None
        function togglePlaying() { root.toggle() }
        function next() { root.next() }
        function previous() { root.previous() }
        function seekTo(seconds) { root.seek(seconds * 1000) }
        function toggleShuffle() { root.toggleShuffle() }
        function cycleLoop() { root.cycleRepeat() }
    }
    readonly property bool hasPlayer: connected && isActive && track !== null
}
