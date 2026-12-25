pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../logic/StreamsLogic.js" as Streams

// Unified Manga/Webtoon and Book (EPUB/TXT/MD/CBZ) reader state.
Singleton {
    id: root

    property bool open: false
    property string readerKind: "manga" // "manga" | "book"
    property var currentItem: null
    property var chapters: []
    property int chapterIndex: 0
    property bool loading: false
    property string errorMessage: ""

    // Manga state: list of HTTPS or file:// image URLs
    property var pages: []
    property int currentPage: 0

    // Book state: parsed EPUB/TXT chapters [{ title, text }]
    property var bookChapters: []
    property int bookChapterIndex: 0

    function openManga(item: var, chaptersList: var, startIndex: int): void {
        if (!item) return
        root.readerKind = "manga"
        root.currentItem = item
        root.chapters = Array.isArray(chaptersList) ? chaptersList : []
        root.chapterIndex = Math.max(0, Math.min(startIndex || 0, Math.max(0, root.chapters.length - 1)))
        root.pages = []
        root.currentPage = 0
        root.errorMessage = ""
        root.open = true

        if (item.localPath) {
            root._loadLocalManga(item.localPath)
        } else if (root.chapters.length > 0) {
            root.loadMangaChapter(root.chapterIndex)
        } else {
            root.errorMessage = Translation.tr("No readable chapters available for this title")
        }
    }

    function loadMangaChapter(index: int): void {
        if (index < 0 || index >= root.chapters.length) return
        root.chapterIndex = index
        root.pages = []
        root.currentPage = 0
        root.loading = true
        root.errorMessage = ""
        const ch = root.chapters[index]

        if (ch.sourceType === "mangadex" && ch.id) {
            const url = "https://api.mangadex.org/at-home/server/" + encodeURIComponent(ch.id)
            StudioNet.ask(url, "", data => {
                const base = String((data && data.baseUrl) || "")
                const hash = String((data && data.chapter && data.chapter.hash) || "")
                const files = Array.isArray(data && data.chapter && data.chapter.data) ? data.chapter.data : []
                if (!Streams.mediaUrl(base, false) || !hash) return []
                return files.map(f => base + "/data/" + hash + "/" + encodeURIComponent(f))
            }, (urls, err, retry) => {
                root.loading = false
                if (err || !urls || urls.length === 0) {
                    root.errorMessage = err ? StudioNet.failureText("MangaDex", err, retry) : Translation.tr("Chapter has no pages")
                } else {
                    root.pages = urls
                    root.saveProgress()
                }
            })
            return
        }

        if (Array.isArray(ch.pages) && ch.pages.length > 0) {
            root.pages = ch.pages
            root.loading = false
            root.saveProgress()
            return
        }

        if (ch.localPath) {
            root._loadLocalManga(ch.localPath)
            return
        }

        root.loading = false
        root.errorMessage = Translation.tr("Chapter source is not readable")
    }

    function _loadLocalManga(path: string): void {
        root.loading = true
        readerProc.command = ["python3", MediaOptions.scriptPath("reader_helper.py"), "cbz", path]
        readerProc.running = true
    }

    function openBook(item: var): void {
        if (!item) return
        root.readerKind = "book"
        root.currentItem = item
        root.bookChapters = []
        root.bookChapterIndex = 0
        root.errorMessage = ""
        root.loading = true
        root.open = true

        if (item.localPath) {
            readerProc.command = ["python3", MediaOptions.scriptPath("reader_helper.py"), "book-local", item.localPath]
            readerProc.running = true
        } else if (item.epubUrl && Streams.mediaUrl(item.epubUrl, false)) {
            readerProc.command = ["python3", MediaOptions.scriptPath("reader_helper.py"), "book-url", item.epubUrl, String(item.id || "book")]
            readerProc.running = true
        } else {
            root.loading = false
            root.errorMessage = Translation.tr("No EPUB or local book file available for this title")
        }
    }

    function saveProgress(): void {
        if (!root.currentItem) return
        if (root.readerKind === "manga") {
            const ch = root.chapters[root.chapterIndex]
            const cid = ch ? String(ch.id || root.chapterIndex) : "local"
            const ctitle = ch ? (ch.title || Translation.tr("Chapter %1").arg(ch.chapter || (root.chapterIndex + 1))) : root.currentItem.title
            ProfileStore.saveReadProgress(root.currentItem, cid, ctitle, root.currentPage, Math.max(1, root.pages.length))
        } else {
            const bch = root.bookChapters[root.bookChapterIndex]
            const title = bch ? String(bch.title || "") : root.currentItem.title
            ProfileStore.saveReadProgress(root.currentItem, String(root.bookChapterIndex), title, root.bookChapterIndex, Math.max(1, root.bookChapters.length))
        }
    }

    function close(): void {
        root.saveProgress()
        readerProc.running = false
        root.open = false
        root.loading = false
    }

    Process {
        id: readerProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                try {
                    const data = JSON.parse(text)
                    if (data.error) {
                        root.errorMessage = String(data.error)
                        return
                    }
                    if (root.readerKind === "manga") {
                        root.pages = Array.isArray(data.pages) ? data.pages : []
                        if (root.pages.length === 0) root.errorMessage = Translation.tr("No images found in archive")
                        else root.saveProgress()
                    } else {
                        root.bookChapters = Array.isArray(data.chapters) ? data.chapters : []
                        if (root.bookChapters.length === 0) root.errorMessage = Translation.tr("Book has no readable text")
                        else root.saveProgress()
                    }
                } catch (e) {
                    root.errorMessage = Translation.tr("Failed to load reader content")
                }
            }
        }
        onExited: code => {
            if (code !== 0 && root.errorMessage.length === 0) {
                root.loading = false
                root.errorMessage = Translation.tr("Reader helper exited with an error")
            }
        }
    }

    Connections {
        target: MediaOptions
        function onOpenChanged(): void {
            if (!MediaOptions.open) root.close()
        }
    }
}
