pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../logic/HttpLogic.js" as Http

// What there is to watch and read. Films, series and anime load when the Corner opens; the rest when its page does.
Singleton {
    id: root

    property var trendingMovies: []
    property var trendingSeries: []
    property var trendingAnime: []
    property var popularManga: []
    property var popularBooks: []
    property var platformItems: []
    property var customSourceItems: []

    property var errors: ({})       // shelf name -> what failed
    property var _asked: ({})
    property bool platformsLoaded: false
    property bool customLoaded: false

    property bool platformsLoading: false
    property string platformsError: ""
    property bool customLoading: false
    property string customError: ""

    readonly property var combinedPool: {
        return root.trendingMovies
            .concat(root.trendingSeries)
            .concat(root.trendingAnime)
            .concat(root.popularManga)
            .concat(root.popularBooks)
    }

    function _shelf(name: string, ask: var): void {
        if (!Corner.open || root._asked[name]) return
        root._asked[name] = true
        ask((res, err) => {
            if (res && !err) root[name] = res.items
            else root._asked[name] = false
            const next = Object.assign({}, root.errors)
            if (err) next[name] = err
            else delete next[name]
            root.errors = next
        })
    }

    function loadHome(): void {
        root._shelf("trendingMovies", cb => root.fetchCinemeta({ kind: "movie", catalog: "top" }, 1, cb))
        root._shelf("trendingSeries", cb => root.fetchCinemeta({ kind: "series", catalog: "top" }, 1, cb))
        root._shelf("trendingAnime", cb => root.fetchAniList("ANIME", { sort: "TRENDING_DESC" }, 1, cb))
    }

    function loadReading(): void {
        root._shelf("popularManga", cb => root.fetchMangaDex("", 1, cb))
        root._shelf("popularBooks", cb => root.fetchBooks("", 1, cb))
    }

    // Episodes of any anime that air between two moments, in seconds.
    function fetchAiring(from: real, to: real, callback: var): void {
        const query = "query ($from: Int, $to: Int) { Page(perPage: 50) { airingSchedules(airingAt_greater: $from, airingAt_lesser: $to, sort: TIME) { airingAt episode media { id title { english romaji } coverImage { large } bannerImage genres popularity isAdult format averageScore } } } }"
        Net.ask("https://graphql.anilist.co", JSON.stringify({ query: query, variables: { from: Math.floor(from), to: Math.floor(to) } }), data => {
            const list = data?.data?.Page?.airingSchedules ?? []
            return list.filter(s => s.media && !s.media.isAdult).map(s => ({
                at: Number(s.airingAt), episode: Number(s.episode), popularity: Number(s.media.popularity || 0),
                item: root._normAniList(s.media, "anime")
            }))
        }, (val, err, retry) => callback(val, err ? Net.failureText("AniList", err, retry) : ""))
    }

    // ── Cinemeta (Movies & Series) ──
    function fetchCinemeta(filter: var, pageNum: int, callback: var): void {
        const f = filter || {}
        const kind = f.kind === "series" ? "series" : "movie"
        const extra = []
        if (f.search) extra.push("search=" + encodeURIComponent(f.search))
        else {
            if (f.genre) extra.push("genre=" + encodeURIComponent(f.genre))
            if (pageNum > 1) extra.push("skip=" + (pageNum - 1) * 40)
        }
        const catalog = f.search ? "top" : (f.catalog || "top")
        const url = "https://v3-cinemeta.strem.io/catalog/" + kind + "/" + catalog + (extra.length ? "/" + extra.join("&") : "") + ".json"
        Net.ask(url, "", data => {
            const metas = Array.isArray(data && data.metas) ? data.metas : []
            return {
                items: metas.filter(m => m && (m.imdb_id || m.id)).map(m => root._normCinemeta(m)),
                hasNext: !f.search && metas.length >= 35
            }
        }, (val, err, retry) => {
            callback(val, err ? Net.failureText("Cinemeta", err, retry) : "")
        })
    }

    function fetchCinemetaDetail(kind: string, id: string, callback: var): void {
        const url = "https://v3-cinemeta.strem.io/meta/" + (kind === "series" ? "series" : "movie") + "/" + encodeURIComponent(id) + ".json"
        Net.ask(url, "", data => {
            const m = data && data.meta
            if (!m) return null
            const item = root._normCinemeta(m)
            const eps = (Array.isArray(m.videos) ? m.videos : [])
                .filter(v => Number(v.season) > 0)
                .map(v => ({
                    season: Number(v.season),
                    episode: Number(v.episode || v.number || 1),
                    title: String(v.name || v.title || ""),
                    image: String(v.thumbnail || ""),
                    overview: String(v.overview || ""),
                    released: String(v.released || v.firstAired || "")
                }))
                .sort((a, b) => a.season - b.season || a.episode - b.episode)
            item.episodesList = eps
            const seasonSet = []
            for (let i = 0; i < eps.length; i++) {
                if (seasonSet.indexOf(eps[i].season) === -1) seasonSet.push(eps[i].season)
            }
            item.seasons = seasonSet
            return item
        }, (val, err, retry) => {
            callback(val, err ? Net.failureText("Cinemeta", err, retry) : "")
        })
    }

    function _normCinemeta(m: var): var {
        const poster = String(m.poster || "")
        // Prefer images.metahub.space over live.metahub.space to avoid 404s
        const cleanPoster = poster.replace("live.metahub.space", "images.metahub.space").replace("/poster/small/", "/poster/medium/")
        const cleanBg = String(m.background || "").replace("live.metahub.space", "images.metahub.space")
        const trailers = Array.isArray(m.trailers) ? m.trailers : []
        const trSource = String((trailers.find(t => t && t.type === "Trailer")?.source) || (trailers[0]?.source) || "")
        return {
            id: String(m.imdb_id || m.id || ""),
            kind: m.type === "series" ? "series" : "movie",
            title: String(m.name || ""),
            image: cleanPoster,
            banner: cleanBg || cleanPoster,
            logo: String(m.logo || "").replace("live.metahub.space", "images.metahub.space"),
            released: String(m.released || ""),
            description: String(m.description || ""),
            year: String(m.releaseInfo || m.year || ""),
            score: Number(m.imdbRating || 0),
            genres: Array.isArray(m.genres) ? m.genres : (Array.isArray(m.genre) ? m.genre : []),
            director: Array.isArray(m.director) ? m.director : [],
            cast: Array.isArray(m.cast) ? m.cast.slice(0, 10) : [],
            runtime: String(m.runtime || ""),
            trailer: trSource,
            type: m.type === "series" ? "Series" : "Movie",
            film: m.type !== "series"
        }
    }

    // ── AniList (Anime & Manga) ──
    function fetchAniList(mediaType: string, filter: var, pageNum: int, callback: var): void {
        const f = filter || {}
        const sort = f.sort ? [f.sort] : (f.search ? ["SEARCH_MATCH"] : ["POPULARITY_DESC"])
        const variables = { page: pageNum || 1, perPage: 28, sort: sort }
        let decl = "$page: Int, $perPage: Int, $sort: [MediaSort]"
        let args = "type: " + (mediaType === "MANGA" ? "MANGA" : "ANIME") + ", sort: $sort, isAdult: false"
        if (f.search) { variables.search = String(f.search); decl += ", $search: String"; args += ", search: $search" }
        if (f.genre) { variables.genre = String(f.genre); decl += ", $genre: String"; args += ", genre: $genre" }
        if (f.status) { variables.status = String(f.status); decl += ", $status: MediaStatus"; args += ", status: $status" }
        const fields = "id title { english romaji native } coverImage { extraLarge large } bannerImage description(asHtml: false) averageScore episodes chapters status genres seasonYear format trailer { id site } nextAiringEpisode { airingAt episode } studios(isMain: true) { nodes { name } } siteUrl"
        const query = "query (" + decl + ") { Page(page: $page, perPage: $perPage) { pageInfo { hasNextPage } media(" + args + ") { " + fields + " } } }"
        Net.ask("https://graphql.anilist.co", JSON.stringify({ query: query, variables: variables }), data => {
            if (data && data.errors) throw new Error(String(data.errors[0].message))
            const page = data && data.data && data.data.Page
            const list = (page && Array.isArray(page.media)) ? page.media : []
            return {
                items: list.map(m => root._normAniList(m, mediaType === "MANGA" ? "manga" : "anime")),
                hasNext: Boolean(page && page.pageInfo && page.pageInfo.hasNextPage)
            }
        }, (val, err, retry) => {
            callback(val, err ? Net.failureText("AniList", err, retry) : "")
        })
    }

    function fetchAniListDetail(id: int, mediaType: string, callback: var): void {
        const kind = mediaType === "MANGA" ? "manga" : "anime"
        const query = "query ($id: Int) { Media(id: $id, type: " + (kind === "manga" ? "MANGA" : "ANIME") + ") { id title { english romaji native } coverImage { extraLarge large } bannerImage description(asHtml: false) averageScore episodes chapters status genres seasonYear format trailer { id site } nextAiringEpisode { airingAt episode } studios(isMain: true) { nodes { name } } externalLinks { site url type } siteUrl } }"
        Net.ask("https://graphql.anilist.co", JSON.stringify({ query: query, variables: { id: Number(id) } }), data => {
            const m = data && data.data && data.data.Media
            if (!m) return null
            const item = root._normAniList(m, kind)
            item.streaming = (Array.isArray(m.externalLinks) ? m.externalLinks : [])
                .filter(l => l && l.type === "STREAMING" && String(l.url || "").indexOf("https://") === 0)
                .map(l => ({ site: String(l.site || ""), url: String(l.url) }))
            if (kind === "anime" && Number(m.episodes) > 0) {
                const eps = []
                const total = Math.min(200, Number(m.episodes))
                for (let i = 1; i <= total; i++) eps.push({ episode: i, title: Translation.tr("Episode %1").arg(i) })
                item.episodesList = eps
            }
            return item
        }, (val, err, retry) => {
            callback(val, err ? Net.failureText("AniList", err, retry) : "")
        })
    }

    function _normAniList(m: var, kind: string): var {
        const studios = (m.studios && Array.isArray(m.studios.nodes)) ? m.studios.nodes.map(n => n.name) : []
        const nextEp = m.nextAiringEpisode || null
        return {
            id: Number(m.id),
            kind: kind,
            title: String((m.title && (m.title.english || m.title.romaji)) || ""),
            image: String((m.coverImage && (m.coverImage.extraLarge || m.coverImage.large)) || ""),
            banner: String(m.bannerImage || (m.coverImage && m.coverImage.extraLarge) || ""),
            description: Http.stripHtml(m.description || ""),
            year: String(m.seasonYear || ""),
            score: Number(m.averageScore || 0) / 10,
            genres: Array.isArray(m.genres) ? m.genres : [],
            studios: studios,
            episodes: Number(m.episodes || 0),
            chapters: Number(m.chapters || 0),
            airingAt: Number((nextEp && nextEp.airingAt) || 0),
            nextEpisode: Number((nextEp && nextEp.episode) || 0),
            trailer: (m.trailer && m.trailer.site === "youtube" && m.trailer.id) ? String(m.trailer.id) : "",
            type: String(m.format || (kind === "manga" ? "Manga" : "Anime")),
            film: m.format === "MOVIE",
            sourceType: "anilist",
            url: String(m.siteUrl || "")
        }
    }

    // ── MangaDex Official API ──
    function fetchMangaDex(search: string, pageNum: int, callback: var): void {
        const offset = Math.max(0, ((pageNum || 1) - 1) * 24)
        let url = "https://api.mangadex.org/manga?limit=24&offset=" + offset
            + "&includes[]=cover_art&includes[]=author&contentRating[]=safe&contentRating[]=suggestive&order[followedCount]=desc"
        if (search && search.trim().length > 0) url += "&title=" + encodeURIComponent(search.trim())
        Net.ask(url, "", data => {
            const list = Array.isArray(data && data.data) ? data.data : []
            return { items: list.map(m => root._normMangaDex(m)), hasNext: list.length >= 24 }
        }, (val, err, retry) => {
            callback(val, err ? Net.failureText("MangaDex", err, retry) : "")
        })
    }

    function fetchMangaDexChapters(mangaId: string, lang: string, callback: var): void {
        const safeLang = /^[a-z]{2}(-[a-z]{2})?$/i.test(lang || "") ? lang.toLowerCase() : "en"
        const url = "https://api.mangadex.org/manga/" + encodeURIComponent(mangaId)
            + "/feed?limit=96&translatedLanguage[]=" + encodeURIComponent(safeLang)
            + "&order[chapter]=asc&contentRating[]=safe&contentRating[]=suggestive"
        Net.ask(url, "", data => {
            const list = Array.isArray(data && data.data) ? data.data : []
            return list.filter(c => c && c.attributes && Number(c.attributes.pages || 0) > 0).map(c => ({
                id: String(c.id),
                chapter: String(c.attributes.chapter || "0"),
                title: String(c.attributes.title || ""),
                pages: Number(c.attributes.pages || 0),
                lang: String(c.attributes.translatedLanguage || safeLang),
                sourceType: "mangadex"
            }))
        }, (val, err, retry) => {
            callback(val || [], err ? Net.failureText("MangaDex", err, retry) : "")
        })
    }

    function _normMangaDex(m: var): var {
        const attrs = m.attributes || {}
        const titles = attrs.title || {}
        const title = String(titles.en || titles["ja-ro"] || titles[Object.keys(titles)[0]] || "Manga")
        const desc = attrs.description || {}
        const synopsis = String(desc.en || desc.es || desc[Object.keys(desc)[0]] || "")
        let coverFile = ""
        const authors = []
        const rels = Array.isArray(m.relationships) ? m.relationships : []
        for (let i = 0; i < rels.length; i++) {
            if (rels[i].type === "cover_art" && rels[i].attributes && rels[i].attributes.fileName) coverFile = String(rels[i].attributes.fileName)
            if (rels[i].type === "author" && rels[i].attributes && rels[i].attributes.name) authors.push(String(rels[i].attributes.name))
        }
        const cover = coverFile ? ("https://uploads.mangadex.org/covers/" + m.id + "/" + coverFile + ".512.jpg") : ""
        const genres = (Array.isArray(attrs.tags) ? attrs.tags : [])
            .map(t => t && t.attributes && t.attributes.name && t.attributes.name.en)
            .filter(Boolean).slice(0, 6)
        return {
            id: String(m.id),
            kind: "manga",
            title: title,
            image: cover,
            banner: cover,
            description: synopsis,
            year: String(attrs.year || ""),
            score: 0,
            genres: genres,
            authors: authors,
            type: "Manga",
            sourceType: "mangadex"
        }
    }

    // ── Books: Gutendex (public domain EPUBs) ──
    function fetchBooks(search: string, pageNum: int, callback: var): void {
        let url = "https://gutendex.com/books/?page=" + (pageNum || 1)
        if (search && search.trim().length > 0) url += "&search=" + encodeURIComponent(search.trim())
        Net.ask(url, "", data => {
            const list = Array.isArray(data && data.results) ? data.results : []
            return { items: list.map(b => root._normGutendex(b)), hasNext: Boolean(data && data.next) }
        }, (val, err, retry) => {
            callback(val, err ? Net.failureText("Gutendex", err, retry) : "")
        })
    }

    function _normGutendex(b: var): var {
        const formats = b.formats || {}
        const epubUrl = String(formats["application/epub+zip"] || "")
        const authors = (Array.isArray(b.authors) ? b.authors : [])
            .map(a => String(a.name || "").split(", ").reverse().join(" ")).filter(Boolean)     // "Shelley, Mary" → "Mary Shelley"
        const genres = (Array.isArray(b.bookshelves) ? b.bookshelves : []).concat(Array.isArray(b.subjects) ? b.subjects : []).slice(0, 5)
            .map(g => String(g).replace(/^Category: /, ""))
        return {
            id: "gutenberg:" + String(b.id),
            kind: "book",
            title: String(b.title || ""),
            // Gutenberg answers 503 when a shelf of covers is asked for at once, so the card letters its own.
            image: "",
            banner: "",
            description: String((b.summaries || [])[0] || ""),
            year: "",
            score: 0,
            genres: genres,
            authors: authors,
            type: "EPUB Book",
            sourceType: "gutendex",
            epubUrl: epubUrl
        }
    }

    // ── Platforms & Custom Sources (loaded on demand) ──
    property string _platformInput: ""
    property string _customInput: ""

    function ensurePlatformsLoaded(): void {
        if (!root.platformsLoaded) root.refreshPlatforms()
    }

    function ensureCustomLoaded(): void {
        if (!root.customLoaded) root.refreshCustomSources()
    }

    function refreshPlatforms(): void {
        if (!Corner.open || platformProc.running) return
        root.platformsLoaded = true
        const channels = ProfileStore.activeProfile ? (ProfileStore.activeProfile.channels || []) : []
        if (channels.length === 0 && !Corner.secretStatus.youtubeApiKey && !Corner.secretStatus.twitchToken) {
            root.platformItems = []
            root.platformsError = ""
            return
        }
        root.platformsLoading = true
        root.platformsError = ""
        root._platformInput = JSON.stringify({ channels: channels })
        platformProc.running = true
    }

    function refreshCustomSources(): void {
        if (!Corner.open || customProc.running) return
        root.customLoaded = true
        const srcs = SourceStore.catalogSources
        if (srcs.length === 0) {
            root.customSourceItems = []
            root.customError = ""
            return
        }
        root.customLoading = true
        root.customError = ""
        root._customInput = JSON.stringify({ sources: srcs })
        customProc.running = true
    }

    Process {
        id: platformProc
        stdinEnabled: true
        command: ["python3", Corner.scriptPath("catalog_index.py"), "platforms"]
        onStarted: { platformProc.write(root._platformInput + "\n"); platformProc.stdinEnabled = false }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text)
                    root.platformItems = Array.isArray(parsed.items) ? parsed.items : []
                    root.platformsError = String(parsed.error || "")
                } catch (e) { root.platformsError = Translation.tr("Could not read platform feeds") }
            }
        }
        onExited: { platformProc.stdinEnabled = true; root.platformsLoading = false }
    }

    Process {
        id: customProc
        stdinEnabled: true
        command: ["python3", Corner.scriptPath("catalog_index.py"), "sources"]
        onStarted: { customProc.write(root._customInput + "\n"); customProc.stdinEnabled = false }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text)
                    root.customSourceItems = Array.isArray(parsed.items) ? parsed.items : []
                    root.customError = String(parsed.error || "")
                } catch (e) { root.customError = Translation.tr("Could not index custom sources") }
            }
        }
        onExited: { customProc.stdinEnabled = true; root.customLoading = false }
    }

    Connections {
        target: Corner
        function onOpenChanged(): void {
            if (!Corner.open) {
                platformProc.running = false
                customProc.running = false
                root.platformsLoading = false
                root.customLoading = false
            } else {
                root.loadHome()
            }
        }
        function onSecretsUpdated(): void { if (root.platformsLoaded) root.refreshPlatforms() }
    }

    Connections {
        target: ProfileStore
        function onActiveProfileChanged(): void {
            root.platformsLoaded = false
            if (Corner.open && Corner.place === "live") root.refreshPlatforms()
        }
    }
}
