pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// VisionOS / Apple TV+ / Netflix Home with 1-second unified skeleton reveal, full keyboard Up/Down/Left/Right/Enter nav,
// and live Hero preview sync when stepping through cards!
Item {
    id: root
    focus: true

    property bool revealReady: MediaOptions.perfSkeletonDelayMs <= 0
    property int activeRow: 0
    property var highlightedItem: null

    readonly property var heroItems: {
        const ranked = ProfileStore.rankForProfile(CatalogService.combinedPool, 6, false)
        if (ranked.length > 0) return ranked
        return ProfileStore.filterItems(CatalogService.trendingMovies.concat(CatalogService.trendingAnime)).slice(0, 6)
    }
    readonly property var topPicks: ProfileStore.rankForProfile(CatalogService.combinedPool, 18, true)
    readonly property var becauseList: ProfileStore.becauseRows(CatalogService.combinedPool, 2)
    readonly property var specials: ProfileStore.specialSections(CatalogService.combinedPool)

    readonly property var visibleShelves: [
        cwShelf, picksShelf, crShelf,
        becauseShelf1, genreSpotShelf, becauseShelf2,
        bingeShelf, readingShelf,
        moviesShelf, seriesShelf, animeShelf, mangaShelf, booksShelf
    ].filter(s => s && s.visible)

    function openSidebar(): void {
        SoundEffects.playNav()
        MediaOptions.sidebarOpen = true
    }

    function becauseTitle(entry: var): string {
        if (!entry || !entry.anchor) return ""
        return entry.isRead
            ? Translation.tr("Because you read %1, we have…").arg(entry.anchor.title)
            : Translation.tr("Because you watched %1, we have…").arg(entry.anchor.title)
    }

    function openItem(item: var, directWatch: bool): void {
        if (!item) return
        if (directWatch || item.kind === "video") PlayerState.beginWatch(item, item._episode || null)
        else if (item.kind === "book" && item._page !== undefined) ReaderState.openBook(item)
        else MediaOptions.openDetail(item)
    }

    function scrollToRow(rowIdx: int): void {
        const list = root.visibleShelves
        const item = list[rowIdx]
        if (!item) return
        const targetY = Math.max(0, Math.min(Math.max(0, mainScroll.contentHeight - mainScroll.height), item.y - StudioSkin.gapLg * 2))
        mainScroll.contentY = targetY
    }

    Keys.onDownPressed: {
        MediaOptions.closeShowcase()
        const list = root.visibleShelves
        if (list.length === 0) return
        root.activeRow = Math.min(list.length - 1, root.activeRow + 1)
        SoundEffects.playNav()
        root.scrollToRow(root.activeRow)
    }
    Keys.onUpPressed: {
        MediaOptions.closeShowcase()
        if (root.activeRow > 0) {
            root.activeRow--
            SoundEffects.playNav()
            root.scrollToRow(root.activeRow)
        } else {
            mainScroll.contentY = 0
            root.highlightedItem = null
        }
    }
    Keys.onLeftPressed: {
        const shelf = root.visibleShelves[root.activeRow]
        if (shelf) shelf.moveSelection(-1)
    }
    Keys.onRightPressed: {
        const shelf = root.visibleShelves[root.activeRow]
        if (shelf) shelf.moveSelection(1)
    }
    Keys.onReturnPressed: {
        const shelf = root.visibleShelves[root.activeRow]
        if (shelf) shelf.activateSelected()
    }
    Keys.onEnterPressed: {
        const shelf = root.visibleShelves[root.activeRow]
        if (shelf) shelf.activateSelected()
    }

    Timer {
        id: revealTimer
        interval: Math.max(0, MediaOptions.perfSkeletonDelayMs)
        repeat: false
        onTriggered: root.revealReady = true
    }

    Timer {
        id: lazySecondaryTimer
        interval: 1200
        repeat: false
        onTriggered: {
            CatalogService.ensureMangaLoaded()
            CatalogService.ensureBooksLoaded()
        }
    }

    Component.onCompleted: {
        root.forceActiveFocus()
        CatalogService.loadHome(false)
        lazySecondaryTimer.restart()
        if (MediaOptions.perfSkeletonDelayMs > 0) {
            root.revealReady = false
            revealTimer.restart()
        }
    }

    // 1-second unified skeleton reveal screen
    Flickable {
        visible: !root.revealReady || (root.heroItems.length === 0 && CatalogService.lastCatalogError.length === 0)
        anchors.fill: parent
        contentWidth: width
        contentHeight: skelCol.implicitHeight + StudioSkin.padPage * 2
        clip: true
        interactive: false

        ColumnLayout {
            id: skelCol
            x: StudioSkin.padPage
            y: StudioSkin.gapMd
            width: parent.width - StudioSkin.padPage * 2
            spacing: StudioSkin.gapLg

            StSkeleton {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(Math.round(StudioSkin.unit * 22), StudioSkin.heroHeight)
                radius: StudioSkin.radiusLg
            }
            Repeater {
                model: 2
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StSkeleton { Layout.preferredWidth: Math.round(StudioSkin.unit * 14); Layout.preferredHeight: Math.round(StudioSkin.unit * 1.6); radius: StudioSkin.radiusSm }
                    Row {
                        spacing: StudioSkin.gapMd
                        Repeater {
                            model: 6
                            StSkeleton { width: StudioSkin.posterWidth; height: StudioSkin.posterHeight; radius: StudioSkin.radiusMd }
                        }
                    }
                }
            }
        }
    }

    // Real Home Content
    Flickable {
        id: mainScroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: col.implicitHeight + StudioSkin.padPage * 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        opacity: (root.revealReady && (root.heroItems.length > 0 || CatalogService.lastCatalogError.length > 0)) ? 1.0 : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }
        Behavior on contentY { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }

        ScrollBar.vertical: StScrollBar {}

        ColumnLayout {
            id: col
            x: StudioSkin.padPage
            y: StudioSkin.gapMd
            width: mainScroll.width - StudioSkin.padPage * 2
            spacing: StudioSkin.gapLg

            // Error state
            Rectangle {
                visible: CatalogService.lastCatalogError.length > 0 && root.heroItems.length === 0
                Layout.fillWidth: true
                implicitHeight: errRow.implicitHeight + StudioSkin.gapMd * 2
                radius: StudioSkin.radiusMd
                color: StudioSkin.surface
                border.width: 1
                border.color: StudioSkin.danger
                RowLayout {
                    id: errRow
                    anchors.fill: parent
                    anchors.margins: StudioSkin.gapMd
                    spacing: StudioSkin.gapMd
                    StIcon { glyph: "cloud_off"; color: StudioSkin.danger }
                    StText { Layout.fillWidth: true; text: CatalogService.lastCatalogError; wrapMode: Text.WordWrap }
                    StButton { label: Translation.tr("Retry"); glyph: "refresh"; variant: "primary"; compact: true; onClicked: CatalogService.loadHome(true) }
                }
            }

            // Full-width Hero Billboard
            HeroBillboard {
                Layout.fillWidth: true
                items: root.heroItems
                overrideItem: StudioSkin.layoutMode === "netflix" ? root.highlightedItem : null
            }

            // Direct persistent Carousels (never torn down while secondary catalogs stream in)
            MediaCarousel {
                id: cwShelf
                Layout.fillWidth: true
                title: Translation.tr("Continue Watching")
                seeAllPlace: "continue"
                landscape: true
                items: ProfileStore.continueWatching
                rowFocused: root.visibleShelves[root.activeRow] === cwShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(cwShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, true)
            }

            MediaCarousel {
                id: picksShelf
                Layout.fillWidth: true
                title: Translation.tr("Top Picks for %1").arg(ProfileStore.activeProfile.name)
                subtitle: ProfileStore.favoriteGenres.join(" · ")
                landscape: StudioSkin.layoutMode === "vision-glass"
                items: root.topPicks
                rowFocused: root.visibleShelves[root.activeRow] === picksShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(picksShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: crShelf
                Layout.fillWidth: true
                title: Translation.tr("Continue Reading")
                seeAllPlace: "continue"
                items: ProfileStore.continueReading
                rowFocused: root.visibleShelves[root.activeRow] === crShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(crShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: becauseShelf1
                Layout.fillWidth: true
                readonly property var entry: root.becauseList.length > 0 ? root.becauseList[0] : null
                title: root.becauseTitle(entry)
                subtitle: entry && entry.anchor && Array.isArray(entry.anchor.genres) ? entry.anchor.genres.slice(0, 3).join(" · ") : ""
                items: entry ? entry.items : []
                rowFocused: root.visibleShelves[root.activeRow] === becauseShelf1
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(becauseShelf1)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: genreSpotShelf
                Layout.fillWidth: true
                title: root.specials.favoriteGenreName ? Translation.tr("Spotlight: %1").arg(root.specials.favoriteGenreName) : ""
                subtitle: Translation.tr("Tailored to %1's taste").arg(ProfileStore.activeProfile.name)
                seeAllPlace: "genres"
                items: root.specials.favoriteGenreName ? (root.specials.genreSpotlight || []) : []
                rowFocused: root.visibleShelves[root.activeRow] === genreSpotShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(genreSpotShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: becauseShelf2
                Layout.fillWidth: true
                readonly property var entry: root.becauseList.length > 1 ? root.becauseList[1] : null
                title: root.becauseTitle(entry)
                subtitle: entry && entry.anchor && Array.isArray(entry.anchor.genres) ? entry.anchor.genres.slice(0, 3).join(" · ") : ""
                items: entry ? entry.items : []
                rowFocused: root.visibleShelves[root.activeRow] === becauseShelf2
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(becauseShelf2)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: bingeShelf
                Layout.fillWidth: true
                title: Translation.tr("Binge Night")
                subtitle: Translation.tr("Series & anime picked for marathon sessions")
                landscape: true
                items: root.specials.bingeNight || []
                rowFocused: root.visibleShelves[root.activeRow] === bingeShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(bingeShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: readingShelf
                Layout.fillWidth: true
                title: Translation.tr("Reading Lounge")
                subtitle: Translation.tr("Manga & books matched to your profile")
                items: root.specials.readingLounge || []
                rowFocused: root.visibleShelves[root.activeRow] === readingShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(readingShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: moviesShelf
                Layout.fillWidth: true
                title: Translation.tr("Trending Movies")
                seeAllPlace: "movies"
                items: ProfileStore.filterItems(CatalogService.trendingMovies)
                rowFocused: root.visibleShelves[root.activeRow] === moviesShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(moviesShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: seriesShelf
                Layout.fillWidth: true
                title: Translation.tr("Popular Series")
                seeAllPlace: "movies"
                items: ProfileStore.filterItems(CatalogService.trendingSeries)
                rowFocused: root.visibleShelves[root.activeRow] === seriesShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(seriesShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: animeShelf
                Layout.fillWidth: true
                title: Translation.tr("Trending Anime")
                seeAllPlace: "anime"
                items: ProfileStore.filterItems(CatalogService.trendingAnime)
                rowFocused: root.visibleShelves[root.activeRow] === animeShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(animeShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: mangaShelf
                Layout.fillWidth: true
                title: Translation.tr("Popular Manga")
                seeAllPlace: "manga"
                items: ProfileStore.filterItems(CatalogService.popularManga)
                rowFocused: root.visibleShelves[root.activeRow] === mangaShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(mangaShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }

            MediaCarousel {
                id: booksShelf
                Layout.fillWidth: true
                title: Translation.tr("Open Books & Classics")
                seeAllPlace: "books"
                items: ProfileStore.filterItems(CatalogService.popularBooks)
                rowFocused: root.visibleShelves[root.activeRow] === booksShelf
                onLeftEdgePressed: root.openSidebar()
                onItemHighlighted: item => { root.activeRow = Math.max(0, root.visibleShelves.indexOf(booksShelf)); if (StudioSkin.layoutMode === "netflix") root.highlightedItem = item }
                onItemActivated: item => root.openItem(item, false)
            }
        }
    }
}
