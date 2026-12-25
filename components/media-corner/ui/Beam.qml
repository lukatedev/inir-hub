import QtQuick

// Loading: light crossing a hairline, for as long as something is on its way.
Item {
    id: root

    property bool running: false
    implicitHeight: Skin.px(3)
    clip: true

    Rectangle { anchors.fill: parent; color: Skin.light(0.14) }
    Rectangle {
        id: light
        width: parent.width * 0.35
        height: parent.height
        color: Skin.lamp
        x: Skin.ms(1) ? -width : (root.width - width) / 2
        NumberAnimation on x {
            running: root.running && Skin.ms(1) > 0
            loops: Animation.Infinite
            from: -light.width; to: root.width
            duration: 1100
            easing.type: Easing.InOutQuad
        }
    }
}
