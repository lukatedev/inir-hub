import QtQuick
import "../ui"

// Books come without a cover: theirs is lettered here, as a cloth-bound edition.
Rectangle {
    id: root

    required property var item
    readonly property real unit: root.width / 160

    color: Skin.paper
    Rectangle { x: 8 * root.unit; width: Math.max(1, root.unit); height: parent.height; color: Qt.alpha(Skin.paperInk, 0.3) }
    Txt {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 * root.unit }
        role: "title"
        size: Math.max(17, Math.min(28, 210 / Math.max(6, String(root.item.title).length / 2))) * root.unit / Skin.px(1)
        text: root.item.title ?? ""
        color: Skin.paperInk
        wrapMode: Text.Wrap
        maximumLineCount: 5
    }
    Txt {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18 * root.unit }
        role: "small"
        size: 13 * root.unit / Skin.px(1)
        text: root.item.authors?.[0] ?? ""
        color: Skin.paperInk
        wrapMode: Text.Wrap
        maximumLineCount: 2
    }
}
