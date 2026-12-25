import QtQuick
import qs.services
import "../ui"
import "../shell"
import "../state"

// What to watch now: one title on the big screen, then what was left half way, the charts and what fits the person.
Scroll {
    id: root

    readonly property var pool: CatalogService.combinedPool
    // One of each kind in turn, only those with a wide picture and something to say.
    readonly property var featured: {
        const good = list => ProfileStore.filterItems(list).filter(i => i.banner && i.banner !== i.image && i.description)
        const a = good(CatalogService.trendingMovies), b = good(CatalogService.trendingSeries), c = good(CatalogService.trendingAnime)
        return [a[0], b[0], c[0], a[1], b[1]].filter(Boolean)
    }
    readonly property bool failed: root.pool.length === 0 && Object.keys(CatalogService.errors).length >= 3

    clip: false     // the big picture runs under the rail
    contentHeight: column.height + Skin.px(60)
    Component.onCompleted: { CatalogService.loadHome(); CatalogService.loadReading() }

    Column {
        id: column
        width: root.width
        spacing: Skin.px(38)

        Item {
            width: parent.width
            height: Math.max(Skin.px(430), root.height * 0.8)
            Hero {
                anchors { fill: parent; leftMargin: -Skin.rail }
                items: root.featured
                live: root.contentY < height * 0.5 && Corner.titles.length === 0 && !Corner.peek && !PlayerState.builtinOpen && !Corner.watchSheetOpen && Corner.introDone
            }
            Say {
                visible: root.featured.length === 0
                x: Skin.margin
                width: Skin.px(520)
                anchors.verticalCenter: parent.verticalCenter
                busy: !root.failed
                title: root.failed ? Translation.tr("The catalogues did not answer") : Translation.tr("Bringing today's titles")
                detail: root.failed ? CatalogService.errors.trendingMovies ?? "" : ""
                action: root.failed ? Translation.tr("Ask again") : ""
                onChosen: CatalogService.loadHome()
            }
        }

        Shelf { page: root; wide: true; resumes: true; title: Translation.tr("Keep watching"); items: ProfileStore.continueWatching }
        TopTen { page: root; title: Translation.tr("Top 10 films"); items: ProfileStore.filterItems(CatalogService.trendingMovies) }
        Moods { page: root; pool: root.pool }
        Shelf {
            page: root
            title: ProfileStore.profiles.length > 1 ? Translation.tr("Picked for %1").arg(ProfileStore.activeProfile?.name ?? "") : Translation.tr("Picked for you")
            items: ProfileStore.latestAnchor ? ProfileStore.rankForProfile(root.pool, 20, true) : []
        }
        Shelf {
            page: root
            wide: true
            title: Translation.tr("Series people are on")
            items: ProfileStore.filterItems(CatalogService.trendingSeries).slice(0, 24)
            loading: true
            error: CatalogService.errors.trendingSeries ?? ""
            onRetry: CatalogService.loadHome()
        }
        Repeater {
            model: ProfileStore.latestAnchor ? ProfileStore.becauseRows(root.pool, 2) : []
            Shelf {
                required property var modelData
                page: root
                title: (modelData.isRead ? Translation.tr("Because you read %1") : Translation.tr("Because of %1")).arg(modelData.anchor.title)
                items: modelData.items
            }
        }
        Shelf {
            page: root
            title: Translation.tr("Anime this season")
            items: ProfileStore.filterItems(CatalogService.trendingAnime)
            loading: true
            error: CatalogService.errors.trendingAnime ?? ""
            onRetry: CatalogService.loadHome()
        }
        Shelf { page: root; resumes: true; title: Translation.tr("Keep reading"); items: ProfileStore.continueReading }
        Shelf {
            page: root
            title: Translation.tr("Manga")
            items: ProfileStore.filterItems(CatalogService.popularManga)
            loading: true
            error: CatalogService.errors.popularManga ?? ""
            onRetry: CatalogService.loadReading()
        }
    }
}
