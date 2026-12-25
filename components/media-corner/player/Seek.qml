import QtQuick
import "../ui"
import "../state"
import "../logic/StreamsLogic.js" as Streams
import qs.services

// Where the film is, and the way to anywhere else in it.
Pressable {
    id: root

    signal asked(real seconds)
    readonly property real at: PlayerState.duration > 0 ? Math.min(1, PlayerState.position / PlayerState.duration) : 0
    readonly property real thick: Skin.px(root.lit || drag.active ? 8 : 4)

    height: Skin.px(26)
    ring: false
    label: Translation.tr("Position in the film")
    Accessible.role: Accessible.Slider
    enabled: PlayerState.duration > 0
    Keys.onLeftPressed: root.asked(PlayerState.position - 10)
    Keys.onRightPressed: root.asked(PlayerState.position + 10)

    Rectangle { anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter } height: root.thick; radius: height / 2; color: Skin.light(0.28) }
    Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } width: parent.width * root.at; height: root.thick; radius: height / 2; color: Skin.lamp }
    Rectangle { visible: root.lit; x: parent.width * root.at - width / 2; anchors.verticalCenter: parent.verticalCenter; width: Skin.px(18); height: width; radius: width / 2; color: Skin.screen }
    HoverHandler { id: over }
    Txt {
        visible: over.hovered && !Nav.keys
        x: Math.max(0, Math.min(parent.width - width, over.point.position.x - width / 2))
        anchors { bottom: parent.top; bottomMargin: Skin.px(2) }
        role: "label"
        text: Streams.formatClock(over.point.position.x / root.width * PlayerState.duration)
    }
    DragHandler {
        id: drag
        target: null
        onActiveChanged: if (!active) root.asked(Math.max(0, Math.min(1, centroid.position.x / root.width)) * PlayerState.duration)
    }
    TapHandler { onTapped: point => root.asked(point.position.x / root.width * PlayerState.duration) }
}
