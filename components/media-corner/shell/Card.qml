import QtQuick
import "../ui"
import "../state"
import qs.services

// A title in a row or a grid. Resting on it opens its peek; choosing it opens its page, which grows from here.
Pressable {
    id: root

    required property var item
    property bool wide: false
    property bool named: root.wide
    readonly property bool book: root.item.kind === "book" && !root.item.image
    readonly property string art: root.wide ? (root.item._episode?.image || root.item.banner || root.item.image) : root.item.image
    property bool resumes: false

    implicitWidth: Skin.px(root.wide ? 272 : 160)
    implicitHeight: root.implicitWidth * (root.wide ? 9 / 16 : 1.5)
    radius: Skin.card
    label: root.item.title ?? ""
    onActivated: root.resumes || root.item.kind === "video" ? Launch.start(root.item) : Corner.openTitle(root.item, root)

    Timer {
        interval: Nav.keys ? 900 : 650
        running: root.lit && Corner.motion && root.item.kind !== "video" && root.item.kind !== "book"
        onTriggered: Corner.peek = { item: root.item, card: root }
    }

    Item {
        anchors.fill: parent
        clip: true
        scale: root.lit ? 1.04 : 1
        Behavior on scale { NumberAnimation { duration: Skin.ms(220); easing.type: Easing.OutCubic } }

        Art {
            visible: !root.book
            anchors.fill: parent
            source: root.art
            fallback: root.item.image ?? ""
            title: root.item.title ?? ""
        }
        Loader { active: root.book; anchors.fill: parent; sourceComponent: BookCover { item: root.item } }
        Rectangle {
            visible: root.named
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.6
            gradient: Gradient {
                GradientStop { position: 0; color: Skin.shade(0) }
                GradientStop { position: 1; color: Skin.shade(0.92) }
            }
        }
        Column {
            visible: root.named
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Skin.px(12) }
            spacing: Skin.px(2)
            Txt { width: parent.width; role: "heading"; size: 17; text: root.item.title ?? "" }
            Txt { width: parent.width; visible: text.length > 0; role: "small"; text: root.note; color: Skin.aisle }
        }
        Rectangle {
            visible: (root.item._progressRatio ?? 0) > 0
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Skin.px(4)
            color: Skin.seat
            Rectangle { height: parent.height; width: parent.width * (root.item._progressRatio ?? 0); color: Skin.lamp }
        }
    }

    property string note: {
        const e = root.item._episode
        if (e) return e.season ? Translation.tr("S%1 E%2").arg(e.season).arg(e.episode) : Translation.tr("Episode %1").arg(e.episode)
        return root.item._chapterTitle ?? ""
    }
}
