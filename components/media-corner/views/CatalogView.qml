pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Virtualized GridView catalog with 1-second unified skeleton reveal and null-safe on-demand loading.
Item {
    id: root
    focus: true
    property string section: "movies" // movies | anime | manga | books | mylist

    property string subTab: "movie"
    property string selectedGenre: ""
    property var items: []
    property int selectedIndex: 0
    property int pageNum: 1
    property bool hasNext: false
    property bool loading: false
    property bool revealReady: MediaOptions.perfSkeletonDelayMs <= 0
    property string errorText: ""
    property int _reqTicket: 0
    property bool _alive: true

    Component.onDestruction: root._alive = false

    readonly property var movieGenres: ["", "Action", "Adventure", "Animation", "Comedy", "Crime", "Documentary", "Drama", "Fantasy", "Horror", "Mystery", "Romance", "Sci-Fi", "Thriller"]
    readonly property var animeGenres: ["", "Action", "Adventure", "Comedy", "Drama", "Fantasy", "Mecha", "Mystery", "Psychological", "Romance", "Sci-Fi", "Slice of Life", "Sports", "Supernatural"]

    Timer {
        id: revealTimer
        interval: Math.max(0, MediaOptions.perfSkeletonDelayMs)
        repeat: false
        onTriggered: if (root._alive) root.revealReady = true
    }

    function resetAndLoad(): void {
        root._reqTicket++
        root.pageNum = 1
        root.items = []
        root.errorText = ""
        root.hasNext = false
        if (root.section === "mylist") {
            root.items = ProfileStore.watchlistItems
            root.revealReady = true
            return
        }
        if (MediaOptions.perfSkeletonDelayMs > 0) {
            root.revealReady = false
            revealTimer.restart()
        } else {
            root.revealReady = true
        }
        root.loadPage(1, false)
    }

    function loadPage(page: int, append: bool): void {
        if (!MediaOptions.open) return
        root.loading = true
        root.errorText = ""
        const ticket = root._reqTicket

        const finish = (res, err) => {
            if (!root || !root._alive || ticket !== root._reqTicket) return
            root.loading = false
            if (err) { root.errorText = err; return }
            const incoming = ProfileStore.filterItems((res && res.items) ? res.items : [])
            root.items = append ? root.items.concat(incoming) : incoming
            root.hasNext = Boolean(res && res.hasNext)
            root.pageNum = page
        }

        if (root.section === "movies") {
            CatalogService.fetchCinemeta({ kind: root.subTab === "series" ? "series" : "movie", genre: root.selectedGenre }, page, finish)
        } else if (root.section === "anime") {
            const filter = root.subTab === "airing"
                ? { status: "RELEASING", sort: "POPULARITY_DESC", genre: root.selectedGenre }
                : root.subTab === "top"
                    ? { sort: "SCORE_DESC", genre: root.selectedGenre }
                    : { sort: "TRENDING_DESC", genre: root.selectedGenre }
            CatalogService.fetchAniList("ANIME", filter, page, finish)
        } else if (root.section === "manga") {
            if (root.subTab === "anilist") {
                CatalogService.fetchAniList("MANGA", { sort: "POPULARITY_DESC", genre: root.selectedGenre }, page, finish)
            } else if (root.subTab === "local") {
                CatalogService.ensureCustomLoaded()
                root.loading = false
                root.items = ProfileStore.filterItems(CatalogService.customSourceItems.filter(it => it.kind === "manga"))
            } else {
                CatalogService.fetchMangaDex("", page, finish)
            }
        } else if (root.section === "books") {
            if (root.subTab === "local") {
                CatalogService.ensureCustomLoaded()
                root.loading = false
                root.items = ProfileStore.filterItems(CatalogService.customSourceItems.filter(it => it.kind === "book"))
            } else {
                CatalogService.fetchBooks("", page, finish)
            }
        }
    }

    onSectionChanged: {
        root.selectedGenre = ""
        root.subTab = root.section === "movies" ? "movie"
            : root.section === "anime" ? "popular"
            : root.section === "manga" ? "mangadex" : "gutendex"
        root.resetAndLoad()
    }
    Component.onCompleted: { root.forceActiveFocus(); root.resetAndLoad() }

    Keys.onLeftPressed: {
        MediaOptions.closeShowcase()
        const cols = Math.max(1, Math.floor(grid.width / Math.max(1, grid.cellWidth)))
        if (root.items.length === 0 || (root.selectedIndex % cols === 0)) {
            SoundEffects.playNav()
            MediaOptions.sidebarOpen = true
            return
        }
        root.selectedIndex = Math.max(0, root.selectedIndex - 1)
        grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onRightPressed: {
        MediaOptions.closeShowcase()
        if (root.items.length === 0) return
        root.selectedIndex = Math.min(root.items.length - 1, root.selectedIndex + 1)
        grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onUpPressed: {
        MediaOptions.closeShowcase()
        const cols = Math.max(1, Math.floor(grid.width / Math.max(1, grid.cellWidth)))
        root.selectedIndex = Math.max(0, root.selectedIndex - cols)
        grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onDownPressed: {
        MediaOptions.closeShowcase()
        const cols = Math.max(1, Math.floor(grid.width / Math.max(1, grid.cellWidth)))
        root.selectedIndex = Math.min(Math.max(0, root.items.length - 1), root.selectedIndex + cols)
        grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onReturnPressed: {
        if (root.items.length > 0) {
            const it = root.items[Math.min(root.selectedIndex, root.items.length - 1)]
            SoundEffects.playSelect()
            if (it.kind === "book" && it.localPath) ReaderState.openBook(it)
            else MediaOptions.openDetail(it)
        }
    }

    Connections {
        target: ProfileStore
        function onTasteRevisionChanged(): void {
            if (root.section === "mylist") root.items = ProfileStore.watchlistItems
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: StudioSkin.padPage
        anchors.rightMargin: StudioSkin.padPage
        anchors.topMargin: StudioSkin.gapMd
        spacing: StudioSkin.gapMd

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapMd

            StText {
                text: root.section === "movies" ? Translation.tr("Movies & Series")
                    : root.section === "anime" ? Translation.tr("Anime")
                    : root.section === "manga" ? Translation.tr("Manga")
                    : root.section === "books" ? Translation.tr("Books")
                    : Translation.tr("My List")
                role: "display"
            }

            RowLayout {
                spacing: StudioSkin.gapXs
                visible: root.section === "movies"
                StPill { label: Translation.tr("Movies"); selected: root.subTab === "movie"; onClicked: { root.subTab = "movie"; root.resetAndLoad() } }
                StPill { label: Translation.tr("Series"); selected: root.subTab === "series"; onClicked: { root.subTab = "series"; root.resetAndLoad() } }
            }

            RowLayout {
                spacing: StudioSkin.gapXs
                visible: root.section === "anime"
                StPill { label: Translation.tr("Trending"); selected: root.subTab === "popular"; onClicked: { root.subTab = "popular"; root.resetAndLoad() } }
                StPill { label: Translation.tr("Airing"); selected: root.subTab === "airing"; onClicked: { root.subTab = "airing"; root.resetAndLoad() } }
                StPill { label: Translation.tr("Top Rated"); selected: root.subTab === "top"; onClicked: { root.subTab = "top"; root.resetAndLoad() } }
            }

            RowLayout {
                spacing: StudioSkin.gapXs
                visible: root.section === "manga"
                StPill { label: "MangaDex"; selected: root.subTab === "mangadex"; onClicked: { root.subTab = "mangadex"; root.resetAndLoad() } }
                StPill { label: "AniList"; selected: root.subTab === "anilist"; onClicked: { root.subTab = "anilist"; root.resetAndLoad() } }
                StPill { label: Translation.tr("Library"); selected: root.subTab === "local"; onClicked: { root.subTab = "local"; root.resetAndLoad() } }
            }

            RowLayout {
                spacing: StudioSkin.gapXs
                visible: root.section === "books"
                StPill { label: Translation.tr("Classics"); selected: root.subTab === "gutendex"; onClicked: { root.subTab = "gutendex"; root.resetAndLoad() } }
                StPill { label: Translation.tr("Library"); selected: root.subTab === "local"; onClicked: { root.subTab = "local"; root.resetAndLoad() } }
            }

            Item { Layout.fillWidth: true }

            RowLayout {
                spacing: StudioSkin.gapXs
                StButton { glyph: "grid_on"; variant: MediaOptions.gridDensity === "compact" ? "brand" : "ghost"; compact: true; onClicked: MediaOptions.set("gridDensity", "compact") }
                StButton { glyph: "grid_view"; variant: MediaOptions.gridDensity === "comfortable" ? "brand" : "ghost"; compact: true; onClicked: MediaOptions.set("gridDensity", "comfortable") }
                StButton { glyph: "view_agenda"; variant: MediaOptions.gridDensity === "cinema" ? "brand" : "ghost"; compact: true; onClicked: MediaOptions.set("gridDensity", "cinema") }
            }
        }

        // Genre ribbon
        Flickable {
            visible: root.section === "movies" || root.section === "anime"
            Layout.fillWidth: true
            implicitHeight: genreRow.implicitHeight
            contentWidth: genreRow.implicitWidth
            contentHeight: genreRow.implicitHeight
            clip: true
            Row {
                id: genreRow
                spacing: StudioSkin.gapXs
                Repeater {
                    model: root.section === "anime" ? root.animeGenres : root.movieGenres
                    StPill {
                        required property string modelData
                        label: modelData.length === 0 ? Translation.tr("All") : modelData
                        selected: root.selectedGenre === modelData
                        onClicked: { root.selectedGenre = modelData; root.resetAndLoad() }
                    }
                }
            }
        }

        RowLayout {
            visible: root.errorText.length > 0
            Layout.fillWidth: true
            spacing: StudioSkin.gapSm
            StText { Layout.fillWidth: true; text: root.errorText; color: StudioSkin.danger; wrapMode: Text.WordWrap }
            StButton { label: Translation.tr("Retry"); glyph: "refresh"; compact: true; onClicked: root.resetAndLoad() }
        }

        // 1-second unified skeleton grid
        Item {
            visible: (!root.revealReady || (root.loading && root.items.length === 0)) && root.errorText.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            Grid {
                anchors.fill: parent
                columns: Math.max(2, Math.floor(width / (StudioSkin.posterWidth + StudioSkin.gapMd)))
                spacing: StudioSkin.gapMd
                Repeater {
                    model: 12
                    StSkeleton { width: StudioSkin.posterWidth; height: StudioSkin.posterHeight; radius: StudioSkin.radiusMd }
                }
            }
        }

        Item {
            visible: root.revealReady && !root.loading && root.items.length === 0 && root.errorText.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                anchors.centerIn: parent
                spacing: StudioSkin.gapSm
                StIcon { Layout.alignment: Qt.AlignHCenter; glyph: "inbox"; size: Math.round(StudioSkin.unit * 3); color: StudioSkin.subtle }
                StText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.section === "mylist" ? Translation.tr("Your list is empty") : Translation.tr("Nothing found here")
                    role: "subhead"
                    color: StudioSkin.muted
                }
            }
        }

        GridView {
            id: grid
            visible: root.revealReady && root.items.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool useLandscape: StudioSkin.cardAspect === "landscape"
            readonly property int cardW: (useLandscape ? StudioSkin.landscapeWidth : StudioSkin.posterWidth) + StudioSkin.gapMd
            readonly property int cardH: (useLandscape ? StudioSkin.landscapeHeight : StudioSkin.posterHeight) + (useLandscape ? StudioSkin.gapMd : Math.round(StudioSkin.unit * 3.6))
            cellWidth: Math.max(cardW, Math.floor(width / Math.max(1, Math.floor(width / cardW))))
            cellHeight: cardH
            model: root.items
            ScrollBar.vertical: StScrollBar {}

            delegate: Item {
                required property var modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight
                MediaCard {
                    anchors.horizontalCenter: parent.horizontalCenter
                    item: parent.modelData
                    landscape: grid.useLandscape
                    focused: root.selectedIndex === parent.index
                    onHovered: root.selectedIndex = parent.index
                    onActivated: mediaItem => {
                        if (mediaItem.kind === "book" && mediaItem.localPath) ReaderState.openBook(mediaItem)
                        else MediaOptions.openDetail(mediaItem)
                    }
                }
            }

            footer: Item {
                width: grid.width
                height: (root.hasNext || root.loading) ? StudioSkin.controlH + StudioSkin.gapLg : StudioSkin.gapMd
                StButton {
                    visible: root.hasNext && !root.loading
                    anchors.centerIn: parent
                    label: Translation.tr("Load more")
                    glyph: "expand_more"
                    variant: "secondary"
                    onClicked: root.loadPage(root.pageNum + 1, true)
                }
                StText { visible: root.loading; anchors.centerIn: parent; text: Translation.tr("Loading…"); color: StudioSkin.muted }
            }
        }
    }
}
