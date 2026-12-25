pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import "../logic/HttpLogic.js" as Http

// Cached, deduplicated, cancellable, timeout-guarded HTTP client that aborts cleanly when closed.
Singleton {
    id: root

    readonly property int keepMs: 10 * 60 * 1000
    readonly property int waitMs: 18000
    property int attempt: 0
    property var _cache: ({})
    property var _inflight: ({})
    property int _inflightCount: 0

    function failureText(source: string, error: string, retryAfter: string): string {
        if (!error) return ""
        if (error === "busy") {
            return source + ": " + Translation.tr("Rate limited; try again later")
                + (retryAfter ? " (" + retryAfter + ")" : "")
        }
        if (!Network.online && error === "HTTP 0") return Translation.tr("No internet connection")
        return Translation.tr("%1 did not respond").arg(source)
    }

    function cancel(callback: var): void {
        if (!callback) return
        for (const key in root._inflight) {
            const ticket = root._inflight[key]
            const left = ticket.callbacks.filter(cb => cb !== callback)
            if (left.length === ticket.callbacks.length) continue
            ticket.callbacks = left
            if (left.length === 0) {
                ticket.done = true
                delete root._inflight[key]
                root._inflightCount = Math.max(0, root._inflightCount - 1)
                try { ticket.xhr.abort() } catch (e) {}
            }
        }
        root._scheduleDeadline()
    }

    function ask(url: string, body: string, shape: var, callback: var, force = false): void {
        if (!MediaOptions.open) return
        const key = url + "|" + body
        const hit = root._cache[key]
        if (!force && hit && Date.now() - hit.at < root.keepMs) {
            try { callback(hit.value, "", "") } catch (e) {}
            return
        }
        const existing = root._inflight[key]
        if (existing && !force) {
            existing.callbacks.push(callback)
            return
        }
        const callbacks = existing ? existing.callbacks.concat([callback]) : [callback]
        if (existing) {
            existing.done = true
            try { existing.xhr.abort() } catch (e) {}
            delete root._inflight[key]
            root._inflightCount = Math.max(0, root._inflightCount - 1)
        }

        let xhr
        try { xhr = new XMLHttpRequest() }
        catch (e) {
            for (const cb of callbacks) { try { cb(null, "network", "") } catch (err) {} }
            return
        }
        const ticket = { key: key, xhr: xhr, at: Date.now(), callbacks: callbacks, done: false }
        root._inflight[key] = ticket
        root._inflightCount++
        root._scheduleDeadline()

        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || ticket.done) return
            let value = null
            let error = ""
            let retry = ""
            if (xhr.status >= 200 && xhr.status < 300) {
                if (xhr.responseText.length > 1536 * 1024) error = "too-large"
                else {
                    try { value = shape ? shape(JSON.parse(xhr.responseText)) : JSON.parse(xhr.responseText) }
                    catch (e) { error = "bad-json" }
                }
            } else {
                error = xhr.status === 429 ? "busy" : "HTTP " + xhr.status
                if (error === "busy") {
                    try { retry = Http.retryAfter(xhr.getResponseHeader("Retry-After")) } catch (e) {}
                }
            }
            if (!error) root._cache[key] = { at: Date.now(), value: value }
            root._settle(ticket, value, error, retry)
        }
        try {
            xhr.open(body.length > 0 ? "POST" : "GET", url)
            xhr.setRequestHeader("Accept", "application/json")
            if (body.length > 0) xhr.setRequestHeader("Content-Type", "application/json")
            xhr.send(body)
        } catch (e) {
            if (!ticket.done) root._settle(ticket, null, "network", "")
        }
    }

    function askText(url: string, callback: var): void {
        if (!MediaOptions.open) return
        let xhr
        try { xhr = new XMLHttpRequest() }
        catch (e) { try { callback("", "network") } catch (err) {}; return }
        const key = "txt|" + url + "|" + Date.now()
        const ticket = { key: key, xhr: xhr, at: Date.now(), callbacks: [callback], done: false, rawText: true }
        root._inflight[key] = ticket
        root._inflightCount++
        root._scheduleDeadline()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || ticket.done) return
            if (xhr.status >= 200 && xhr.status < 300 && xhr.responseText.length <= 2 * 1024 * 1024) {
                root._settle(ticket, xhr.responseText, "", "")
            } else {
                root._settle(ticket, "", "HTTP " + xhr.status, "")
            }
        }
        try { xhr.open("GET", url); xhr.send() }
        catch (e) { if (!ticket.done) root._settle(ticket, "", "network", "") }
    }

    function _settle(ticket: var, value: var, error: string, retryAfter: string): void {
        if (ticket.done) return
        ticket.done = true
        delete root._inflight[ticket.key]
        root._inflightCount = Math.max(0, root._inflightCount - 1)
        root._scheduleDeadline()
        for (const cb of ticket.callbacks) {
            try {
                if (ticket.rawText) cb(value, error)
                else cb(value, error, retryAfter)
            } catch (e) {}
        }
    }

    function abortAll(): void {
        for (const key in root._inflight) {
            const ticket = root._inflight[key]
            ticket.done = true
            ticket.callbacks = []
            try { ticket.xhr.abort() } catch (e) {}
        }
        root._inflight = ({})
        root._inflightCount = 0
        deadline.stop()
    }

    function _scheduleDeadline(): void {
        deadline.stop()
        let earliest = Infinity
        for (const key in root._inflight) earliest = Math.min(earliest, root._inflight[key].at + root.waitMs)
        if (earliest !== Infinity && MediaOptions.open) {
            deadline.interval = Math.max(50, earliest - Date.now())
            deadline.start()
        }
    }

    Timer {
        id: deadline
        repeat: false
        onTriggered: {
            const now = Date.now()
            for (const key in root._inflight) {
                const ticket = root._inflight[key]
                if (now - ticket.at < root.waitMs) continue
                root._settle(ticket, ticket.rawText ? "" : null, "timeout", "")
                try { ticket.xhr.abort() } catch (e) {}
            }
            root._scheduleDeadline()
        }
    }

    Connections {
        target: MediaOptions
        function onOpenChanged(): void {
            if (!MediaOptions.open) {
                root.abortAll()
            } else {
                const now = Date.now()
                for (const key in root._cache) {
                    if (now - root._cache[key].at >= root.keepMs) delete root._cache[key]
                }
                root.attempt++
            }
        }
    }

    Connections {
        target: Network
        function onOnlineChanged(): void {
            if (Network.online && MediaOptions.open) root.attempt++
        }
    }
}
