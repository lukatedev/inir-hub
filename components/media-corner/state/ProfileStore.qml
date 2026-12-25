pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import "../logic/ProfileEngine.js" as Engine

// Multi-profile store with profile photos, Netflix onboarding seeding, watchlists, progress, and local recommendations.
Singleton {
    id: root

    property var store: Engine.defaultStore()
    property bool loaded: false
    property int tasteRevision: 0

    readonly property var profiles: root.store.profiles || []
    readonly property var activeProfile: {
        const list = root.profiles
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === root.store.activeId) return list[i]
        }
        return list.length > 0 ? list[0] : Engine.createProfile("default", "Main", "person", "crimson", false, "", "main")
    }
    readonly property var tasteVector: {
        const _rev = root.tasteRevision
        return Engine.buildTasteVector(root.activeProfile)
    }
    readonly property var favoriteGenres: Engine.topGenres(root.tasteVector, 4)

    readonly property var continueWatching: {
        const _rev = root.tasteRevision
        const wp = root.activeProfile?.watchProgress || {}
        const out = []
        for (const key in wp) {
            const entry = wp[key]
            if (!entry || !entry.item) continue
            const ratio = entry.duration > 0 ? entry.position / entry.duration : 0
            if (ratio >= 0.94) continue
            out.push(Object.assign({}, entry.item, {
                _progressKey: key,
                _position: Number(entry.position || 0),
                _duration: Number(entry.duration || 0),
                _progressRatio: ratio,
                _episode: entry.episode || null,
                _at: Number(entry.at || 0)
            }))
        }
        out.sort((a, b) => b._at - a._at)
        return out.slice(0, 20)
    }

    readonly property var continueReading: {
        const _rev = root.tasteRevision
        const rp = root.activeProfile?.readProgress || {}
        const out = []
        for (const key in rp) {
            const entry = rp[key]
            if (!entry || !entry.item) continue
            const ratio = entry.total > 0 ? (entry.page + 1) / entry.total : 0
            out.push(Object.assign({}, entry.item, {
                _progressKey: key,
                _page: Number(entry.page || 0),
                _total: Number(entry.total || 0),
                _chapterId: String(entry.chapterId || ""),
                _chapterTitle: String(entry.chapterTitle || ""),
                _progressRatio: Math.min(1, ratio),
                _at: Number(entry.at || 0)
            }))
        }
        out.sort((a, b) => b._at - a._at)
        return out.slice(0, 20)
    }

    readonly property var watchlistItems: {
        const _rev = root.tasteRevision
        const wl = root.activeProfile?.watchlist || {}
        const out = []
        for (const key in wl) {
            if (wl[key] && wl[key].item) out.push(Object.assign({}, wl[key].item, { _addedAt: Number(wl[key].at || 0) }))
        }
        out.sort((a, b) => b._addedAt - a._addedAt)
        return out
    }

    readonly property var latestAnchor: {
        const _rev = root.tasteRevision
        const hist = root.activeProfile?.history || []
        for (let i = 0; i < hist.length; i++) {
            const entry = hist[i]
            if (entry && entry.item && Array.isArray(entry.item.genres) && entry.item.genres.length > 0) return entry.item
        }
        return root.continueWatching.length > 0 ? root.continueWatching[0] : null
    }

    function _persist(): void {
        root.tasteRevision++
        if (root.loaded) profileFile.setText(JSON.stringify(root.store, null, 2))
    }

    function _updateActive(mutator: var): void {
        const activeId = root.activeProfile.id
        const nextProfiles = root.profiles.map(p => {
            if (p.id !== activeId) return p
            const copy = Object.assign({}, p)
            mutator(copy)
            return copy
        })
        root.store = { schemaVersion: 2, activeId: activeId, profiles: nextProfiles }
        root._persist()
    }

    function selectProfile(id: string): void {
        const found = root.profiles.find(p => p.id === id)
        if (!found) return
        root.store = { schemaVersion: 2, activeId: found.id, profiles: root.profiles }
        root._persist()
        MediaOptions.profileGateVisible = false
    }

    function addProfile(name: string, glyph: string, colorId: string, isKids: bool, photoUrl: string, handle: string, onboardingPicks: var): var {
        if (root.profiles.length >= 10) return null
        const id = "p_" + Date.now()
        let created = Engine.createProfile(id, name, glyph, colorId, isKids, photoUrl, handle)
        if (Array.isArray(onboardingPicks) && onboardingPicks.length > 0) {
            created = Engine.applyOnboardingPicks(created, onboardingPicks.map(it => root._slimItem(it)))
        }
        root.store = {
            schemaVersion: 2,
            activeId: created.id,
            profiles: root.profiles.concat([created])
        }
        root._persist()
        return created
    }

    function updateProfile(id: string, patch: var): void {
        const nextProfiles = root.profiles.map(p => p.id === id ? Object.assign({}, p, patch) : p)
        root.store = { schemaVersion: 2, activeId: root.store.activeId, profiles: nextProfiles }
        root._persist()
    }

    function deleteProfile(id: string): void {
        if (root.profiles.length <= 1) return
        const remaining = root.profiles.filter(p => p.id !== id)
        const nextActive = root.store.activeId === id ? remaining[0].id : root.store.activeId
        root.store = { schemaVersion: 2, activeId: nextActive, profiles: remaining }
        root._persist()
    }

    function isInWatchlist(item: var): bool {
        const k = Engine.itemKey(item)
        return Boolean(k && root.activeProfile?.watchlist && root.activeProfile.watchlist[k])
    }

    function toggleWatchlist(item: var): void {
        const k = Engine.itemKey(item)
        if (!k) return
        root._updateActive(p => {
            const next = Object.assign({}, p.watchlist || {})
            if (next[k]) delete next[k]
            else next[k] = { at: Date.now(), item: root._slimItem(item) }
            p.watchlist = next
        })
    }

    function likeValue(item: var): int {
        const k = Engine.itemKey(item)
        return Number((root.activeProfile?.likes || {})[k] || 0)
    }

    function setLike(item: var, value: int): void {
        const k = Engine.itemKey(item)
        if (!k) return
        root._updateActive(p => {
            const next = Object.assign({}, p.likes || {})
            if (next[k] === value || value === 0) delete next[k]
            else next[k] = value > 0 ? 1 : -1
            p.likes = next
            p.history = root._pushHistory(p.history, k, item)
        })
    }

    function saveWatchProgress(key: string, item: var, episode: var, position: real, duration: real): void {
        if (!key || !item || position <= 0) return
        const ik = Engine.itemKey(item)
        root._updateActive(p => {
            const next = Object.assign({}, p.watchProgress || {})
            next[key] = { position: position, duration: duration, at: Date.now(), item: root._slimItem(item), episode: episode || null }
            p.watchProgress = next
            p.history = root._pushHistory(p.history, ik, item)
        })
    }

    function resumePosition(key: string): real {
        const entry = (root.activeProfile?.watchProgress || {})[key]
        if (!entry) return 0
        if (entry.position > 20 && !(entry.duration > 0 && entry.position / entry.duration >= 0.92)) {
            return Math.max(0, entry.position - 5)
        }
        return 0
    }

    function saveReadProgress(item: var, chapterId: string, chapterTitle: string, page: int, total: int): void {
        const k = Engine.itemKey(item)
        if (!k) return
        root._updateActive(p => {
            const next = Object.assign({}, p.readProgress || {})
            next[k] = {
                chapterId: String(chapterId || ""),
                chapterTitle: String(chapterTitle || ""),
                page: Number(page || 0),
                total: Number(total || 0),
                at: Date.now(),
                item: root._slimItem(item)
            }
            p.readProgress = next
            p.history = root._pushHistory(p.history, k, item)
        })
    }

    function addChannel(platform: string, handle: string, channelId: string, name: string): void {
        const cleanHandle = String(handle || "").trim()
        const cleanId = String(channelId || "").trim()
        if (!cleanHandle && !cleanId) return
        root._updateActive(p => {
            const list = Array.isArray(p.channels) ? p.channels.slice() : []
            const exists = list.some(c => c.platform === platform && (c.channelId === cleanId && cleanId.length > 0 || c.handle.toLowerCase() === cleanHandle.toLowerCase()))
            if (!exists) {
                list.push({
                    id: "ch_" + Date.now(),
                    platform: platform,
                    handle: cleanHandle,
                    channelId: cleanId,
                    name: String(name || cleanHandle || cleanId).slice(0, 64)
                })
            }
            p.channels = list
        })
    }

    function removeChannel(channelEntryId: string): void {
        root._updateActive(p => {
            p.channels = (p.channels || []).filter(c => c.id !== channelEntryId)
        })
    }

    function removeWatchProgress(key: string): void {
        root._updateActive(p => {
            const next = Object.assign({}, p.watchProgress || {})
            delete next[key]
            p.watchProgress = next
        })
    }

    function removeReadProgress(key: string): void {
        root._updateActive(p => {
            const next = Object.assign({}, p.readProgress || {})
            delete next[key]
            p.readProgress = next
        })
    }

    function becauseRows(pool: var, maxRows: int): var {
        const _rev = root.tasteRevision
        return Engine.buildBecauseRows(root.activeProfile, pool, maxRows)
    }

    function specialSections(pool: var): var {
        const _rev = root.tasteRevision
        return Engine.buildSpecialSections(root.activeProfile, pool)
    }

    function matchFor(item: var): int { return Engine.matchPercent(root.tasteVector, root.activeProfile, item) }
    function filterItems(items: var): var { return Engine.filterForProfile(root.activeProfile, items) }
    function rankForProfile(pool: var, limit: int, excludeWatched: bool): var { return Engine.rankRecommendations(root.activeProfile, pool, limit, excludeWatched) }
    function similarItems(anchor: var, pool: var, limit: int): var { return Engine.similarTo(root.activeProfile, anchor, pool, limit) }

    function _slimItem(item: var): var {
        return {
            id: item.id,
            kind: item.kind || "movie",
            title: String(item.title || ""),
            image: String(item.image || ""),
            banner: String(item.banner || ""),
            year: String(item.year || ""),
            score: Number(item.score || 0),
            genres: Array.isArray(item.genres) ? item.genres.slice(0, 8) : [],
            studios: Array.isArray(item.studios) ? item.studios.slice(0, 4) : [],
            authors: Array.isArray(item.authors) ? item.authors.slice(0, 4) : [],
            type: String(item.type || ""),
            sourceType: String(item.sourceType || ""),
            sourceUrl: String(item.sourceUrl || ""),
            epubUrl: String(item.epubUrl || ""),
            localPath: String(item.localPath || "")
        }
    }

    function _pushHistory(list: var, key: string, item: var): var {
        const arr = (Array.isArray(list) ? list : []).filter(e => e && e.key !== key)
        arr.unshift({ key: key, at: Date.now(), kind: item.kind || "movie", item: root._slimItem(item) })
        return arr.slice(0, 120)
    }

    FileView {
        id: profileFile
        path: Directories.stateUserPath + "/media-corner-profiles.json"
        printErrors: false
        onLoaded: {
            root.store = Engine.parseStore(profileFile.text())
            root.loaded = true
            root.tasteRevision++
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root.store = Engine.defaultStore()
                root.loaded = true
                profileFile.setText(JSON.stringify(root.store, null, 2))
            } else {
                root.loaded = true
            }
        }
    }
}
