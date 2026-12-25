import QtQuick
import QtQuick.Shapes
import "../ui"

// A poster-size position in a chart, drawn as an outline the artwork stands in front of.
Shape {
    id: root

    property int value: 1
    property real tall: 200
    preferredRendererType: Shape.CurveRenderer
    implicitHeight: tall
    implicitWidth: metrics.advanceWidth

    TextMetrics { id: metrics; font: path.font; text: String(root.value) }
    ShapePath {
        strokeColor: Skin.light(0.62)
        strokeWidth: Skin.px(3)
        joinStyle: ShapePath.RoundJoin
        fillColor: Skin.room
        PathText {
            id: path
            text: String(root.value)
            font.family: Skin.face
            font.pixelSize: root.tall * 1.3
            font.variableAxes: Skin.axes.display
            y: root.tall - root.tall * 1.3 * 1.13
        }
    }
}
