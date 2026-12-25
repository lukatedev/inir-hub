pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import "../state"

// Real multi-layered Liquid Glass surface:
// Frosted base, diagonal specular sheen, luminous top rim refraction, and optional GPU MultiEffect shadow.
Item {
    id: root
    property int cornerRadius: StudioSkin.radiusMd
    property color tint: StudioSkin.glass
    property bool elevated: true
    property bool activeGlow: false
    default property alias content: inner.data

    readonly property bool glassOn: StudioSkin.liquidGlass && MediaOptions.perfGlassEffects

    // Subtle GPU drop shadow (disabled automatically when Performance -> Liquid Glass lighting is off)
    Loader {
        anchors.fill: baseRect
        active: root.elevated && root.glassOn && !StudioSkin.reduceMotion
        sourceComponent: MultiEffect {
            source: baseRect
            shadowEnabled: true
            shadowColor: StudioSkin.playerBg
            shadowBlur: 0.75
            shadowVerticalOffset: 8
            shadowHorizontalOffset: 0
            shadowOpacity: StudioSkin.dark ? 0.45 : 0.16
        }
    }

    Rectangle {
        id: baseRect
        anchors.fill: parent
        radius: root.cornerRadius
        color: root.glassOn ? root.tint : StudioSkin.surface
        border.width: 1
        border.color: root.activeGlow ? StudioSkin.brand : StudioSkin.glassBorder
        clip: true

        // Diagonal specular glass sheen
        Rectangle {
            visible: root.glassOn
            anchors.fill: parent
            radius: parent.radius
            opacity: StudioSkin.dark ? 0.11 : 0.28
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: StudioSkin.heroInk }
                GradientStop { position: 0.35; color: "transparent" }
                GradientStop { position: 1.0; color: StudioSkin.brand }
            }
        }

        // Crisp 1px top liquid refraction highlight
        Rectangle {
            visible: root.glassOn && MediaOptions.glassRim
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Math.min(root.cornerRadius, 18)
            anchors.rightMargin: Math.min(root.cornerRadius, 18)
            height: 1
            color: StudioSkin.heroInk
            opacity: StudioSkin.dark ? 0.34 : 0.75
        }
    }

    Item {
        id: inner
        anchors.fill: parent
    }
}
