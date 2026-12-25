pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common

// Whether the Corner is open, where in it the person is, and the options they choose.
Singleton {
    id: root

    property bool open: false
    property string place: "home"
    property var trail: []          // places Back returns to
    property var titles: []         // open title pages, newest last: {uid, item, card it grew from}
    property bool titleLeaving: false
    property var peek: null         // {item, card} the pointer or the keys rest on
    property string genre: ""       // genre the next films, series or anime page opens on
    property string settingsTab: "play"
    property string query: ""
    property bool watchSheetOpen: false
    property bool gateOpen: false
    property bool introDone: false
    property bool ready: false      // the person's options are read; the window waits for them
    property bool _tvAsked: false
    property string notice: ""

    readonly property alias options: adapter
    readonly property bool tv: adapter.tv
    readonly property string defaultPlayer: adapter.defaultPlayer
    readonly property string subtitleLanguage: adapter.subtitleLanguage
    readonly property bool subtitleAutoSelect: adapter.subtitleAutoSelect
    readonly property string playerMaxQuality: adapter.playerMaxQuality
    readonly property bool playerAutoNext: adapter.playerAutoNext
    readonly property bool playerMpvHwdec: adapter.playerMpvHwdec
    readonly property string playerSubSize: adapter.playerSubSize
    readonly property bool playerSubPlate: adapter.playerSubPlate
    readonly property bool autoPreview: adapter.autoPreview
    readonly property bool intro: adapter.intro
    readonly property bool introSound: adapter.introSound
    readonly property string mangaReadMode: adapter.mangaReadMode
    readonly property string bookTheme: adapter.bookTheme
    readonly property int bookFontScale: adapter.bookFontScale
    // iNiR takes any window over the whole screen for a game and stops all motion. This one is not a game: only what the
    // person chose counts, here or for the whole desktop.
    readonly property bool motion: !adapter.reduceMotion && (Appearance.animationsEnabled
        || (GameMode.autoActivated && !(Config.options?.performance?.reduceAnimations ?? false)))

    property var secretStatus: ({})
    property string _pendingSecret: ""
    signal secretsUpdated()

    function set(key: string, value: var): void { adapter[key] = value }

    function openOnTv(): void {
        if (root.ready) adapter.tv = true
        else root._tvAsked = true
        root.open = true
    }

    function say(text: string): void {
        root.notice = text
        noticeTimer.restart()
    }

    function go(target: string): void {
        root.titles = []
        root.titleLeaving = false
        root.peek = null
        root.watchSheetOpen = false
        if (root.place === target) return
        root.trail = root.trail.concat([root.place]).slice(-20)
        root.place = target
    }

    function browse(kind: string, genre: string): void {
        root.genre = genre
        root.go(kind === "movie" ? "movies" : kind === "series" ? "series" : kind === "anime" ? "anime" : "read")
    }

    function search(text: string): void {
        root.query = text
        root.go("search")
    }

    function openTitle(item: var, card: Item): void {
        if (!item || !item.id) return
        root.peek = null
        root.titles = root.titles.concat([{ uid: Date.now(), item: item, card: card }])
    }

    // The page flies back to its card first, then drops itself.
    function dropTitle(): void {
        root.titleLeaving = false
        root.titles = root.titles.slice(0, -1)
    }

    // One step back. False when there is nothing left to go back to.
    function back(): bool {
        if (root.watchSheetOpen) { root.watchSheetOpen = false; return true }
        if (root.titles.length > 0) { root.titleLeaving = true; return true }
        if (root.trail.length > 0) {
            root.place = root.trail[root.trail.length - 1]
            root.trail = root.trail.slice(0, -1)
            return true
        }
        if (root.place !== "home") { root.place = "home"; return true }
        return false
    }

    function scriptPath(name: string): string {
        return decodeURIComponent(Qt.resolvedUrl("../scripts/" + name).toString().replace(/^file:\/\//, ""))
    }

    function refreshSecretStatus(): void {
        if (root.open) secretReader.running = true
    }

    function saveSecret(name: string, value: string): void {
        if (!root.open || secretWriter.running) return
        root._pendingSecret = JSON.stringify({ key: name, value: value })
        secretWriter.running = true
    }

    onOpenChanged: {
        if (root.open) {
            root.introDone = false
            if (!file.path.toString()) migration.running = true
            root.refreshSecretStatus()
        } else {
            root.watchSheetOpen = false
            root.titles = []
            root.trail = []
            root.titleLeaving = false
            root.peek = null
            root.place = "home"
            secretReader.running = false
        }
    }

    Timer {
        id: noticeTimer
        interval: 4000
        onTriggered: root.notice = ""
    }

    // Moves what 1.x kept to where 2.x reads it. The options file is only read once this has run, because
    // the adapter drops the keys it does not know the first time it writes.
    Process {
        id: migration
        command: ["python3", root.scriptPath("migrate_options.py"), Directories.pluginFile("media-corner"), Directories.stateUserPath]
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("[media-corner] " + text.trim()) }
        onExited: {
            file.path = Directories.pluginFile("media-corner")
            ProfileStore.load()
            if (root._tvAsked) adapter.tv = true
            root._tvAsked = false
            root.ready = true
            root.refreshSecretStatus()
        }
    }

    Process {
        id: secretReader
        command: ["python3", root.scriptPath("save_secrets.py"), "--status"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.secretStatus = JSON.parse(text) } catch (e) {} }
        }
    }

    Process {
        id: secretWriter
        stdinEnabled: true
        command: ["python3", root.scriptPath("save_secrets.py"), "--set"]
        onStarted: {
            secretWriter.write(root._pendingSecret + "\n")
            secretWriter.stdinEnabled = false
        }
        onExited: code => {
            root._pendingSecret = ""
            secretWriter.stdinEnabled = true
            if (code === 0) {
                root.say(Translation.tr("Key saved"))
                root.refreshSecretStatus()
                root.secretsUpdated()
            } else {
                root.say(Translation.tr("The key could not be saved"))
            }
        }
    }

    FileView {
        id: file
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) file.writeAdapter() }

        JsonAdapter {
            id: adapter
            property bool tv: false
            property bool intro: true
            property bool introSound: true
            property bool autoPreview: true
            property bool reduceMotion: false
            property bool askProfile: true

            property string defaultPlayer: "builtin"
            property string subtitleLanguage: "spa"
            property bool subtitleAutoSelect: true
            property string playerMaxQuality: "auto"
            property bool playerAutoNext: true
            property bool playerMpvHwdec: true
            property string playerSubSize: "md"
            property bool playerSubPlate: true

            property string cliEnabled: "{}"
            property string sourcesJson: "{\"schemaVersion\":1,\"sources\":[]}"
            property string mangaReadMode: "webtoon"
            property string mangaLanguage: "en"
            property string bookTheme: "dark"
            property int bookFontScale: 100
        }
    }
}
