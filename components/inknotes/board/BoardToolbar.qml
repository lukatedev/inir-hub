import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "BoardLogic.js" as Logic

// Whiteboard toolbar: drawing tools, shapes (clean/rough), lasso, text, sizes, palette, backgrounds, undo/redo, zoom.
Flow {
    id: root
    required property var canvas
    spacing: InkSkin.small

    Row {
        spacing: 2
        InkButton { symbol: "edit"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "pen"; hint: Translation.tr("Pen"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "pen"; } }
        InkButton { symbol: "ink_highlighter"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "highlighter"; hint: Translation.tr("Highlighter"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "highlighter"; } }
        InkButton { symbol: "ink_eraser"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "eraser"; hint: Translation.tr("Eraser"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "eraser"; } }
        InkButton { symbol: "lasso_select"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "lasso"; hint: Translation.tr("Lasso select & move"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "lasso"; } }
        InkButton { symbol: "title"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "text"; hint: Translation.tr("Text box"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "text"; } }
        InkButton { symbol: "pan_tool"; quiet: true; toggled: root.canvas.panMode; hint: Translation.tr("Pan canvas"); onClicked: root.canvas.panMode = !root.canvas.panMode }
    }

    Row {
        spacing: 2
        InkButton { symbol: "rectangle"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "rect"; hint: Translation.tr("Rectangle"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "rect"; } }
        InkButton { symbol: "circle"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "ellipse"; hint: Translation.tr("Ellipse"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "ellipse"; } }
        InkButton { symbol: "horizontal_rule"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "line"; hint: Translation.tr("Line"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "line"; } }
        InkButton { symbol: "arrow_right_alt"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "arrow"; hint: Translation.tr("Arrow"); onClicked: { root.canvas.panMode = false; root.canvas.tool = "arrow"; } }
        InkButton { symbol: "gesture"; quiet: true; toggled: root.canvas.roughShapes; hint: Translation.tr("Hand-drawn shape style"); onClicked: root.canvas.roughShapes = !root.canvas.roughShapes }
    }

    Row {
        spacing: 2
        Repeater {
            model: Logic.SIZES
            delegate: InkButton {
                required property int modelData
                label: String(modelData)
                quiet: true
                toggled: root.canvas.strokeSize === modelData
                hint: Translation.tr("Stroke size %1").arg(modelData)
                onClicked: root.canvas.strokeSize = modelData
            }
        }
    }

    Row {
        spacing: 4
        Repeater {
            model: Logic.PALETTE
            delegate: Rectangle {
                id: swatch
                required property var modelData
                readonly property bool on: root.canvas.colorId === modelData.id
                width: Math.round(InkSkin.controlHeight * 0.72)
                height: width
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                radius: width / 2
                color: Logic.swatchHex(modelData.id, String(InkSkin.text), String(InkSkin.accent))
                border.width: on ? 2 : 1
                border.color: on ? InkSkin.accent : InkSkin.edge
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.canvas.panMode = false; root.canvas.colorId = swatch.modelData.id; }
                }
            }
        }
    }

    Row {
        spacing: 2
        InkButton { symbol: "undo"; quiet: true; enabled: root.canvas.canUndo; hint: Translation.tr("Undo (Ctrl+Z)"); onClicked: root.canvas.undo() }
        InkButton { symbol: "redo"; quiet: true; enabled: root.canvas.canRedo; hint: Translation.tr("Redo (Ctrl+Shift+Z)"); onClicked: root.canvas.redo() }
    }

    Row {
        spacing: 2
        InkButton { symbol: "crop_square"; quiet: true; toggled: root.canvas.bg === "plain"; hint: Translation.tr("Plain background"); onClicked: root.canvas.setBg("plain") }
        InkButton { symbol: "grid_4x4"; quiet: true; toggled: root.canvas.bg === "grid"; hint: Translation.tr("Grid background"); onClicked: root.canvas.setBg("grid") }
        InkButton { symbol: "grain"; quiet: true; toggled: root.canvas.bg === "dots"; hint: Translation.tr("Dots background"); onClicked: root.canvas.setBg("dots") }
        InkButton { symbol: "format_align_justify"; quiet: true; toggled: root.canvas.bg === "lines"; hint: Translation.tr("Lines background"); onClicked: root.canvas.setBg("lines") }
    }

    Row {
        spacing: 2
        InkButton { symbol: "remove"; quiet: true; hint: Translation.tr("Zoom out"); onClicked: root.canvas.zoomBy(-0.15) }
        InkButton { label: root.canvas.zoomPercent + "%"; quiet: true; hint: Translation.tr("Reset zoom"); onClicked: root.canvas.resetView() }
        InkButton { symbol: "add"; quiet: true; hint: Translation.tr("Zoom in"); onClicked: root.canvas.zoomBy(0.15) }
    }
}
