pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../logic/SourceLogic.js" as Sources
import "../logic/StreamsLogic.js" as Streams

// Manages user-added Stremio add-ons, OPDS/RSS/JSON/Suwayomi/Web/Local sources, and optional CLI bridges.
Singleton {
    id: root

    readonly property var parsed: Sources.parseSourcesJson(Corner.options.sourcesJson)
    readonly property var list: root.parsed.sources
    readonly property int invalidCount: root.parsed.invalid

    readonly property var stremioStreamAddons: root.list.filter(s => s.type === "stremio" && s.on && s.hasStreams && s.streamsEnabled)
    readonly property var stremioSubtitleAddons: root.list.filter(s => s.type === "stremio" && s.on && s.hasSubtitles && s.subtitlesEnabled)
    readonly property var catalogSources: root.list.filter(s => s.on && (s.type === "opds" || s.type === "rss" || s.type === "json-catalog" || s.type === "suwayomi" || s.type === "local-folder"))
    readonly property var webSources: root.list.filter(s => s.on && s.type === "web")

    // Detected optional CLI binaries (never installed automatically; user opts in)
    property var detectedTools: ({
        "ani-cli": false,
        "ani-cli-mx": false,
        "mov-cli": false,
        "yt-dlp": false,
        "streamlink": false,
        "mpv": false,
        "vlc": false,
        "celluloid": false,
        "haruna": false
    })
    property var cliEnabledMap: {
        try {
            const parsed = JSON.parse(Corner.options.cliEnabled || "{}")
            return (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : {}
        } catch (e) { return {} }
    }

    function optionalClis(): var { return Sources.OPTIONAL_CLIS }
    function allowedPlayers(): var { return Sources.ALLOWED_PLAYERS }

    function isCliEnabled(id: string): bool {
        return Boolean(root.cliEnabledMap[id]) && Boolean(root.detectedTools[id])
    }

    function toggleCli(id: string): void {
        const next = Object.assign({}, root.cliEnabledMap)
        next[id] = !Boolean(next[id])
        Corner.set("cliEnabled", JSON.stringify(next))
    }

    function detectTools(): void {
        if (!Corner.open || toolProbe.running) return
        toolProbe.running = true
    }

    function _save(next: var): void {
        Corner.set("sourcesJson", JSON.stringify({ schemaVersion: 1, sources: next }))
    }

    function toggle(id: string): void {
        root._save(root.list.map(s => s.id === id ? Object.assign({}, s, { on: !s.on }) : s))
    }

    function remove(id: string): void {
        root._save(root.list.filter(s => s.id !== id))
    }

    function move(index: int, delta: int): void {
        const dest = index + delta
        if (index < 0 || index >= root.list.length || dest < 0 || dest >= root.list.length) return
        const next = root.list.slice()
        const tmp = next[index]
        next[index] = next[dest]
        next[dest] = tmp
        root._save(next)
    }

    function inspectStremioAddon(address: string, callback: var): void {
        const base = Streams.baseOf(address)
        if (!base) {
            callback(null, Translation.tr("Enter an HTTPS address ending in /manifest.json"))
            return
        }
        const url = base + "/manifest.json"
        if (root.list.some(s => s.type === "stremio" && s.url === url)) {
            callback(null, Translation.tr("This add-on is already installed"))
            return
        }
        Net.ask(url, "", m => m, (manifest, error, retryAfter) => {
            if (error) {
                callback(null, Net.failureText(Streams.hostOf(url), error, retryAfter))
                return
            }
            const info = Streams.manifestInfo(manifest)
            if (!info) {
                callback(null, Translation.tr("Manifest declares no streams, subtitles or catalogs"))
                return
            }
            callback({ url: url, info: info, checkedAt: Date.now() }, "")
        }, true)
    }

    function addStremioPreview(preview: var): bool {
        if (!preview || !preview.info) return false
        const info = preview.info
        const entry = Sources.normalizeSource({
            id: "stremio_" + Date.now(),
            type: "stremio",
            name: info.name || Streams.hostOf(preview.url),
            url: preview.url,
            category: "all",
            on: true,
            checkedAt: preview.checkedAt,
            types: info.types,
            prefixes: info.prefixes,
            streamTypes: info.streamTypes,
            streamPrefixes: info.streamPrefixes,
            subtitleTypes: info.subtitleTypes,
            subtitlePrefixes: info.subtitlePrefixes,
            hasStreams: info.hasStreams,
            hasSubtitles: info.hasSubtitles,
            streamsEnabled: info.hasStreams,
            subtitlesEnabled: info.hasSubtitles
        })
        if (!entry) return false
        root._save(root.list.concat([entry]))
        return true
    }

    function addGenericSource(type: string, name: string, urlOrPath: string, category: string, allowLocal: bool): string {
        const payload = {
            id: type + "_" + Date.now(),
            type: type,
            name: name,
            category: category || "all",
            on: true,
            allowLocal: allowLocal
        }
        if (type === "web") payload.template = urlOrPath
        else if (type === "local-folder") payload.path = urlOrPath
        else payload.url = urlOrPath

        const norm = Sources.normalizeSource(payload)
        if (!norm) {
            if (type === "web") return Translation.tr("Use an HTTPS search URL containing %s for the title")
            if (type === "local-folder") return Translation.tr("Enter an absolute folder path starting with /")
            if (type === "suwayomi") return Translation.tr("Enter your Suwayomi server URL (e.g. http://127.0.0.1:4567)")
            return Translation.tr("Enter a valid HTTPS URL (or allow local server for LAN feeds)")
        }
        root._save(root.list.concat([norm]))
        return ""
    }

    Process {
        id: toolProbe
        command: ["python3", Corner.scriptPath("cli_bridge.py"), "detect"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text)
                    if (parsed && typeof parsed === "object") root.detectedTools = parsed
                } catch (e) {}
            }
        }
    }

    // The first page to ask for a source makes this singleton, and by then the window is open.
    Component.onCompleted: if (Corner.open) root.detectTools()
    Connections {
        target: Corner
        function onOpenChanged(): void {
            if (Corner.open) root.detectTools()
            else toolProbe.running = false
        }
    }
}
