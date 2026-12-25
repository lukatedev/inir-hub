import QtQuick
import qs.services
import "../ui"
import "../shell"
import "../state"

// One search over everything, answering while the person types. On a television the letters are on screen.
Item {
    id: root

    property string query: Corner.query
    property var found: ({})
    property var errors: ({})
    property int waiting: 0
    property int _ask: 0
    readonly property var rows: [
        { id: "movie", name: Translation.tr("Films") }, { id: "series", name: Translation.tr("Series") },
        { id: "anime", name: Translation.tr("Anime") }, { id: "manga", name: Translation.tr("Manga") }, { id: "book", name: Translation.tr("Books") }
    ]
    readonly property bool nothing: root.query.length > 1 && root.waiting === 0 && !wait.running && root.rows.every(r => (root.found[r.id] ?? []).length === 0)

    onQueryChanged: { Corner.query = root.query; wait.restart() }
    Component.onCompleted: { CatalogService.loadHome(); if (root.query) wait.restart(); entry.text = root.query; aim.restart() }
    Timer { id: aim; interval: 60; onTriggered: if (!Corner.tv) entry.forceActiveFocus() }
    Timer { id: wait; interval: 380; onTriggered: root.ask() }

    function ask(): void {
        const q = root.query.trim()
        const ask = ++root._ask
        root.errors = ({})
        if (q.length < 2) { root.found = ({}); root.waiting = 0; return }
        root.waiting = root.rows.length
        const done = id => (res, err) => {
            if (ask !== root._ask) return
            root.waiting--
            root.found = Object.assign({}, root.found, { [id]: err ? [] : ProfileStore.filterItems(res.items).slice(0, 20) })
            if (err) root.errors = Object.assign({}, root.errors, { [id]: err })
        }
        CatalogService.fetchCinemeta({ kind: "movie", search: q }, 1, done("movie"))
        CatalogService.fetchCinemeta({ kind: "series", search: q }, 1, done("series"))
        CatalogService.fetchAniList("ANIME", { search: q }, 1, done("anime"))
        CatalogService.fetchMangaDex(q, 1, done("manga"))
        CatalogService.fetchBooks(q, 1, done("book"))
    }

    Field {
        id: entry
        x: Skin.margin; y: Skin.px(40)
        width: Corner.tv ? Skin.px(300) : root.width - 2 * Skin.margin
        size: Corner.tv ? 18 : 26
        icon: "search"
        hint: Translation.tr("A film, a series, a manga, a book")
        onTextChanged: root.query = text
        onAccepted: { wait.stop(); root.ask() }
    }
    Beam { x: entry.x; width: entry.width; anchors { top: entry.bottom; topMargin: Skin.px(6) } visible: root.waiting > 0; running: visible }

    Loader {
        active: Corner.tv
        x: Skin.margin
        anchors { top: entry.bottom; topMargin: Skin.px(22) }
        sourceComponent: Column {
            spacing: Skin.px(6)
            Grid {
                columns: 6
                spacing: Skin.px(6)
                Repeater {
                    model: "abcdefghijklmnopqrstuvwxyz0123456789".split("")
                    Pressable {
                        id: key
                        required property string modelData
                        width: Skin.px(45); height: Skin.px(45)
                        radius: Skin.card
                        label: modelData
                        onActivated: entry.text += key.modelData
                        Rectangle { anchors.fill: parent; radius: key.radius; color: Skin.light(key.lit ? 0.24 : 0.09) }
                        Txt { anchors.centerIn: parent; role: "heading"; size: 18; text: key.label }
                    }
                }
            }
            Row {
                spacing: Skin.px(6)
                Btn { width: Skin.px(147); icon: "space_bar"; Accessible.name: Translation.tr("Space"); onActivated: entry.text += " " }
                Btn { width: Skin.px(147); icon: "backspace"; Accessible.name: Translation.tr("Delete a letter"); onActivated: entry.text = entry.text.slice(0, -1) }
            }
        }
    }

    Scroll {
        id: results
        anchors { fill: parent; topMargin: Corner.tv ? Skin.px(40) : Skin.px(128); leftMargin: Corner.tv ? Skin.px(330) : 0 }
        contentHeight: column.height + Skin.px(60)
        Column {
            id: column
            width: results.width
            topPadding: Skin.px(6)
            spacing: Skin.px(30)
            Say {
                visible: root.nothing
                x: Skin.margin; width: parent.width - 2 * Skin.margin
                title: Object.keys(root.errors).length === root.rows.length ? Translation.tr("No catalogue answered") : Translation.tr("Nothing called %1").arg(root.query)
                detail: Object.keys(root.errors).length === root.rows.length ? root.errors.movie : Translation.tr("Check the spelling, or try the original title.")
            }
            Repeater {
                model: root.rows
                Shelf {
                    required property var modelData
                    page: results
                    title: modelData.name
                    items: root.query.length > 1 ? root.found[modelData.id] ?? [] : []
                    error: root.query.length > 1 ? root.errors[modelData.id] ?? "" : ""
                    onRetry: root.ask()
                }
            }
            Shelf { page: results; wide: true; visible: root.query.length < 2 && items.length > 0; title: Translation.tr("What people are watching"); items: ProfileStore.filterItems(CatalogService.trendingSeries).slice(0, 16) }
            Shelf { page: results; visible: root.query.length < 2 && items.length > 0; title: Translation.tr("Picked for you"); items: ProfileStore.rankForProfile(CatalogService.combinedPool, 20, true) }
        }
    }
}
