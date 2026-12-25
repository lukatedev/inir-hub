pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Instant unified search across Movies, Series, Anime, Manga, Books, and Local/Custom Sources with null-safe lifecycle.
Flickable {
    id: root
    contentWidth: width
    contentHeight: col.implicitHeight + StudioSkin.padPage * 2
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: StScrollBar {}

    property var movieResults: []
    property var seriesResults: []
    property var animeResults: []
    property var mangaResults: []
    property var bookResults: []
    property var customResults: []
    property bool searching: false
    property int searchTicket: 0
    property bool _alive: true

    Component.onDestruction: root._alive = false

    Timer {
        id: debounce
        interval: 280
        repeat: false
        onTriggered: if (root._alive) root.runSearch(MediaOptions.query)
    }

    function runSearch(rawQuery: string): void {
        const q = String(rawQuery || "").trim()
        root.searchTicket++
        const ticket = root.searchTicket
        root.movieResults = []
        root.seriesResults = []
        root.animeResults = []
        root.mangaResults = []
        root.bookResults = []
        root.customResults = []
        if (q.length < 2) { root.searching = false; return }

        root.searching = true
        const qLower = q.toLowerCase()
        root.customResults = ProfileStore.filterItems(CatalogService.customSourceItems.filter(it =>
            String(it.title || "").toLowerCase().indexOf(qLower) !== -1
        ))

        let pending = 5
        const done = () => {
            if (!root || !root._alive) return
            if (ticket === root.searchTicket && --pending <= 0) root.searching = false
        }

        CatalogService.fetchCinemeta({ kind: "movie", search: q }, 1, (res, err) => {
            if (root && root._alive && ticket === root.searchTicket && !err && res) root.movieResults = ProfileStore.filterItems(res.items)
            done()
        })
        CatalogService.fetchCinemeta({ kind: "series", search: q }, 1, (res, err) => {
            if (root && root._alive && ticket === root.searchTicket && !err && res) root.seriesResults = ProfileStore.filterItems(res.items)
            done()
        })
        CatalogService.fetchAniList("ANIME", { search: q }, 1, (res, err) => {
            if (root && root._alive && ticket === root.searchTicket && !err && res) root.animeResults = ProfileStore.filterItems(res.items)
            done()
        })
        CatalogService.fetchMangaDex(q, 1, (res, err) => {
            if (root && root._alive && ticket === root.searchTicket && !err && res) root.mangaResults = ProfileStore.filterItems(res.items)
            done()
        })
        CatalogService.fetchBooks(q, 1, (res, err) => {
            if (root && root._alive && ticket === root.searchTicket && !err && res) root.bookResults = ProfileStore.filterItems(res.items)
            done()
        })
    }

    Component.onCompleted: if (MediaOptions.query.trim().length >= 2) debounce.restart()

    Connections {
        target: MediaOptions
        function onQueryChanged(): void {
            if (MediaOptions.place === "search") debounce.restart()
        }
    }

    readonly property int totalCount: root.movieResults.length + root.seriesResults.length
        + root.animeResults.length + root.mangaResults.length + root.bookResults.length + root.customResults.length

    ColumnLayout {
        id: col
        x: StudioSkin.padPage
        y: StudioSkin.gapMd
        width: root.width - StudioSkin.padPage * 2
        spacing: StudioSkin.gapLg

        RowLayout {
            Layout.fillWidth: true
            StText { text: Translation.tr("Results for \"%1\"").arg(MediaOptions.query.trim()); role: "display"; elide: Text.ElideRight; Layout.fillWidth: true }
            StText { visible: root.searching; text: Translation.tr("Searching…"); role: "meta"; color: StudioSkin.muted }
        }

        // Skeleton row while searching
        Row {
            visible: root.searching && root.totalCount === 0
            spacing: StudioSkin.gapMd
            Repeater {
                model: 5
                StSkeleton { width: StudioSkin.posterWidth; height: StudioSkin.posterHeight; radius: StudioSkin.radiusMd }
            }
        }

        StText {
            visible: !root.searching && root.totalCount === 0 && MediaOptions.query.trim().length >= 2
            text: Translation.tr("No matches found")
            color: StudioSkin.muted
        }

        MediaCarousel { Layout.fillWidth: true; title: Translation.tr("Movies"); items: root.movieResults; onItemActivated: it => MediaOptions.openDetail(it) }
        MediaCarousel { Layout.fillWidth: true; title: Translation.tr("Series"); items: root.seriesResults; onItemActivated: it => MediaOptions.openDetail(it) }
        MediaCarousel { Layout.fillWidth: true; title: Translation.tr("Anime"); items: root.animeResults; onItemActivated: it => MediaOptions.openDetail(it) }
        MediaCarousel { Layout.fillWidth: true; title: Translation.tr("Manga"); items: root.mangaResults; onItemActivated: it => MediaOptions.openDetail(it) }
        MediaCarousel { Layout.fillWidth: true; title: Translation.tr("Books"); items: root.bookResults; onItemActivated: it => MediaOptions.openDetail(it) }
        MediaCarousel { Layout.fillWidth: true; title: Translation.tr("Library"); items: root.customResults; onItemActivated: it => MediaOptions.openDetail(it) }
    }
}
