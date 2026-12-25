import QtQuick
import "../ui"

// The ten most watched, each poster leaning on its number.
Item {
    id: root

    property string title: ""
    property var items: []
    property Flickable page: null
    readonly property real tall: Skin.px(228)

    width: parent?.width ?? 0
    visible: root.items.length > 0
    height: head.height + Skin.px(12) + root.tall

    Txt { id: head; x: Skin.margin; role: "heading"; text: root.title }
    Strip {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: root.tall
        spacing: Skin.px(14)
        model: root.items.slice(0, 10)
        delegate: Item {
            id: place
            required property var modelData
            required property int index
            width: number.implicitWidth + poster.width - Skin.px(26)
            height: root.tall
            Numeral { id: number; value: place.index + 1; tall: root.tall * 0.94; anchors.bottom: parent.bottom }
            Card { id: poster; anchors.right: parent.right; item: place.modelData; width: root.tall / 1.5; height: root.tall }
        }
    }
}
