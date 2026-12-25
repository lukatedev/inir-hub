import QtQuick
import qs.services
import "../ui"
import "../state"
import "../shell"
import "../logic/week.js" as Weeks

// The week, day by day: episodes of what is in My list, and the anime most people wait for.
Scroll {
    id: root

    property int offset: 0
    property bool mineOnly: false
    readonly property date start: Weeks.monday(new Date(), root.offset)
    readonly property date end: Weeks.monday(new Date(), root.offset + 1)
    readonly property string today: new Date().toDateString()
    property var airing: []
    property var followed: []
    property bool loading: false
    property string error: ""
    property int _ask: 0
    readonly property var saved: {
        const seen = {}
        return ProfileStore.watchlistItems.concat(ProfileStore.continueWatching).filter(i => {
            const k = Launch.key(i)
            if (seen[k] || (i.kind !== "series" && i.kind !== "anime")) return false
            seen[k] = true
            return true
        })
    }
    readonly property var days: {
        const mine = {}
        root.saved.forEach(i => mine[Launch.key(i)] = true)
        const anime = root.airing.map(a => Object.assign({ mine: Boolean(mine[Launch.key(a.item)]) }, a)).filter(a => a.mine || (!root.mineOnly && a.popularity > 12000))
        return Weeks.group(root.followed.concat(anime), root.start)
    }
    readonly property int count: root.days.reduce((n, d) => n + d.items.length, 0)

    function load(): void {
        const ask = ++root._ask
        root.loading = true
        root.error = ""
        root.airing = []
        root.followed = []
        // AniList gives fifty at a time, so the week is asked for day by day.
        let waiting = 7
        for (let d = 0; d < 7; d++) {
            const from = root.start.getTime() / 1000 + d * 86400
            CatalogService.fetchAiring(from, from + 86400, (list, err) => {
                if (ask !== root._ask) return
                waiting--
                if (err) root.error = err
                else root.airing = root.airing.concat(list)
                root.loading = waiting > 0
            })
        }
        root.saved.filter(i => i.kind === "series").slice(0, 20).forEach(show => {
            CatalogService.fetchCinemetaDetail("series", String(show.id), (full, err) => {
                if (ask !== root._ask || err || !full) return
                root.followed = root.followed.concat(Weeks.episodesBetween(full.episodesList, root.start, root.end)
                    .map(e => Object.assign({ mine: true, item: full }, e)))
            })
        })
    }

    contentHeight: Math.max(height, board.y + board.height + Skin.px(60))
    onOffsetChanged: root.load()
    Component.onCompleted: root.load()

    Txt { id: head; x: Skin.margin; y: Skin.px(44); role: "display"; text: Translation.tr("Calendar") }
    Row {
        anchors { right: parent.right; rightMargin: Skin.margin; bottom: head.bottom; bottomMargin: Skin.px(6) }
        spacing: Skin.px(6)
        Choice { label: Translation.tr("Only mine"); on: root.mineOnly; onActivated: root.mineOnly = !root.mineOnly }
        Item { width: Skin.px(14); height: 1 }
        IconBtn { size: 38; icon: "chevron_left"; tipBelow: true; label: Translation.tr("The week before"); onActivated: root.offset-- }
        Choice {
            label: root.offset === 0 ? Translation.tr("This week") : root.start.toLocaleDateString(Translation.locale, "d MMM") + " / " + new Date(root.end.getTime() - 86400000).toLocaleDateString(Translation.locale, "d MMM")
            on: root.offset === 0
            onActivated: root.offset = 0
        }
        IconBtn { size: 38; icon: "chevron_right"; tipBelow: true; label: Translation.tr("The week after"); onActivated: root.offset++ }
    }
    Beam { id: beam; x: Skin.margin; anchors { top: head.bottom; topMargin: Skin.px(20) } width: root.width - 2 * Skin.margin; visible: root.loading; running: visible }

    Say {
        x: Skin.margin
        anchors { top: beam.bottom; topMargin: Skin.px(30) }
        width: parent.width - 2 * Skin.margin
        visible: !root.loading && root.count === 0
        title: root.error ? Translation.tr("The calendar did not load") : root.mineOnly ? Translation.tr("Nothing of yours this week") : Translation.tr("Nothing announced for this week")
        detail: root.error || Translation.tr("Add series and anime to your list and their episodes appear on their day.")
        action: root.error ? Translation.tr("Ask again") : ""
        onChosen: root.load()
    }

    Row {
        id: board
        x: Skin.margin
        anchors { top: beam.bottom; topMargin: Skin.px(18) }
        spacing: Skin.px(10)
        visible: root.count > 0
        Repeater {
            model: root.days
            Column {
                id: day
                required property var modelData
                readonly property bool today: modelData.date.toDateString() === root.today
                width: (root.width - 2 * Skin.margin - 6 * board.spacing) / 7
                spacing: Skin.px(10)
                Rectangle { width: parent.width; height: Skin.px(3); color: day.today ? Skin.lamp : Skin.rule }
                Column {
                    width: parent.width
                    Txt { role: "label"; text: day.today ? Translation.tr("Today") : day.modelData.date.toLocaleDateString(Translation.locale, "dddd"); color: day.today ? Skin.screen : Skin.aisle; font.capitalization: Font.Capitalize }
                    Txt { role: "title"; text: day.modelData.date.getDate(); color: day.today ? Skin.screen : Skin.aisle }
                }
                Repeater {
                    model: day.modelData.items.slice(0, 12)
                    Pressable {
                        id: slot
                        required property var modelData
                        width: day.width
                        readonly property bool pictured: modelData.mine || day.today
                        height: Skin.px(pictured ? 150 : 64)
                        radius: Skin.card
                        label: modelData.item.title
                        onActivated: Corner.openTitle(slot.modelData.item, slot)
                        Item {
                            anchors.fill: parent
                            clip: true
                            // Today and what is followed get their picture; the rest is a line.
                            Rectangle { anchors.fill: parent; color: slot.lit ? Skin.seatLit : Skin.seat }
                            Art { visible: slot.pictured; anchors.fill: parent; source: slot.pictured ? (slot.modelData.thumb || slot.modelData.item.image) : "" }
                            Rectangle {
                                visible: slot.pictured
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0.2; color: Skin.shade(0.1) }
                                    GradientStop { position: 1; color: Skin.shade(0.95) }
                                }
                            }
                            Column {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Skin.px(9) }
                                spacing: Skin.px(2)
                                Txt { width: parent.width; role: "label"; size: 13; text: slot.label; wrapMode: slot.pictured ? Text.Wrap : Text.NoWrap; maximumLineCount: 2 }
                                Txt {
                                    width: parent.width
                                    role: "small"
                                    color: Skin.aisle
                                    text: new Date(slot.modelData.at * 1000).toLocaleTimeString(Qt.locale(), Locale.ShortFormat) + "  "
                                        + (slot.modelData.season ? Translation.tr("S%1 E%2").arg(slot.modelData.season).arg(slot.modelData.episode) : Translation.tr("Ep. %1").arg(slot.modelData.episode))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
