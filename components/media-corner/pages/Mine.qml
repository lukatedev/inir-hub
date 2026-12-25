import QtQuick
import qs.services
import "../ui"
import "../shell"
import "../state"
import "../logic/stats.js" as Stats

// What belongs to the person: what they are in the middle of, their list, and what their evenings add up to.
Scroll {
    id: root

    readonly property var me: ProfileStore.activeProfile
    readonly property var sum: Stats.summary(root.me?.watchLog, root.me?.watchProgress, new Date())
    readonly property var history: (root.me?.history ?? []).map(h => h.item).filter(i => i && i.title)
    readonly property var pictured: root.history.concat(ProfileStore.watchlistItems).find(i => i.banner)
    readonly property bool blank: root.history.length === 0 && ProfileStore.watchlistItems.length === 0
    property string only: ""
    readonly property var list: ProfileStore.watchlistItems.filter(i => !root.only || i.kind === root.only)
    readonly property int columns: Math.max(4, Math.floor((root.width - 2 * Skin.margin + Skin.px(12)) / Skin.px(148)))
    readonly property real cell: (root.width - 2 * Skin.margin - (root.columns - 1) * Skin.px(12)) / root.columns

    function span(seconds: real): string {
        const min = Math.round(seconds / 60)
        return min < 60 ? Translation.tr("%1 min").arg(min) : Translation.tr("%1 h %2 min").arg(Math.floor(min / 60)).arg(min % 60)
    }

    contentHeight: column.height + Skin.px(80)
    Component.onCompleted: { CatalogService.ensureCustomLoaded(); CatalogService.loadHome() }

    Glow { width: root.width; height: root.height * 0.8; source: root.pictured?.banner ?? "" }

    Column {
        id: column
        width: root.width
        topPadding: Skin.px(44)
        spacing: Skin.px(38)

        Txt { x: Skin.margin; role: "display"; text: Translation.tr("My corner") }

        Column {
            visible: root.blank
            x: Skin.margin
            width: parent.width - 2 * Skin.margin
            Say {
                width: parent.width
                title: Translation.tr("Nothing here yet")
                detail: Translation.tr("Add titles to your list with the plus sign. What you watch and read here shows up with the hours it took.")
                action: Translation.tr("Find something to watch")
                onChosen: Corner.go("home")
            }
        }

        // The numbers, only once there is something to count.
        Row {
            visible: root.sum.seconds > 0
            x: Skin.margin
            width: parent.width - 2 * Skin.margin
            spacing: Skin.px(56)
            Column {
                spacing: Skin.px(6)
                Txt { role: "display"; size: 104; text: root.sum.seconds < 3600 ? Math.round(root.sum.seconds / 60) : (root.sum.seconds / 3600).toLocaleString(Qt.locale(), "f", 1) }
                Txt { role: "label"; size: 15; text: root.sum.seconds < 3600 ? Translation.tr("minutes watched here") : Translation.tr("hours watched here"); color: Skin.aisle }
            }
            Column {
                spacing: Skin.px(10)
                Row {
                    id: bars
                    readonly property real most: Math.max(1, ...root.sum.week.map(d => d.seconds))
                    spacing: Skin.px(8)
                    Repeater {
                        model: root.sum.week
                        Column {
                            id: bar
                            required property var modelData
                            required property int index
                            spacing: Skin.px(6)
                            Item {
                                width: Skin.px(34); height: Skin.px(88)
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: Math.max(Skin.px(3), parent.height * bar.modelData.seconds / bars.most)
                                    color: bar.index === 6 ? Skin.lamp : bar.modelData.seconds > 0 ? Skin.screen : Skin.rule
                                }
                            }
                            Txt { anchors.horizontalCenter: parent.horizontalCenter; role: "small"; text: bar.modelData.date.toLocaleDateString(Translation.locale, "ddd"); color: bar.index === 6 ? Skin.screen : Skin.aisle }
                        }
                    }
                }
                Txt { role: "label"; text: Translation.tr("%1 in the last seven days").arg(root.span(root.sum.week.reduce((n, d) => n + d.seconds, 0))); color: Skin.aisle }
            }
            Column {
                visible: root.sum.genres.length > 0
                spacing: Skin.px(8)
                Repeater {
                    model: root.sum.genres.slice(0, 4)
                    Row {
                        required property var modelData
                        required property int index
                        spacing: Skin.px(12)
                        Txt { role: "title"; size: [34, 26, 21, 17][parent.index]; text: Genres.say(parent.modelData.name); color: parent.index ? Skin.aisle : Skin.screen }
                        Txt { anchors.baseline: parent.children[0].baseline; role: "small"; text: root.span(parent.modelData.seconds); color: Skin.aisle }
                    }
                }
            }
            Column {
                spacing: Skin.px(4)
                Txt { role: "title"; text: root.sum.streak }
                Txt { role: "label"; text: root.sum.streak === 1 ? Translation.tr("day in a row") : Translation.tr("days in a row"); color: Skin.aisle }
                Txt { visible: root.sum.best > root.sum.streak; role: "small"; text: Translation.tr("best: %1").arg(root.sum.best); color: Skin.aisle }
                Item { width: 1; height: Skin.px(6) }
                Txt { role: "title"; text: root.sum.finished }
                Txt { role: "label"; text: Translation.tr("finished"); color: Skin.aisle }
            }
        }

        Shelf { page: root; wide: true; resumes: true; title: Translation.tr("Keep watching"); items: ProfileStore.continueWatching }
        Shelf { page: root; resumes: true; title: Translation.tr("Keep reading"); items: ProfileStore.continueReading }

        Column {
            visible: ProfileStore.watchlistItems.length > 0
            x: Skin.margin
            width: parent.width - 2 * Skin.margin
            spacing: Skin.px(16)
            Item {
                width: parent.width
                height: Skin.px(38)
                Txt { anchors.verticalCenter: parent.verticalCenter; role: "heading"; text: Translation.tr("My list") }
                Row {
                    anchors.right: parent.right
                    spacing: Skin.px(6)
                    Repeater {
                        model: [["", Translation.tr("All")], ["movie", Translation.tr("Films")], ["series", Translation.tr("Series")], ["anime", Translation.tr("Anime")], ["manga", Translation.tr("Manga")], ["book", Translation.tr("Books")]]
                            .filter(k => !k[0] || ProfileStore.watchlistItems.some(i => i.kind === k[0]))
                        Choice { required property var modelData; label: modelData[1]; on: root.only === modelData[0]; onActivated: root.only = modelData[0] }
                    }
                }
            }
            Grid {
                columns: root.columns
                spacing: Skin.px(12)
                Repeater {
                    model: root.list
                    Card { required property var modelData; item: modelData; width: root.cell; height: root.cell * 1.5 }
                }
            }
        }
        Shelf { page: root; title: Translation.tr("From your folders and feeds"); items: CatalogService.customSourceItems; error: CatalogService.customError; onRetry: CatalogService.refreshCustomSources() }
        Shelf { page: root; title: Translation.tr("What you have been on"); items: root.history.slice(0, 40) }
    }
}
