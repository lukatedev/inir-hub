import QtQuick
import Quickshell
import qs.services
import "../ui"
import "../shell"
import "../state"

// Films, series or anime: a wall of posters by order and genre that keeps growing as it is scrolled.
Scroll {
    id: root

    readonly property string kind: root._kind
    property string _kind: ({ movies: "movie", series: "series", anime: "anime" })[Corner.place] ?? "movie"
    readonly property bool anime: root.kind === "anime"
    readonly property var orders: root.anime
        ? [{ id: "TRENDING_DESC", name: Translation.tr("On now") }, { id: "POPULARITY_DESC", name: Translation.tr("Most seen") }, { id: "SCORE_DESC", name: Translation.tr("Best rated") }]
        : [{ id: "top", name: Translation.tr("On now") }, { id: "imdbRating", name: Translation.tr("Best rated") }]
    property string order: root.orders[0].id
    property string genre: Corner.genre
    property var items: []
    property int page: 0
    property bool more: true
    property bool loading: false
    property string error: ""
    property int _ask: 0
    readonly property int columns: Math.max(4, Math.floor((root.width - 2 * Skin.margin + Skin.px(12)) / Skin.px(172)))
    readonly property real cell: (root.width - 2 * Skin.margin - (root.columns - 1) * Skin.px(12)) / root.columns
    readonly property var lead: root.items.find(i => i.banner && i.banner !== i.image) ?? null

    function start(): void {
        root.items = []
        root.page = 0
        root.more = true
        root.loading = false
        root._ask++
        root.fetch()
    }
    function fetch(): void {
        if (root.loading || !root.more) return
        root.loading = true
        root.error = ""
        const ask = root._ask
        const done = (res, err) => {
            if (ask !== root._ask) return
            root.loading = false
            if (err) { root.error = err; return }
            root.page++
            root.more = res.hasNext
            const seen = {}
            root.items.forEach(i => seen[i.id] = true)
            root.items = root.items.concat(ProfileStore.filterItems(res.items).filter(i => !seen[i.id]))
        }
        if (root.anime) CatalogService.fetchAniList("ANIME", { sort: root.order, genre: root.genre }, root.page + 1, done)
        else CatalogService.fetchCinemeta({ kind: root.kind, catalog: root.order, genre: root.genre }, root.page + 1, done)
    }

    contentHeight: grid.y + grid.height + Skin.px(80)
    onContentYChanged: if (contentY + height * 2 > contentHeight && !root.error) root.fetch()
    Component.onCompleted: { Corner.genre = ""; root.start() }

    Glow { width: root.width; height: root.height * 0.7; source: root.lead?.banner ?? "" }

    Txt {
        id: head
        x: Skin.margin; y: Skin.px(44)
        role: "display"
        text: root.kind === "movie" ? Translation.tr("Films") : root.kind === "series" ? Translation.tr("Series") : Translation.tr("Anime")
    }
    Row {
        id: order
        anchors { right: parent.right; rightMargin: Skin.margin; bottom: head.bottom; bottomMargin: Skin.px(8) }
        spacing: Skin.px(6)
        Repeater {
            model: root.orders
            Choice {
                required property var modelData
                label: modelData.name
                on: root.order === modelData.id
                onActivated: { root.order = modelData.id; root.start() }
            }
        }
    }
    Strip {
        id: genres
        anchors { top: head.bottom; topMargin: Skin.px(18); left: parent.left; right: parent.right }
        height: Skin.px(38)
        spacing: Skin.px(6)
        model: [""].concat(root.anime ? Genres.anime : Genres.screen)
        delegate: Choice {
            required property string modelData
            label: modelData ? Genres.say(modelData) : Translation.tr("Every genre")
            on: root.genre === modelData
            onActivated: { root.genre = modelData; root.start() }
        }
    }
    Grid {
        id: grid
        x: Skin.margin
        anchors { top: genres.bottom; topMargin: Skin.px(26) }
        columns: root.columns
        spacing: Skin.px(12)
        Repeater {
            model: ScriptModel { values: root.items; objectProp: "id" }
            Item {
                id: slot
                required property var modelData
                readonly property bool near: y + height > root.contentY - grid.y - root.height && y < root.contentY - grid.y + root.height * 2
                width: root.cell; height: root.cell * 1.5
                Loader { anchors.fill: parent; active: slot.near; sourceComponent: Card { item: slot.modelData } }
            }
        }
        Repeater {
            model: root.loading ? root.columns * (root.items.length ? 1 : 3) : 0
            Rectangle { width: root.cell; height: root.cell * 1.5; radius: Skin.card; color: Skin.seat }
        }
    }
    Say {
        x: Skin.margin
        width: parent.width - 2 * Skin.margin
        y: grid.y + (root.items.length ? grid.height + Skin.px(24) : Skin.px(20))
        visible: root.error.length > 0 || (!root.loading && root.items.length === 0)
        title: root.error ? Translation.tr("The catalogue did not answer") : Translation.tr("Nothing here with that genre")
        detail: root.error || Translation.tr("Choose another genre or another order.")
        action: root.error ? Translation.tr("Ask again") : ""
        onChosen: root.fetch()
    }
}
