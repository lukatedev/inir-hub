import QtQuick
import qs.services
import "../ui"
import "../state"

// A card that grows where it is: its trailer starts without sound, with what the title is and what to do with it.
Item {
    id: root

    readonly property var item: Corner.peek?.item ?? null
    readonly property Item card: Corner.peek?.card ?? null
    property var shown: null
    property rect from: Qt.rect(0, 0, 0, 0)
    readonly property real wide: Math.max(root.from.width * 1.3, Skin.px(330))
    readonly property real tall: root.wide * 9 / 16 + words.implicitHeight + Skin.px(32)
    readonly property rect to: Qt.rect(Math.max(Skin.px(12), Math.min(root.width - root.wide - Skin.px(12), root.from.x + (root.from.width - root.wide) / 2)),
                                       Math.max(Skin.px(12), Math.min(root.height - root.tall - Skin.px(12), root.from.y + (root.from.height - root.tall) / 2)), root.wide, root.tall)
    property real p: 0

    onItemChanged: {
        if (!root.item) {
            root.p = 0
            PreviewState.clear()
            return
        }
        const card = Corner.peek.card       // root.card may not have followed yet
        const r = card.mapToItem(root, 0, 0, card.width, card.height)
        root.shown = root.item
        root.from = r
        root.p = 1
        PreviewState.muted = true
        PreviewState.requestPreview(root.item.trailer ?? "", root.item.trailer ? "" : root.item.title + " trailer")
    }
    // Its picture goes on flying as the title's page.
    function cut(): void { root.cutting = true; root.p = 0; root.cutting = false }
    property bool cutting: false
    property alias picture: picture

    Behavior on p { enabled: !root.cutting; NumberAnimation { duration: Skin.ms(340); easing.type: Easing.BezierSpline; easing.bezierCurve: Skin.arrive } }

    // The pointer left both the card and what grew from it.
    Timer {
        interval: 120
        running: root.item !== null && !over.hovered && !(root.card?.lit ?? false)
        onTriggered: Corner.peek = null
    }

    Rectangle {
        id: box
        visible: root.p > 0.01
        opacity: Math.min(1, root.p * 3)
        x: root.from.x + (root.to.x - root.from.x) * root.p
        y: root.from.y + (root.to.y - root.from.y) * root.p
        width: root.from.width + (root.to.width - root.from.width) * root.p
        height: root.from.height + (root.to.height - root.from.height) * root.p
        color: Skin.seat
        radius: Skin.control
        border.width: 1
        border.color: Skin.rule
        clip: true

        HoverHandler { id: over; enabled: root.item !== null }

        Item {
            id: picture
            readonly property string art: root.shown?.banner || (root.shown?.image ?? "")
            width: parent.width
            height: root.p < 1 ? Math.max(width * 9 / 16, parent.height * (1 - root.p)) : width * 9 / 16
            clip: true
            Art { anchors.fill: parent; source: picture.art; fallback: root.shown?.image ?? ""; decodeWidth: root.to.width }
            Loader {
                anchors.fill: parent
                active: root.p === 1 && PreviewState.resolvedUrl.length > 0
                sourceComponent: Trailer { url: PreviewState.resolvedUrl; muted: PreviewState.muted }
            }
            TapHandler { onTapped: Corner.openTitle(root.shown, root.card) }
            IconBtn {
                readonly property bool navStop: false
                visible: PreviewState.resolvedUrl.length > 0 && !Nav.keys
                anchors { right: parent.right; bottom: parent.bottom; margins: Skin.px(10) }
                size: 34
                icon: PreviewState.muted ? "volume_off" : "volume_up"
                Accessible.name: PreviewState.muted ? Translation.tr("Turn the sound on") : Translation.tr("Mute")
                onActivated: PreviewState.muted = !PreviewState.muted
            }
            Beam { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } visible: PreviewState.resolving; running: visible }
        }
        Column {
            id: words
            x: Skin.px(16)
            anchors { top: picture.bottom; topMargin: Skin.px(16) }
            width: root.to.width - Skin.px(32)
            spacing: Skin.px(12)
            opacity: Math.max(0, root.p * 2 - 1)
            Row {
                spacing: Skin.px(8)
                visible: !Nav.keys
                IconBtn { size: 40; icon: "play_arrow"; filled: true; label: Translation.tr("Watch"); tipBelow: true; onActivated: { const it = root.shown; Corner.peek = null; Launch.start(it) } }
                ListBtn { size: 40; item: root.shown; tipBelow: true }
                IconBtn { size: 40; icon: "info"; label: Translation.tr("About it"); tipBelow: true; onActivated: Corner.openTitle(root.shown, root.card) }
            }
            Txt { width: parent.width; role: "heading"; text: root.shown?.title ?? "" }
            Facts { item: root.shown ?? ({}); size: 13 }
            Txt {
                width: parent.width
                role: "small"
                text: (root.shown?.genres ?? []).slice(0, 3).map(g => Genres.say(g)).join(", ")
                color: Skin.aisle
            }
        }
    }
}
