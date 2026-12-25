import QtQuick
import qs.services
import "../ui"

// A titled row of cards. It is built when the page scrolls near it.
Item {
    id: root

    property string title: ""
    property var items: []
    property bool wide: false
    property bool resumes: false
    property string error: ""
    property bool loading: false
    property Flickable page: null
    property real cardWidth: Skin.px(root.wide ? 272 : 160)
    signal retry()

    property bool near: false
    readonly property bool _near: !root.page || root.y < root.page.contentY + root.page.height * 1.8
    on_NearChanged: if (root._near) root.near = true
    Component.onCompleted: if (root._near) root.near = true

    readonly property real cardHeight: root.cardWidth * (root.wide ? 9 / 16 : 1.5)
    width: parent?.width ?? 0
    visible: root.items.length > 0 || root.loading || root.error.length > 0
    height: head.height + Skin.px(12) + root.cardHeight

    Txt { id: head; x: Skin.margin; role: "heading"; text: root.title }

    Say {
        visible: root.error.length > 0 && root.items.length === 0
        x: Skin.margin
        width: root.width - 2 * Skin.margin
        anchors.top: head.bottom
        anchors.topMargin: Skin.px(16)
        title: Translation.tr("This row did not load")
        detail: root.error
        action: Translation.tr("Load it again")
        onChosen: root.retry()
    }
    Row {
        visible: root.loading && root.items.length === 0 && !root.error
        x: Skin.margin
        anchors.bottom: parent.bottom
        spacing: Skin.px(10)
        Repeater {
            model: Math.ceil(root.width / root.cardWidth)
            Rectangle { width: root.cardWidth; height: root.cardHeight; radius: Skin.card; color: Skin.seat }
        }
    }
    Strip {
        id: strip
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: root.cardHeight
        spacing: Skin.px(10)
        model: root.near ? root.items : []
        delegate: Card {
            required property var modelData
            item: modelData
            wide: root.wide
            resumes: root.resumes
            width: root.cardWidth
            height: root.cardHeight
        }
    }
    HoverHandler { id: over }
    component Edge: IconBtn {
        property int sign: 1
        readonly property bool navStop: false
        activeFocusOnTab: false
        icon: sign > 0 ? "chevron_right" : "chevron_left"
        visible: over.hovered && !Nav.keys && (sign > 0 ? strip.canRight : strip.canLeft)
        anchors.verticalCenter: strip.verticalCenter
        onActivated: strip.page(sign)
        Accessible.name: sign > 0 ? Translation.tr("More to the right") : Translation.tr("Back to the left")
    }
    Edge { sign: -1; anchors { left: parent.left; leftMargin: Skin.px(14) } }
    Edge { anchors { right: parent.right; rightMargin: Skin.px(14) } }
}
