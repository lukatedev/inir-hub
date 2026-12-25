import QtQuick
import qs.services
import "../ui"
import "../state"
import "../logic/StreamsLogic.js" as Streams

// The episodes of a series season by season, or the chapters of a manga, beside its title.
Item {
    id: root

    property var item: ({})
    property var chapters: []
    property var stopped: null
    property bool loading: false
    readonly property bool manga: root.item.kind === "manga"
    readonly property var seasons: root.item.seasons ?? []
    property int season: root.stopped?._episode?.season || (root.seasons[0] ?? 0)
    readonly property var list: root.manga ? root.chapters
        : (root.item.episodesList ?? []).filter(e => root.seasons.length === 0 || e.season === root.season)

    Strip {
        id: tabs
        visible: root.seasons.length > 1
        width: parent.width
        height: visible ? Skin.px(38) : 0
        leftMargin: root.manga ? 0 : Skin.px(8)
        rightMargin: 0
        clip: true
        spacing: Skin.px(6)
        model: root.seasons
        delegate: Choice {
            required property var modelData
            label: Translation.tr("Season %1").arg(modelData)
            on: root.season === modelData
            onActivated: root.season = modelData
        }
    }
    Say {
        anchors { top: tabs.bottom; topMargin: Skin.px(20) }
        width: parent.width
        visible: root.list.length === 0
        busy: root.loading
        title: root.loading ? Translation.tr("Bringing the list") : root.manga ? Translation.tr("No chapters in your reading language") : Translation.tr("No episode list yet")
        detail: root.loading ? "" : root.manga ? Translation.tr("Change the reading language in Settings, under Reading.") : Translation.tr("The catalogue has not published its episodes.")
    }
    ListView {
        id: view
        anchors { left: parent.left; right: parent.right; top: tabs.bottom; topMargin: tabs.visible ? Skin.px(14) : 0; bottom: parent.bottom }
        clip: true
        keyNavigationEnabled: false
        boundsBehavior: Flickable.StopAtBounds
        spacing: Skin.px(4)
        cacheBuffer: Skin.px(300)
        model: root.list

        function glideTo(item: Item): void {
            const y = item.mapToItem(view.contentItem, 0, 0).y
            slide.stop()
            slide.to = Math.max(view.originY, Math.min(Math.max(view.originY, view.originY + view.contentHeight - view.height), y - view.height / 2 + item.height / 2))
            slide.start()
        }
        NumberAnimation { id: slide; target: view; property: "contentY"; duration: Skin.ms(280); easing.type: Easing.OutCubic }

        delegate: Pressable {
            id: row
            required property var modelData
            readonly property string key: root.manga ? "" : Streams.watchKey(root.item, row.modelData)
            readonly property var mark: root.manga ? null : (ProfileStore.activeProfile?.watchProgress ?? {})[row.key]
            readonly property real ratio: mark?.duration > 0 ? mark.position / mark.duration : 0
            readonly property bool here: root.manga && root.stopped?._chapterId === row.modelData.id
            readonly property bool coming: Boolean(row.modelData.released) && Date.parse(row.modelData.released) > Date.now()

            width: view.width
            height: root.manga ? Skin.px(52) : Skin.px(92)
            ringGap: -2
            radius: Skin.card
            enabled: !row.coming
            label: root.manga ? Translation.tr("Chapter %1").arg(row.modelData.chapter) : row.modelData.title || Translation.tr("Episode %1").arg(row.modelData.episode)
            onActivated: root.manga ? Launch.read(root.item, row.modelData.id) : PlayerState.beginWatch(root.item, row.modelData)

            Rectangle { anchors.fill: parent; radius: row.radius; color: Skin.light(row.lit ? 0.12 : 0) }
            Item {
                id: thumb
                visible: !root.manga
                x: Skin.px(8)
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? Skin.px(135) : 0
                height: Skin.px(76)
                clip: true
                opacity: row.coming ? 0.5 : 1
                Art { anchors.fill: parent; source: row.modelData.image ?? ""; fallback: root.item.banner ?? "" }
                Rectangle {
                    visible: row.ratio > 0
                    anchors { left: parent.left; bottom: parent.bottom }
                    height: Skin.px(4)
                    width: parent.width * (row.ratio >= 0.92 ? 1 : row.ratio)
                    color: Skin.lamp
                }
                Icon { visible: row.lit; anchors.centerIn: parent; text: "play_circle"; fill: 1; size: 36 }
            }
            Column {
                anchors { left: thumb.right; leftMargin: Skin.px(14); right: parent.right; rightMargin: Skin.px(12); verticalCenter: parent.verticalCenter }
                spacing: Skin.px(3)
                Row {
                    width: parent.width
                    spacing: Skin.px(10)
                    Txt { id: number; visible: !root.manga; role: "heading"; size: 17; text: row.modelData.episode ?? ""; color: Skin.aisle }
                    Txt { width: parent.width - (number.visible ? number.width + parent.spacing : 0); role: "label"; size: 15; text: root.manga && row.modelData.title ? row.label + ": " + row.modelData.title : row.label }
                }
                Txt {
                    width: parent.width
                    visible: text.length > 0
                    role: "small"
                    color: Skin.aisle
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    text: row.coming ? Translation.tr("Comes out on %1").arg(new Date(row.modelData.released).toLocaleDateString(Qt.locale(), Locale.ShortFormat))
                        : row.ratio >= 0.92 ? Translation.tr("Seen") : row.here ? Translation.tr("You left it here") : row.modelData.overview ?? ""
                }
            }
        }
    }
}
