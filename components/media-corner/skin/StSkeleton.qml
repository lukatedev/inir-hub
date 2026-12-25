pragma ComponentBehavior: Bound
import QtQuick
import "../state"

// Smooth shimmer skeleton block shown during the 1s content reveal window or while loading.
Rectangle {
    id: root
    radius: StudioSkin.radiusMd
    color: StudioSkin.shimmerBase
    clip: true

    property bool active: true
    readonly property bool animate: root.active && MediaOptions.perfSkeletonShimmer && !StudioSkin.reduceMotion

    Rectangle {
        visible: root.animate
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(40, Math.round(parent.width * 0.45))
        x: -width
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: StudioSkin.shimmerPeak }
            GradientStop { position: 1.0; color: "transparent" }
        }

        NumberAnimation on x {
            running: root.animate && root.visible
            from: -Math.max(40, Math.round(root.width * 0.45))
            to: root.width + 20
            duration: 1150
            loops: Animation.Infinite
            easing.type: Easing.InOutSine
        }
    }
}
