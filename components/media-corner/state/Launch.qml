pragma Singleton

import QtQuick
import Quickshell
import qs.services

// From a title to what plays or opens it: the episode where the person left it, the chapter they were on.
Singleton {
    id: root

    property string busyKey: ""

    function key(item: var): string { return item ? item.kind + ":" + item.id : "" }
    function reads(item: var): bool { return item.kind === "manga" || item.kind === "book" }

    function left(item: var): var {
        const list = root.reads(item) ? ProfileStore.continueReading : ProfileStore.continueWatching
        return list.find(e => root.key(e) === root.key(item)) ?? null
    }

    function start(item: var): void {
        if (!item) return
        if (item.kind === "book") { ReaderState.openBook(item); return }
        if (item.kind === "manga") { root.read(item, ""); return }
        if (item.kind !== "series" && item.kind !== "anime") { PlayerState.beginWatch(item, null); return }
        root.detail(item, full => {
            const at = root.left(item)?._episode
            const list = full.episodesList ?? []
            const same = at ? list.find(e => e.episode === Number(at.episode) && (e.season || 0) === Number(at.season || 0)) : null
            PlayerState.beginWatch(full, same ?? at ?? list[0] ?? (full.film ? null : { season: item.kind === "series" ? 1 : 0, episode: 1 }))
        })
    }

    function read(item: var, chapterId: string): void {
        if (item.localPath || item.sourceType !== "mangadex") { ReaderState.openManga(item, [], 0); return }
        root.busyKey = root.key(item)
        CatalogService.fetchMangaDexChapters(item.id, Corner.options.mangaLanguage, (list, err) => {
            root.busyKey = ""
            if (err) { Corner.say(err); return }
            if (list.length === 0) { Corner.say(Translation.tr("MangaDex has no chapters of this in your reading language")); return }
            const want = chapterId || root.left(item)?._chapterId || ""
            ReaderState.openManga(item, list, Math.max(0, list.findIndex(c => c.id === want)))
        })
    }

    // The full record of a title: episodes, cast, where it streams. Falls back to what is already known.
    function detail(item: var, callback: var): void {
        root.busyKey = root.key(item)
        const done = (full, err) => {
            root.busyKey = ""
            callback(full ? Object.assign({}, item, full) : item, err)
        }
        if (item.kind === "movie" || item.kind === "series") CatalogService.fetchCinemetaDetail(item.kind, String(item.id), done)
        else if (item.kind === "anime") CatalogService.fetchAniListDetail(Number(item.id), "ANIME", done)
        else done(item, "")
    }
}
