import QtQuick
import Quickshell
import qs.services
import "../ui"
import "../shell"
import "../state"

// Manga and public domain books, with a search of their own.
Scroll {
    id: root

    property string kind: "manga"
    property string query: ""
    property var items: []
    property int page: 0
    property bool more: true
    property bool loading: false
    property string error: ""
    property int _ask: 0
    readonly property int columns: Math.max(4, Math.floor((root.width - 2 * Skin.margin + Skin.px(12)) / Skin.px(172)))
    readonly property real cell: (root.width - 2 * Skin.margin - (root.columns - 1) * Skin.px(12)) / root.columns

    function start(): void {
        root._ask++
        root.items = []
        root.page = 0
        root.more = true
        root.loading = false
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
        if (root.kind === "manga") CatalogService.fetchMangaDex(root.query, root.page + 1, done)
        else CatalogService.fetchBooks(root.query, root.page + 1, done)
    }

    contentHeight: grid.y + grid.height + column.y + Skin.px(80)
    onContentYChanged: if (contentY + height * 2 > contentHeight && !root.error) root.fetch()
    Component.onCompleted: { root.start(); CatalogService.ensureCustomLoaded() }

    Glow { width: root.width; height: root.height * 0.7; source: root.kind === "manga" ? root.items[0]?.image ?? "" : "" }

    Column {
        id: column
        y: Skin.px(44)
        width: root.width
        spacing: Skin.px(30)
        Item {
            width: parent.width; height: head.height
            Txt { id: head; x: Skin.margin; role: "display"; text: Translation.tr("Read") }
            Row {
                anchors { right: parent.right; rightMargin: Skin.margin; bottom: parent.bottom; bottomMargin: Skin.px(6) }
                spacing: Skin.px(6)
                Choice { anchors.verticalCenter: parent.verticalCenter; label: Translation.tr("Manga"); on: root.kind === "manga"; onActivated: { root.kind = "manga"; root.start() } }
                Choice { anchors.verticalCenter: parent.verticalCenter; label: Translation.tr("Books"); on: root.kind === "book"; onActivated: { root.kind = "book"; root.start() } }
                Item { width: Skin.px(8); height: 1 }
                Field {
                    id: entry
                    width: Skin.px(280)
                    icon: "search"
                    hint: root.kind === "manga" ? Translation.tr("Title of a manga") : Translation.tr("Title or author")
                    onAccepted: { root.query = entry.text.trim(); root.start() }
                }
            }
        }
        Shelf { page: root; resumes: true; title: Translation.tr("Keep reading"); items: root.query ? [] : ProfileStore.continueReading }
        Shelf { page: root; title: Translation.tr("From your folders and feeds"); items: root.query ? [] : CatalogService.customSourceItems.filter(i => i.kind === "manga" || i.kind === "book") }
        Txt {
            x: Skin.margin
            role: "heading"
            text: root.query ? Translation.tr("Results for %1").arg(root.query) : root.kind === "manga" ? Translation.tr("Most followed on MangaDex") : Translation.tr("Most read at Project Gutenberg")
        }
    }
    Grid {
        id: grid
        x: Skin.margin
        y: column.y + column.height + Skin.px(14)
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
            model: root.loading ? root.columns * (root.items.length ? 1 : 2) : 0
            Rectangle { width: root.cell; height: root.cell * 1.5; radius: Skin.card; color: Skin.seat }
        }
    }
    Say {
        x: Skin.margin
        width: parent.width - 2 * Skin.margin
        y: grid.y + (root.items.length ? grid.height + Skin.px(24) : 0)
        visible: root.error.length > 0 || (!root.loading && root.items.length === 0)
        title: root.error ? Translation.tr("The library did not answer") : Translation.tr("No title like that")
        detail: root.error || Translation.tr("Try fewer words, or the original title.")
        action: root.error ? Translation.tr("Ask again") : ""
        onChosen: root.fetch()
    }
}
