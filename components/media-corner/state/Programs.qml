pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../logic/StreamsLogic.js" as Streams

// The programs of the community that the person installed and turned on. ani-cli and ani-cli-mx answer in the watch sheet;
// mov-cli keeps its own terminal.
Singleton {
    id: root

    property string asking: "" // the program at work, or ""
    property string failed: "" // the one that found nothing, to try again
    property string _pick: ""
    property string _backend: ""

    // pick: the title chosen from its list, or "" to let the one with the same name through.
    function ask(cli: string, pick: string, backend: string): void {
        if (finder.running || !PlayerState.currentItem || !SourceStore.isCliEnabled(cli)) return
        PlayerState.foundStreams = []
        PlayerState.errorMessage = ""
        PlayerState.phase = "finding"
        root.asking = cli
        root.failed = ""
        root._pick = pick
        root._backend = backend
        Corner.watchSheetOpen = true
        finder.command = ["python3", Corner.scriptPath("ask_cli.py"), cli, String(PlayerState.currentItem.title),
            String(PlayerState.currentEpisode?.episode || 1), pick]
        finder.running = true
    }

    function openTerminal(cli: string): void {
        if (!SourceStore.isCliEnabled(cli)) return
        launcher.command = ["python3", Corner.scriptPath("cli_bridge.py"), "launch", cli, String(PlayerState.currentItem?.title ?? ""), Corner.defaultPlayer]
        launcher.running = true
        Corner.watchSheetOpen = false
    }

    function _answered(text: string): void {
        const cli = root.asking
        if (!cli) return
        root.asking = ""
        PlayerState.phase = "choosing"
        let got = {}
        try { got = JSON.parse(text) } catch (e) { got = { error: cli + ": " + Translation.tr("Stream resolver failed") } }
        if (got.choices) {
            PlayerState.foundStreams = got.choices.map(line => ({ name: line.replace(/^\d+ /, ""), source: cli, cli: cli, pick: line }))
            return
        }
        if (!got.stream) { root.failed = cli; PlayerState.errorMessage = String(got.error || ""); return }
        const s = got.stream
        // The window's own player takes one address: a separate audio track is for mpv.
        const apart = Streams.mediaUrl(s.audio, false)
        if (apart && !SourceStore.detectedTools["mpv"]) { PlayerState.errorMessage = Translation.tr("This one needs mpv, and it is not installed"); return }
        PlayerState.selectedSubtitle = Streams.mediaUrl(s.sub, false) ? { url: s.sub, name: Translation.tr("Subtitles") } : null
        PlayerState.playStream({ name: PlayerState.currentItem.title, url: s.url, source: cli, host: Streams.hostOf(s.url), cli: cli, pick: root._pick,
            referer: s.referer, origin: s.origin, audio: apart ? s.audio : "", hls: s.hls }, apart ? "mpv" : root._backend, true)
    }

    function _cancel(): void {
        if (!root.asking) return
        root.asking = ""
        finder.running = false
        PlayerState.phase = "idle"
    }

    Process {
        id: finder
        stdout: StdioCollector { onStreamFinished: root._answered(text) }
    }
    Process {
        id: launcher
        stderr: StdioCollector { onStreamFinished: if (text.trim()) PlayerState.errorMessage = text.trim().slice(0, 180) }
    }
    Connections {
        target: Corner
        function onWatchSheetOpenChanged(): void { if (!Corner.watchSheetOpen) { root.failed = ""; root._cancel() } }
        function onOpenChanged(): void { if (!Corner.open) root._cancel() }
    }
}
