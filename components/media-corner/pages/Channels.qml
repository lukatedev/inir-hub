import QtQuick
import qs.services
import "../ui"
import "../shell"
import "../state"

// The channels the person follows on YouTube, Twitch and Kick: who is live now, and the latest videos.
Scroll {
    id: root

    property string platform: "youtube"
    readonly property var channels: ProfileStore.activeProfile?.channels ?? []
    readonly property var live: CatalogService.platformItems.filter(i => i.isLive)
    readonly property var videos: CatalogService.platformItems.filter(i => !i.isLive && i.image)
    readonly property var names: ({ youtube: "YouTube", twitch: "Twitch", kick: "Kick" })

    function add(): void {
        const text = entry.text.trim()
        if (!text) return
        // A whole address works as well as a name: what counts is its last part.
        const last = text.replace(/[?#].*$/, "").replace(/\/+$/, "").split("/").pop().replace(/^@/, "")
        const id = /^UC[\w-]{22}$/.test(last) ? last : ""
        ProfileStore.addChannel(root.platform, id ? "" : last, id, "")
        entry.text = ""
        CatalogService.refreshPlatforms()
    }

    contentHeight: column.height + Skin.px(80)
    Component.onCompleted: CatalogService.ensurePlatformsLoaded()

    Glow { width: root.width; height: root.height * 0.7; source: (root.live[0] ?? root.videos[0])?.image ?? "" }

    Column {
        id: column
        width: root.width
        topPadding: Skin.px(44)
        spacing: Skin.px(34)

        Item {
            width: parent.width; height: head.height
            Txt { id: head; x: Skin.margin; role: "display"; text: Translation.tr("Channels") }
            Btn {
                visible: root.channels.length > 0
                anchors { right: parent.right; rightMargin: Skin.margin; bottom: parent.bottom; bottomMargin: Skin.px(6) }
                icon: "refresh"; enabled: !CatalogService.platformsLoading
                label: CatalogService.platformsLoading ? Translation.tr("Looking") : Translation.tr("Look again")
                onActivated: CatalogService.refreshPlatforms()
            }
        }

        // Who is on air gets the big picture.
        Grid {
            id: air
            visible: root.live.length > 0
            x: Skin.margin
            columns: 2
            spacing: Skin.px(14)
            Repeater {
                model: root.live
                Pressable {
                    id: stream
                    required property var modelData
                    width: (column.width - 2 * Skin.margin - air.spacing) / 2
                    height: width * 9 / 16
                    radius: Skin.card
                    label: modelData.title
                    onActivated: Launch.start(stream.modelData)
                    Art { anchors.fill: parent; source: stream.modelData.image; title: stream.label }
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.45; color: Skin.shade(0) }
                            GradientStop { position: 1; color: Skin.shade(0.94) }
                        }
                    }
                    Column {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Skin.px(18) }
                        spacing: Skin.px(6)
                        Txt { width: parent.width; role: "title"; size: 27; text: stream.label; wrapMode: Text.Wrap; maximumLineCount: 2 }
                        Txt { role: "label"; color: Skin.lamp; text: stream.modelData.viewers > 0 ? Translation.tr("Live, %1 watching").arg(Number(stream.modelData.viewers).toLocaleString(Qt.locale(), "f", 0)) : Translation.tr("Live") }
                    }
                }
            }
        }
        Txt { visible: CatalogService.platformsError.length > 0; x: Skin.margin; width: parent.width - 2 * Skin.margin; text: CatalogService.platformsError; color: Skin.exit; wrapMode: Text.Wrap }
        Shelf { page: root; wide: true; title: Translation.tr("Latest videos"); items: root.videos; loading: CatalogService.platformsLoading }

        Row {
            x: Skin.margin
            width: parent.width - 2 * Skin.margin
            spacing: Skin.px(48)
            Column {
                width: Skin.px(420)
                spacing: Skin.px(14)
                Txt { role: "heading"; text: root.channels.length ? Translation.tr("Follow another channel") : Translation.tr("Follow your first channel") }
                Row {
                    spacing: Skin.px(6)
                    Repeater {
                        model: ["youtube", "twitch", "kick"]
                        Choice { required property string modelData; label: root.names[modelData]; on: root.platform === modelData; onActivated: root.platform = modelData }
                    }
                }
                Field { id: entry; width: parent.width; label: Translation.tr("Channel name or address"); hint: ({ youtube: "@channel", twitch: "twitch.tv/name", kick: "kick.com/name" })[root.platform]; onAccepted: root.add() }
                Btn { icon: "add"; label: Translation.tr("Follow"); enabled: entry.text.trim().length > 0; onActivated: root.add() }
                Txt {
                    width: parent.width
                    role: "small"; color: Skin.aisle; wrapMode: Text.Wrap
                    text: root.platform === "youtube" ? Translation.tr("YouTube names need your own free key, in Settings under Keys. A channel id (UC...) works without one.")
                        : root.platform === "twitch" ? Translation.tr("To know who is live, add your own key in Settings under Keys. The channel opens without it.")
                        : Translation.tr("Kick does not say who is live: the channel opens, and plays if it is.")
                }
            }
            Column {
                visible: root.channels.length > 0
                width: parent.width - Skin.px(468)
                spacing: Skin.px(4)
                Txt { role: "heading"; text: Translation.tr("You follow"); bottomPadding: Skin.px(8) }
                Repeater {
                    model: root.channels
                    Item {
                        id: row
                        required property var modelData
                        width: parent.width; height: Skin.px(48)
                        Txt { width: parent.width * 0.5; anchors.verticalCenter: parent.verticalCenter; role: "label"; size: 15; text: row.modelData.name }
                        Txt { x: parent.width * 0.52; anchors.verticalCenter: parent.verticalCenter; role: "small"; color: Skin.aisle; text: root.names[row.modelData.platform] ?? "" }
                        IconBtn { anchors { right: parent.right; verticalCenter: parent.verticalCenter } size: 38; plain: true; icon: "close"; label: Translation.tr("Stop following"); onActivated: gone.restart() }
                        Timer { id: gone; interval: 0; onTriggered: { ProfileStore.removeChannel(row.modelData.id); CatalogService.refreshPlatforms() } }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Skin.rule }
                    }
                }
            }
        }
    }
}
