pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common

// Notification Center: tracks ongoing anime/series/manga releases, manual reminders, and desktop notifications.
// Checks updates only while Media Corner is open (zero cost while closed).
Singleton {
    id: root

    property var tracked: []  // [{ key, id, kind, title, image, lastNotifiedEp, sourceType }]
    property var alerts: []   // [{ id, title, message, kind, item, at, read }]
    property bool loaded: false
    property bool checking: false

    readonly property int unreadCount: {
        let count = 0
        for (let i = 0; i < root.alerts.length; i++) if (!root.alerts[i].read) count++
        return count
    }

    function _key(item: var): string {
        if (!item) return ""
        return String(item.kind || "media") + ":" + String(item.id || "")
    }

    function isTracked(item: var): bool {
        const k = root._key(item)
        return Boolean(k && root.tracked.some(t => t.key === k))
    }

    function toggleTrack(item: var): void {
        const k = root._key(item)
        if (!k) return
        if (root.isTracked(item)) {
            root.tracked = root.tracked.filter(t => t.key !== k)
        } else {
            root.tracked = root.tracked.concat([{
                key: k,
                id: item.id,
                kind: item.kind || "anime",
                title: String(item.title || ""),
                image: String(item.image || ""),
                sourceType: String(item.sourceType || ""),
                lastNotifiedEp: Number(item.nextEpisode || 0),
                airingAt: Number(item.airingAt || 0)
            }])
            root.pushAlert(
                String(item.title || ""),
                Translation.tr("Following release updates for this title"),
                item.kind || "anime",
                item,
                false
            )
        }
        root._save()
    }

    function addManualReminder(title: string, note: string): void {
        const cleanTitle = String(title || "").trim()
        if (!cleanTitle) return
        root.pushAlert(cleanTitle, String(note || Translation.tr("Release reminder")).trim(), "reminder", null, true)
    }

    function pushAlert(title: string, message: string, kind: string, item: var, notifyDesktop: bool): void {
        const entry = {
            id: "al_" + Date.now() + "_" + Math.floor(Math.random() * 1000),
            title: String(title || "").slice(0, 96),
            message: String(message || "").slice(0, 180),
            kind: String(kind || "info"),
            item: item || null,
            at: Date.now(),
            read: false
        }
        root.alerts = [entry].concat(root.alerts).slice(0, 60)
        root._save()
        if (notifyDesktop) {
            try { Notifications.send(Translation.tr("Media Corner"), entry.title + " — " + entry.message, "normal", 5000) }
            catch (e) {}
        }
    }

    function markAllRead(): void {
        root.alerts = root.alerts.map(a => Object.assign({}, a, { read: true }))
        root._save()
    }

    function removeAlert(id: string): void {
        root.alerts = root.alerts.filter(a => a.id !== id)
        root._save()
    }

    function clearAlerts(): void {
        root.alerts = []
        root._save()
    }

    // Check airing anime tracked items on AniList (only while Media Corner is open)
    function checkUpdates(): void {
        if (!MediaOptions.open || root.checking) return
        const animeIds = root.tracked.filter(t => t.kind === "anime" && Number(t.id) > 0).map(t => Number(t.id)).slice(0, 25)
        if (animeIds.length === 0) return
        root.checking = true
        const query = "query ($ids: [Int]) { Page(perPage: 25) { media(id_in: $ids, type: ANIME) { id title { english romaji } nextAiringEpisode { airingAt episode timeUntilAiring } } } }"
        StudioNet.ask("https://graphql.anilist.co", JSON.stringify({ query: query, variables: { ids: animeIds } }), data => {
            return (data && data.data && data.data.Page && Array.isArray(data.data.Page.media)) ? data.data.Page.media : []
        }, (list, err) => {
            root.checking = false
            if (err || !Array.isArray(list)) return
            let changed = false
            const updatedTracked = root.tracked.map(tr => {
                const match = list.find(m => Number(m.id) === Number(tr.id))
                if (!match || !match.nextAiringEpisode) return tr
                const ep = Number(match.nextAiringEpisode.episode || 0)
                const sec = Number(match.nextAiringEpisode.timeUntilAiring || 0)
                const hours = Math.max(1, Math.round(sec / 3600))
                if (ep > 0 && ep !== Number(tr.lastNotifiedEp || 0)) {
                    changed = true
                    const msg = hours < 48
                        ? Translation.tr("Episode %1 airs in %2h").arg(ep).arg(hours)
                        : Translation.tr("Episode %1 airs in %2 days").arg(ep).arg(Math.round(hours / 24))
                    root.pushAlert(tr.title, msg, "anime", { id: tr.id, kind: "anime", title: tr.title, image: tr.image, sourceType: "anilist" }, hours <= 24)
                    return Object.assign({}, tr, { lastNotifiedEp: ep, airingAt: Number(match.nextAiringEpisode.airingAt || 0) })
                }
                return tr
            })
            if (changed) {
                root.tracked = updatedTracked
                root._save()
            }
        }, true)
    }

    function _save(): void {
        if (!root.loaded) return
        notifFile.setText(JSON.stringify({ tracked: root.tracked, alerts: root.alerts }, null, 2))
    }

    FileView {
        id: notifFile
        path: Directories.stateUserPath + "/media-corner-notifications.json"
        printErrors: false
        onLoaded: {
            try {
                const parsed = JSON.parse(notifFile.text())
                if (parsed && typeof parsed === "object") {
                    root.tracked = Array.isArray(parsed.tracked) ? parsed.tracked : []
                    root.alerts = Array.isArray(parsed.alerts) ? parsed.alerts : []
                }
            } catch (e) {}
            root.loaded = true
            if (MediaOptions.open) root.checkUpdates()
        }
        onLoadFailed: error => {
            root.loaded = true
            if (error === FileViewError.FileNotFound) root._save()
        }
    }

    Connections {
        target: MediaOptions
        function onOpenChanged(): void {
            if (MediaOptions.open && root.loaded) root.checkUpdates()
        }
    }
}
