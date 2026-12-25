pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../logic/StreamsLogic.js" as Streams
import "../logic/SubtitleParser.js" as SubParser

// Unified video playback controller with Built-in QtMultimedia player, mpv IPC, VLC, and near-native OpenSubtitles.
Singleton {
    id: root

    property string phase: "idle" // idle | finding | choosing | resolving | playing
    property string activeBackend: "builtin" // builtin | mpv | vlc | celluloid | haruna
    property bool builtinOpen: false
    property var currentItem: null
    property var currentEpisode: null
    property var currentStream: null
    property string resolvedUrl: ""
    property var foundStreams: []
    property var foundSubtitles: []
    property var selectedSubtitle: null
    property var subtitleCues: []
    property string activeSubLabel: ""
    property string errorMessage: ""
    property string statusNote: ""

    // Near-native OpenSubtitles live search/download state
    property var openSubResults: []
    property bool openSubLoading: false
    property string openSubError: ""
    property string _openSubQueryJson: ""

    // Live playback properties
    property real position: 0
    property real duration: 0
    property bool paused: false
    property real playbackRate: 1.0
    property real volume: 0.9
    property bool muted: false
    property real subtitleDelay: 0
    property bool fullscreen: false
    property var mpvTracks: []
    property var mpvAudioTrack: "no"
    property var mpvSubTrack: "no"
    property bool mpvLinked: false
    property int _mpvAttempts: 0
    property int _ticket: 0
    property int _waiting: 0
    property bool _mpvClosing: false // told to end, and still there
    property bool _mpvQueued: false
    property var _cliItem: null     // what a program of the community was opened for

    readonly property bool active: root.phase === "playing" && root.currentItem !== null
    readonly property var nextEpisodeObj: {
        if (root.currentStream?.cli) return null // the next one is chosen in the program's own window
        if (!root.currentItem || !root.currentEpisode || !Array.isArray(root.currentItem.episodesList)) return null
        const list = root.currentItem.episodesList
        for (let i = 0; i < list.length - 1; i++) {
            const ep = list[i]
            if (Number(ep.episode) === Number(root.currentEpisode.episode)
                && Number(ep.season || 0) === Number(root.currentEpisode.season || 0)) {
                return list[i + 1]
            }
        }
        return null
    }
    readonly property string controlSocketPath: {
        const runtime = String(Quickshell.env("XDG_RUNTIME_DIR") || "")
        return runtime.startsWith("/") && runtime.length < 280
            ? runtime + "/media-corner-mpv-" + Quickshell.processId + ".sock" : ""
    }

    function beginWatch(item: var, episode: var): void {
        if (!item) return
        root._ticket++
        root._leaveCurrent()
        root.currentItem = item
        root.currentEpisode = episode || null
        root.foundStreams = []
        root.foundSubtitles = []
        root.openSubResults = []
        root.openSubError = ""
        root.selectedSubtitle = null
        root.subtitleCues = []
        root.activeSubLabel = ""
        root.errorMessage = ""
        root.statusNote = ""

        if (item.localPath && item.localPath.length > 0) {
            const url = "file://" + item.localPath
            root.playStream({ name: item.title, url: url, source: Translation.tr("Local file"), host: "local", isLocal: true }, Corner.defaultPlayer, true)
            return
        }

        if (item.streamPageUrl || item.directUrl) {
            root.phase = "resolving"
            root.statusNote = Translation.tr("Resolving stream…")
            Corner.watchSheetOpen = true
            if (item.directUrl && Streams.mediaUrl(item.directUrl, false)) {
                root.foundStreams = [{ name: item.title, url: item.directUrl, source: item.sourceType || "Stream", host: Streams.hostOf(item.directUrl) }]
                root.phase = "choosing"
                root.playStream(root.foundStreams[0], Corner.defaultPlayer, true)
                return
            }
            root._resolveExternalUrl(item.streamPageUrl)
            return
        }

        root.phase = "finding"
        Corner.watchSheetOpen = true
        const addons = SourceStore.stremioStreamAddons
        const subAddons = SourceStore.stremioSubtitleAddons
        if (addons.length === 0 && subAddons.length === 0) { root.phase = "choosing"; return }
        const ticket = root._ticket
        if (item.kind === "anime") {
            const query = "filter[externalSite]=anilist/anime&filter[externalId]=" + Number(item.id) + "&include=item"
            Net.ask("https://kitsu.app/api/edge/mappings?" + query, "", b => Streams.kitsuIdFrom(b), (kitsuId, err) => {
                if (ticket !== root._ticket) return
                root._queryAddons(addons, subAddons, err ? "" : kitsuId, ticket)
            })
        } else {
            root._queryAddons(addons, subAddons, "", ticket)
        }
    }

    // Saves where the last one was before the names change, so the new one never starts at the old one's minute.
    function _leaveCurrent(): void {
        root.stopPlayback(false)
        root.position = 0
        root.duration = 0
        root.currentStream = null
    }

    function playNextEpisode(): void {
        if (!root.currentItem || !root.nextEpisodeObj) return
        root.beginWatch(root.currentItem, root.nextEpisodeObj)
    }

    function _queryAddons(addons: var, subAddons: var, kitsuId: string, ticket: int): void {
        const tasks = []
        for (let i = 0; i < addons.length; i++) {
            const p = Streams.pathFor(addons[i], root.currentItem, root.currentEpisode, kitsuId, "stream")
            if (p) tasks.push({ addon: addons[i], kind: "stream", path: p })
        }
        for (let j = 0; j < subAddons.length; j++) {
            const sp = Streams.pathFor(subAddons[j], root.currentItem, root.currentEpisode, kitsuId, "subtitles")
            if (sp) tasks.push({ addon: subAddons[j], kind: "subtitles", path: sp })
        }
        root._waiting = tasks.length
        if (root._waiting === 0) { root.phase = "choosing"; return }
        for (let k = 0; k < tasks.length; k++) {
            const t = tasks[k]
            const url = Streams.baseOf(t.addon.url) + "/" + t.kind + "/" + t.path + ".json"
            const label = t.addon.alias || t.addon.name
            Net.ask(url, "", b => t.kind === "stream" ? Streams.streamsFrom(b, label) : Streams.subtitlesFrom(b, label), (res, err) => {
                if (ticket !== root._ticket) return
                if (!err && Array.isArray(res)) {
                    if (t.kind === "stream") root.foundStreams = root.foundStreams.concat(res)
                    else root.foundSubtitles = root.foundSubtitles.concat(res)
                }
                if (--root._waiting <= 0) {
                    root.phase = "choosing"
                    if (Corner.subtitleAutoSelect && root.foundSubtitles.length > 0 && !root.selectedSubtitle) {
                        const want = String(Corner.subtitleLanguage || "eng").toLowerCase()
                        root.selectedSubtitle = root.foundSubtitles.find(s => s.lang === want) || root.foundSubtitles[0]
                    }
                }
            })
        }
    }

    function _resolveExternalUrl(pageUrl: string): void {
        if (!Streams.mediaUrl(pageUrl, false)) {
            root.errorMessage = Translation.tr("Invalid stream address")
            root.phase = "choosing"
            return
        }
        resolveProc.command = ["python3", Corner.scriptPath("cli_bridge.py"), "resolve", pageUrl, Corner.playerMaxQuality]
        resolveProc.running = true
    }

    function playStream(stream: var, backend: string, shouldResume: bool): void {
        if (!stream || !Streams.mediaUrl(stream.url, Boolean(stream.isLocal))) {
            root.errorMessage = Translation.tr("Stream URL is not allowed or invalid")
            return
        }
        root.stopPlayback(false)
        root.currentStream = stream
        root.resolvedUrl = stream.url
        root.errorMessage = ""
        const chosen = backend || Corner.defaultPlayer || "builtin"
        root.activeBackend = chosen
        const key = Streams.watchKey(root.currentItem, root.currentEpisode)
        const startAt = shouldResume ? ProfileStore.resumePosition(key) : 0
        root.position = startAt
        root.duration = 0
        root.paused = false
        root.subtitleDelay = 0
        root.subtitleCues = []

        if (chosen === "builtin") {
            root.phase = "playing"
            root.builtinOpen = true
            Corner.watchSheetOpen = false
            if (root.selectedSubtitle && Streams.mediaUrl(root.selectedSubtitle.url, false)) {
                root.loadExternalSubtitle(root.selectedSubtitle.url, root.selectedSubtitle.name)
            }
            return
        }
        if (chosen === "mpv") { root._launchMpv(stream, startAt); return }
        root._launchExternalPlayer(chosen, stream, startAt)
    }

    function handoffToExternal(backend: string): void {
        if (!root.currentStream) return
        root.saveProgressNow()
        root.builtinOpen = false
        root.playStream(root.currentStream, backend, true)
    }

    function loadExternalSubtitle(url: string, label: string): void {
        if (!Streams.mediaUrl(url, false)) return
        Net.askText(url, (text, err) => {
            if (!err && text) {
                root.subtitleCues = SubParser.parse(text)
                root.activeSubLabel = String(label || "Subtitles")
            }
        })
    }

    function clearExternalSubtitle(): void {
        root.subtitleCues = []
        root.activeSubLabel = ""
        root.selectedSubtitle = null
    }

    function searchOpenSubtitles(customQuery: string, lang: string): void {
        if (!Corner.open || openSubSearchProc.running) return
        root.openSubLoading = true
        root.openSubError = ""
        const item = root.currentItem || {}
        const ep = root.currentEpisode || {}
        const imdb = /^tt\d+$/.test(String(item.id || "")) ? String(item.id) : ""
        root._openSubQueryJson = JSON.stringify({
            query: String(customQuery || item.title || ""),
            imdbId: customQuery ? "" : imdb,
            lang: String(lang || Corner.subtitleLanguage || "eng"),
            season: ep.season ? String(ep.season) : "",
            episode: ep.episode ? String(ep.episode) : ""
        })
        openSubSearchProc.running = true
    }

    function applyOpenSubtitle(entry: var): void {
        if (!entry || !entry.fileId || openSubDownloadProc.running) return
        root.openSubLoading = true
        root.openSubError = ""
        root._pendingSubLabel = String(entry.name || "OpenSubtitles")
        openSubDownloadProc.command = ["python3", Corner.scriptPath("opensubtitles.py"), "download", String(entry.fileId)]
        openSubDownloadProc.running = true
    }
    property string _pendingSubLabel: ""

    function subtitleTextAt(seconds: real): string {
        return SubParser.activeCue(root.subtitleCues, seconds, root.subtitleDelay)
    }

    function launchOptionalCli(cliId: string, query: string): void {
        if (!SourceStore.isCliEnabled(cliId)) {
            root.errorMessage = Translation.tr("Turn this program on first, in Settings under Programs")
            return
        }
        root._cliItem = root.currentItem
        cliLauncher.command = ["python3", Corner.scriptPath("cli_bridge.py"), "launch", cliId, String(query || ""), Corner.defaultPlayer]
        cliLauncher.running = true
        Corner.watchSheetOpen = false
    }

    // An episode chosen in ani-cli. False sends it back to the real mpv.
    function playFromCli(request: string): bool {
        if (!Corner.open || !root._cliItem) return false
        let asked
        try { asked = JSON.parse(request) } catch (e) { return false }
        if (!asked || !Streams.mediaUrl(asked.url, false) || (asked.audio && !Streams.mediaUrl(asked.audio, false))) return false
        const mpv = Boolean(SourceStore.detectedTools["mpv"])
        if (asked.audio && !mpv) return false
        const item = root._cliItem
        const number = Number(asked.episode || 0)
        root._ticket++
        root._leaveCurrent()
        root.currentItem = item
        root.currentEpisode = number > 0 ? ((item.episodesList ?? []).find(e => Number(e.episode) === number) ?? { episode: number }) : null
        root.selectedSubtitle = asked.sub && Streams.mediaUrl(asked.sub, false) ? { url: asked.sub, name: Translation.tr("Subtitles") } : null
        root.activeSubLabel = ""
        const stream = { name: String(asked.title || item.title), url: asked.url, source: "ani-cli", host: Streams.hostOf(asked.url), cli: true,
            referer: asked.referer || "", origin: asked.origin || "", audio: asked.audio || "", hls: Boolean(asked.hls) }
        root.foundStreams = [stream]
        // The window's own player takes one address and no headers.
        root.playStream(stream, asked.audio || Corner.defaultPlayer === "mpv" ? "mpv" : "builtin", true)
        return true
    }

    function _launchMpv(stream: var, startAt: real): void {
        const args = ["mpv", "--ytdl=no", "--keep-open=no", "--terminal", "--no-really-quiet", "--no-input-terminal",
            "--term-status-msg=@@POS ${=time-pos} ${=duration} ${vo-configured}"]
        if (Corner.playerMpvHwdec) args.push("--hwdec=auto-safe")
        if (root.controlSocketPath.length > 0) args.push("--input-ipc-server=" + root.controlSocketPath)
        if (root.selectedSubtitle && Streams.mediaUrl(root.selectedSubtitle.url, false)) args.push("--sub-file=" + root.selectedSubtitle.url)
        if (stream.referer && Streams.mediaUrl(stream.referer, false)) args.push("--referrer=" + stream.referer)
        if (stream.origin && Streams.mediaUrl(stream.origin, false)) args.push("--http-header-fields=Origin: " + stream.origin)
        if (stream.audio) args.push("--audio-file=" + stream.audio)
        if (stream.hls) args.push("--demuxer-lavf-format=hls")
        if (startAt > 0) args.push("--start=" + Math.floor(startAt))
        args.push("--", stream.url)
        root.mpvLinked = false
        root._mpvAttempts = 0
        root.mpvTracks = []
        root.phase = "playing"
        Corner.watchSheetOpen = false
        mpvProc.command = args
        if (root._mpvClosing) root._mpvQueued = true
        else mpvProc.running = true
    }

    function _launchExternalPlayer(playerId: string, stream: var, startAt: real): void {
        const allowed = { vlc: "vlc", celluloid: "celluloid", haruna: "haruna" }
        const bin = allowed[playerId]
        if (!bin) return
        const args = [bin]
        if (playerId === "vlc") {
            if (startAt > 0) args.push("--start-time=" + Math.floor(startAt))
            if (root.selectedSubtitle && Streams.mediaUrl(root.selectedSubtitle.url, false)) args.push("--sub-file=" + root.selectedSubtitle.url)
        }
        args.push("--", stream.url)
        root.phase = "playing"
        Corner.watchSheetOpen = false
        Quickshell.execDetached(args)
    }

    function saveProgressNow(): void {
        if (!root.currentItem || root.position <= 5) return
        const key = Streams.watchKey(root.currentItem, root.currentEpisode)
        ProfileStore.saveWatchProgress(key, root.currentItem, root.currentEpisode, root.position, root.duration)
    }

    function stopPlayback(resetPhase = true): void {
        root.saveProgressNow()
        root.builtinOpen = false
        mpvSocketLoader.active = false
        root.mpvLinked = false
        root._mpvQueued = false
        if (mpvProc.running && !root._mpvClosing) { root._mpvClosing = true; mpvProc.running = false }
        if (resetPhase) { root.phase = "idle"; root.resolvedUrl = "" }
    }

    function sendMpv(cmd: var): void {
        if (!root.mpvLinked || !mpvSocketLoader.item) return
        mpvSocketLoader.item.write(JSON.stringify({ command: cmd }) + "\n")
        mpvSocketLoader.item.flush()
    }

    function togglePause(): void {
        if (root.activeBackend === "mpv") root.sendMpv(["cycle", "pause"])
        else root.paused = !root.paused
    }

    function seekTo(seconds: real): void {
        const target = Math.max(0, root.duration > 0 ? Math.min(root.duration, seconds) : seconds)
        if (root.activeBackend === "mpv") root.sendMpv(["seek", target, "absolute"])
        else root.seekRequested(target)
    }

    signal seekRequested(real seconds)

    Process {
        id: openSubSearchProc
        stdinEnabled: true
        command: ["python3", Corner.scriptPath("opensubtitles.py"), "search"]
        onStarted: { openSubSearchProc.write(root._openSubQueryJson + "\n"); openSubSearchProc.stdinEnabled = false }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    root.openSubResults = Array.isArray(data.subtitles) ? data.subtitles : []
                    root.openSubError = String(data.error || "")
                } catch (e) { root.openSubError = Translation.tr("OpenSubtitles search failed") }
            }
        }
        onExited: { openSubSearchProc.stdinEnabled = true; root.openSubLoading = false }
    }

    Process {
        id: openSubDownloadProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.openSubLoading = false
                try {
                    const data = JSON.parse(text)
                    if (data.error) { root.openSubError = String(data.error); return }
                    if (data.text) {
                        root.subtitleCues = SubParser.parse(data.text)
                        root.activeSubLabel = root._pendingSubLabel
                        if (root.activeBackend === "mpv" && data.url) root.sendMpv(["sub-add", data.url, "select"])
                    }
                } catch (e) { root.openSubError = Translation.tr("Could not load subtitle file") }
            }
        }
    }

    Process {
        id: resolveProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.url && Streams.mediaUrl(data.url, false)) {
                        const s = { name: data.title || root.currentItem.title, url: data.url, source: data.extractor || "Stream", host: Streams.hostOf(data.url) }
                        root.foundStreams = [s]
                        root.phase = "choosing"
                        root.playStream(s, Corner.defaultPlayer, true)
                    } else {
                        root.errorMessage = String(data.error || Translation.tr("Could not resolve playable stream"))
                        root.phase = "choosing"
                    }
                } catch (e) {
                    root.errorMessage = Translation.tr("Stream resolver failed")
                    root.phase = "choosing"
                }
            }
        }
    }

    Process {
        id: cliLauncher
        stderr: StdioCollector {
            onStreamFinished: { if (text.trim().length > 0) root.errorMessage = text.trim().slice(0, 180) }
        }
    }

    Process {
        id: mpvProc
        stdout: SplitParser {
            onRead: line => {
                const st = Streams.statusFrom(line)
                if (!st || root._mpvClosing) return
                root.position = st.position
                root.duration = st.duration
            }
        }
        onExited: code => {
            // Closed from here: its minute is already saved, and what plays now is something else.
            if (root._mpvClosing) {
                root._mpvClosing = false
                if (root._mpvQueued) mpvAgain.restart()
                return
            }
            root.saveProgressNow()
            mpvSocketLoader.active = false
            root.mpvLinked = false
            if (root.activeBackend === "mpv") root.phase = "idle"
            if (code !== 0 && code !== 4) root.errorMessage = Translation.tr("mpv exited with an error. Try another stream or player.")
        }
    }

    Timer { id: mpvAgain; interval: 0; onTriggered: if (root._mpvQueued) { root._mpvQueued = false; mpvProc.running = true } }

    Loader {
        id: mpvSocketLoader
        active: false
        sourceComponent: Socket {
            path: root.controlSocketPath
            connected: true
            onConnectionStateChanged: {
                root.mpvLinked = connected
                if (connected) {
                    write(JSON.stringify({ command: ["observe_property", 1, "pause"] }) + "\n")
                    write(JSON.stringify({ command: ["observe_property", 2, "sub-delay"] }) + "\n")
                    write(JSON.stringify({ command: ["observe_property", 3, "track-list"] }) + "\n")
                    write(JSON.stringify({ command: ["observe_property", 4, "aid"] }) + "\n")
                    write(JSON.stringify({ command: ["observe_property", 5, "sid"] }) + "\n")
                    flush()
                }
            }
            parser: SplitParser {
                onRead: line => {
                    if (line.length > 65536) return
                    try {
                        const msg = JSON.parse(line)
                        if (msg.event === "property-change" && msg.name === "pause" && typeof msg.data === "boolean") root.paused = msg.data
                        if (msg.event === "property-change" && msg.name === "sub-delay" && typeof msg.data === "number") root.subtitleDelay = msg.data
                        if (msg.event === "property-change" && msg.name === "track-list") root.mpvTracks = Streams.playbackTracks(msg.data)
                        if (msg.event === "property-change" && msg.name === "aid") root.mpvAudioTrack = msg.data === false ? "no" : msg.data
                        if (msg.event === "property-change" && msg.name === "sid") root.mpvSubTrack = msg.data === false ? "no" : msg.data
                    } catch (e) {}
                }
            }
        }
    }

    Timer {
        interval: 300
        repeat: true
        running: Corner.open && root.activeBackend === "mpv" && mpvProc.running && !root._mpvClosing && !root.mpvLinked && root._mpvAttempts < 35
        onTriggered: { root._mpvAttempts++; mpvSocketLoader.active = false; mpvSocketLoader.active = true }
    }

    Timer {
        interval: 15000
        repeat: true
        running: Corner.open && root.phase === "playing"
        onTriggered: root.saveProgressNow()
    }

    Connections {
        target: Corner
        function onOpenChanged(): void {
            if (!Corner.open) {
                resolveProc.running = false
                openSubSearchProc.running = false
                openSubDownloadProc.running = false
                root.stopPlayback(true)
            }
        }
    }
}
