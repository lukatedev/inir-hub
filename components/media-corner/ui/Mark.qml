import QtQuick
import QtQuick.Shapes

// The Corner's mark: the corner of a frame, with the projector's beam opening from it. The beam is a play sign.
Item {
    id: root

    property real size: 28
    property real frame: 1      // how much of the corner is drawn, 0 to 1
    property real beam: 1       // how far the beam has opened, 0 to 1
    property color ink: Skin.screen
    property color light: Skin.lamp

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.frame > 0 ? root.ink : "transparent"
            strokeWidth: root.size * 0.15
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.MiterJoin
            startX: root.size * (0.075 + 0.84 * root.frame)
            startY: root.size * 0.075
            PathLine { x: root.size * 0.075; y: root.size * 0.075 }
            PathLine { x: root.size * 0.075; y: root.size * (0.075 + 0.84 * root.frame) }
        }
        ShapePath {
            strokeWidth: -1
            fillColor: root.light
            startX: root.size * 0.32
            startY: root.size * 0.32
            PathLine { x: root.size * (0.32 + 0.68 * root.beam); y: root.size * (0.32 + 0.34 * root.beam) }
            PathLine { x: root.size * (0.32 + 0.12 * root.beam); y: root.size * (0.32 + 0.68 * root.beam) }
            PathLine { x: root.size * 0.32; y: root.size * 0.32 }
        }
    }
}
