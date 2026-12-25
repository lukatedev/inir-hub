import QtQuick
import QtQuick.Effects
import "../ui"

// The room lit by the screen: the artwork, blurred until only its light is left.
Item {
    id: root

    property string source: ""
    property real strength: 0.42

    Item {
        id: small
        width: 96
        height: 60
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 32; saturation: 0.25; autoPaddingEnabled: false }
        transform: Scale { xScale: root.width / small.width; yScale: root.height / small.height }
        opacity: art.ready ? root.strength : 0
        Behavior on opacity { NumberAnimation { duration: Skin.ms(900) } }
        Art { id: art; anchors.fill: parent; plate: false; source: root.source; decodeWidth: 160 }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Skin.shade(0.1) }
            GradientStop { position: 1; color: Skin.room }
        }
    }
}
