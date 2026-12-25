import QtQuick

// A button that is only a sign; its label is said on hover, on focus and to screen readers.
Pressable {
    id: root

    property string icon: ""
    property bool filled: false
    property bool plain: false
    property bool tipBelow: false
    property real size: 44

    implicitWidth: Skin.px(size)
    implicitHeight: Skin.px(size)
    radius: width / 2
    opacity: root.enabled ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.plain && !root.lit ? "transparent" : root.plain ? Skin.light(0.16) : root.lit ? Skin.seatLit : Skin.shade(0.72)
        border.width: root.plain ? 0 : Math.max(1, Skin.px(1))
        border.color: Skin.light(root.lit ? 0.7 : 0.35)
        scale: root.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: Skin.ms(120) } }
    }
    Icon {
        anchors.centerIn: parent
        text: root.icon
        fill: root.filled ? 1 : 0
        size: root.size * 0.5
    }
    Rectangle {
        visible: root.lit && root.label.length > 0
        z: 50
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.tipBelow ? parent.height + Skin.px(8) : -height - Skin.px(8)
        width: tip.implicitWidth + Skin.px(16)
        height: tip.implicitHeight + Skin.px(10)
        radius: Skin.card
        color: Skin.screen
        Txt { id: tip; anchors.centerIn: parent; role: "small"; text: root.label; color: Skin.room }
    }
}
