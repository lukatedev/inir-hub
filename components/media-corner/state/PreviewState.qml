pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../logic/StreamsLogic.js" as Streams

// Live trailer preview resolver supporting direct YouTube trailer IDs AND automatic title trailer lookup via yt-dlp.
Singleton {
    id: root

    property string activeKey: ""
    property string resolvedUrl: ""
    property bool resolving: false
    property bool muted: true
    property var _cache: ({})
    property string _pendingKey: ""

    function requestPreview(trailerId: string, titleQuery: string): void {
        if (!MediaOptions.open || !MediaOptions.autoPreview || !MediaOptions.perfAnimations) return
        if (!SourceStore.detectedTools["yt-dlp"]) return

        const cleanId = String(trailerId || "").trim()
        const cleanTitle = String(titleQuery || "").trim()
        const key = cleanId.length >= 6 ? ("id:" + cleanId) : (cleanTitle.length > 0 ? ("q:" + cleanTitle.toLowerCase()) : "")
        if (!key) { root.clear(); return }

        if (root.activeKey === key && (root.resolvedUrl.length > 0 || root.resolving)) return
        root.activeKey = key

        const cached = root._cache[key]
        if (cached && Date.now() - cached.at < 20 * 60 * 1000) {
            root.resolvedUrl = cached.url
            root.resolving = false
            return
        }

        root.resolvedUrl = ""
        root._pendingKey = key
        root.resolving = true
        if (resolveProc.running) resolveProc.running = false
        resolveProc.command = ["python3", MediaOptions.scriptPath("cli_bridge.py"), "preview", cleanId, cleanTitle]
        resolveProc.running = true
    }

    function clear(): void {
        root.activeKey = ""
        root.resolvedUrl = ""
        root.resolving = false
        root._pendingKey = ""
        if (resolveProc.running) resolveProc.running = false
    }

    Process {
        id: resolveProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.resolving = false
                try {
                    const data = JSON.parse(text)
                    if (data.url && Streams.mediaUrl(data.url, false) && root._pendingKey === root.activeKey) {
                        root._cache[root._pendingKey] = { url: data.url, at: Date.now() }
                        root.resolvedUrl = data.url
                    }
                } catch (e) {}
            }
        }
    }

    Connections {
        target: MediaOptions
        function onOpenChanged(): void { if (!MediaOptions.open) root.clear() }
        function onAutoPreviewChanged(): void { if (!MediaOptions.autoPreview) root.clear() }
    }
    Connections {
        target: PlayerState
        function onBuiltinOpenChanged(): void { if (PlayerState.builtinOpen) root.clear() }
    }
}
