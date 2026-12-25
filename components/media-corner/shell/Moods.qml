import QtQuick
import qs.services
import "../ui"
import "../state"

// Ways in by genre, each on a picture of its own, starting with the one for people who cannot decide.
Item {
    id: root

    property var pool: []
    property Flickable page: null
    readonly property var tiles: {
        const used = {}
        const out = []
        const names = ProfileStore.favoriteGenres.concat(["Action", "Comedy", "Sci-Fi", "Horror", "Drama", "Animation", "Crime", "Fantasy", "Romance", "Thriller"])
        for (let i = 0; i < names.length && out.length < 9; i++) {
            const name = names[i]
            if (Genres.screen.indexOf(name) < 0 || out.some(t => t.name === name)) continue
            const item = root.pool.find(p => p.kind === "movie" && p.banner !== p.image && !used[p.id] && (p.genres ?? []).indexOf(name) >= 0)
            if (!item) continue
            used[item.id] = true
            out.push({ name: name, art: item.banner })
        }
        return out
    }

    width: parent?.width ?? 0
    visible: root.tiles.length > 2
    height: head.height + Skin.px(12) + Skin.px(118)

    Txt { id: head; x: Skin.margin; role: "heading"; text: Translation.tr("What are you in the mood for?") }
    Strip {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Skin.px(118)
        spacing: Skin.px(10)
        model: [{ name: "", art: "" }].concat(root.tiles)
        delegate: Pressable {
            id: tile
            required property var modelData
            readonly property bool dice: modelData.name === ""
            label: tile.dice ? Translation.tr("Surprise me") : Genres.say(modelData.name)
            radius: Skin.card
            width: Skin.px(210)
            height: Skin.px(118)
            onActivated: tile.dice ? Corner.go("surprise") : Corner.browse("movie", modelData.name)
            Item {
                anchors.fill: parent
                clip: true
                Rectangle { anchors.fill: parent; color: tile.dice ? Skin.lamp : Skin.seat }
                Art { visible: !tile.dice; anchors.fill: parent; source: tile.modelData.art; plate: false; scale: tile.lit ? 1.07 : 1; Behavior on scale { NumberAnimation { duration: Skin.ms(500); easing.type: Easing.OutCubic } } }
                Rectangle { visible: !tile.dice; anchors.fill: parent; color: Skin.shade(tile.lit ? 0.4 : 0.56) }
                Icon {
                    visible: tile.dice
                    anchors { right: parent.right; top: parent.top; margins: Skin.px(12) }
                    text: "casino"; size: 30; fill: 1; color: Skin.room
                    rotation: tile.lit ? 90 : 0
                    Behavior on rotation { NumberAnimation { duration: Skin.ms(420); easing.type: Easing.OutBack } }
                }
                Txt {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Skin.px(12) }
                    role: "title"; size: 27
                    text: tile.label
                    color: tile.dice ? Skin.room : Skin.screen
                }
            }
        }
    }
}
