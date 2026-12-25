import QtQuick
import "../ui"

// Year, length, score and genres of a title, in one line.
Row {
    id: root

    property var item: ({})
    property int genres: 0
    property real size: 14

    spacing: Skin.px(14)

    Repeater {
        model: Genres.facts(root.item).concat((root.item.genres ?? []).slice(0, root.genres).map(g => Genres.say(g)))
        Txt {
            required property string modelData
            required property int index
            role: "label"
            size: root.size
            text: modelData
            color: index === 0 ? Skin.screen : Skin.aisle
        }
    }
}
