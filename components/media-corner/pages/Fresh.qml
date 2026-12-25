import QtQuick
import qs.services
import "../ui"
import "../shell"
import "../state"

// The ten films and series of the moment, told one by one, and what has just come out.
Scroll {
    id: root

    property string kind: "movie"
    readonly property var chart: ProfileStore.filterItems(root.kind === "movie" ? CatalogService.trendingMovies : root.kind === "series" ? CatalogService.trendingSeries : CatalogService.trendingAnime).slice(0, 10)
    property var films: []
    property var series: []
    property string error: ""

    function load(): void {
        root.error = ""
        const year = String(new Date().getFullYear())
        const latest = list => list.filter(i => i.released && Date.parse(i.released) <= Date.now()).sort((a, b) => Date.parse(b.released) - Date.parse(a.released))
        CatalogService.fetchCinemeta({ kind: "movie", catalog: "year", genre: year }, 1, (res, err) => { if (err) root.error = err; else root.films = latest(ProfileStore.filterItems(res.items)) })
        CatalogService.fetchCinemeta({ kind: "series", catalog: "year", genre: year }, 1, (res, err) => { if (!err) root.series = latest(ProfileStore.filterItems(res.items)) })
    }

    contentHeight: column.height + Skin.px(80)
    Component.onCompleted: { CatalogService.loadHome(); root.load() }

    Glow { width: root.width; height: root.height; source: root.chart[0]?.banner ?? "" }

    Column {
        id: column
        width: root.width
        topPadding: Skin.px(44)
        spacing: Skin.px(34)

        Item {
            width: parent.width
            height: head.height
            Txt { id: head; x: Skin.margin; role: "display"; text: Translation.tr("Top 10 now") }
            Row {
                anchors { right: parent.right; rightMargin: Skin.margin; bottom: parent.bottom; bottomMargin: Skin.px(8) }
                spacing: Skin.px(6)
                Repeater {
                    model: [{ id: "movie", name: Translation.tr("Films") }, { id: "series", name: Translation.tr("Series") }, { id: "anime", name: Translation.tr("Anime") }]
                    Choice { required property var modelData; label: modelData.name; on: root.kind === modelData.id; onActivated: root.kind = modelData.id }
                }
            }
        }
        Say {
            visible: root.chart.length === 0
            x: Skin.margin; width: parent.width - 2 * Skin.margin
            busy: Object.keys(CatalogService.errors).length === 0
            title: busy ? Translation.tr("Counting the ten") : Translation.tr("The catalogue did not answer")
            action: busy ? "" : Translation.tr("Ask again")
            onChosen: CatalogService.loadHome()
        }

        // The first is told in full; the other nine follow in two columns.
        Pressable {
            id: one
            readonly property var item: root.chart[0] ?? null
            visible: item !== null
            x: Skin.margin
            width: parent.width - 2 * Skin.margin
            height: Skin.px(320)
            radius: Skin.card
            label: item?.title ?? ""
            onActivated: Corner.openTitle(one.item, big)
            Numeral { id: first; value: 1; tall: Skin.px(250); anchors.verticalCenter: parent.verticalCenter }
            Item {
                id: big
                anchors { left: first.right; leftMargin: -Skin.px(18) }
                height: parent.height
                width: height * 16 / 9
                clip: true
                Art { anchors.fill: parent; source: one.item?.banner ?? ""; fallback: one.item?.image ?? ""; scale: one.lit ? 1.03 : 1; Behavior on scale { NumberAnimation { duration: Skin.ms(500); easing.type: Easing.OutCubic } } }
            }
            Column {
                anchors { left: big.right; leftMargin: Skin.px(28); right: parent.right; rightMargin: Skin.px(20); verticalCenter: parent.verticalCenter }
                spacing: Skin.px(12)
                Txt { width: parent.width; role: "title"; text: one.label; wrapMode: Text.Wrap; maximumLineCount: 3 }
                Facts { item: one.item ?? ({}) }
                Txt { width: parent.width; text: one.item?.description ?? ""; color: Skin.aisle; wrapMode: Text.Wrap; maximumLineCount: 6 }
            }
        }
        Grid {
            id: rest
            x: Skin.margin
            columns: 3
            columnSpacing: Skin.px(20)
            rowSpacing: Skin.px(20)
            Repeater {
                model: root.chart.slice(1)
                Pressable {
                    id: row
                    required property var modelData
                    required property int index
                    width: (column.width - 2 * Skin.margin - 2 * rest.columnSpacing) / 3
                    height: Skin.px(132)
                    radius: Skin.card
                    label: modelData.title
                    onActivated: Corner.openTitle(row.modelData, poster)
                    Rectangle { anchors.fill: parent; radius: row.radius; color: Skin.light(row.lit ? 0.09 : 0) }
                    Item {
                        id: place
                        width: Skin.px(84); height: parent.height
                        Numeral { anchors { right: parent.right; rightMargin: -Skin.px(10); verticalCenter: parent.verticalCenter } value: row.index + 2; tall: Skin.px(112) }
                    }
                    Art { id: poster; anchors { left: place.right; verticalCenter: parent.verticalCenter } width: Skin.px(80); height: Skin.px(120); source: row.modelData.image }
                    Column {
                        anchors { left: poster.right; leftMargin: Skin.px(16); right: parent.right; rightMargin: Skin.px(8); verticalCenter: parent.verticalCenter }
                        spacing: Skin.px(8)
                        Txt { width: parent.width; role: "heading"; text: row.label; wrapMode: Text.Wrap; maximumLineCount: 2 }
                        Facts { item: row.modelData; size: 13 }
                        Txt { width: parent.width; role: "small"; text: (row.modelData.genres ?? []).slice(0, 2).map(g => Genres.say(g)).join(", "); color: Skin.aisle }
                    }
                }
            }
        }
        Shelf { page: root; title: Translation.tr("Films just out"); items: root.films; loading: true; error: root.error; onRetry: root.load() }
        Shelf { page: root; title: Translation.tr("Series that start this year"); items: root.series }
    }
}
