pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// MangaDex covers, fetched by a helper that says who asks. Every other picture passes straight through.
Singleton {
    id: root

    property var _paths: ({})       // url → file url, or "" when it failed
    property var _queue: []

    function wants(url: string): bool { return url.startsWith("https://uploads.mangadex.org/") }
    function at(url: string): string { return root.wants(url) ? (root._paths[url] ?? "") : url }
    function ask(url: string): void {
        if (!root.wants(url) || root._paths[url] !== undefined || root._queue.indexOf(url) >= 0) return
        root._queue.push(url)
        gather.start()
    }

    Timer {
        id: gather
        interval: 40
        onTriggered: {
            if (fetch.running || root._queue.length === 0) return
            fetch.command = ["python3", Corner.scriptPath("covers.py")].concat(root._queue.slice(0, 24))
            fetch.running = true
        }
    }
    Process {
        id: fetch
        stdout: SplitParser {
            onRead: line => {
                const { url, path } = JSON.parse(line)
                root._paths = Object.assign({}, root._paths, { [url]: path ? "file://" + path : "" })
            }
        }
        onExited: {
            root._queue = root._queue.slice(fetch.command.length - 2)
            gather.start()
        }
    }
}
