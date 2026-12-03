import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "BoardLogic.js" as Logic

// Excalidraw-inspired whiteboard toolbar: tools with shortcuts, shapes (clean/rough/fill), sizes, palette, backgrounds, undo/redo.
Flow {
    id: root
    required property var canvas
    spacing: InkSkin.gap

    Row {
        spacing: 2
        InkButton { symbol: "arrow_selector_tool"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "lasso"; hint: Translation.tr("Select (1 or V)"); onClicked: root.canvas.selectTool("lasso") }
        InkButton { symbol: "pan_tool"; quiet: true; toggled: root.canvas.panMode; hint: Translation.tr("Hand / Pan (H)"); onClicked: root.canvas.panMode = !root.canvas.panMode }
        InkButton { symbol: "edit"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "pen"; hint: Translation.tr("Pen (7 or P)"); onClicked: root.canvas.selectTool("pen") }
        InkButton { symbol: "ink_highlighter"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "highlighter"; hint: Translation.tr("Highlighter"); onClicked: root.canvas.selectTool("highlighter") }
        InkButton { symbol: "title"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "text"; hint: Translation.tr("Text (8 or T)"); onClicked: root.canvas.selectTool("text") }
        InkButton { symbol: "ink_eraser"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "eraser"; hint: Translation.tr("Eraser (9 or E)"); onClicked: root.canvas.selectTool("eraser") }
    }

    Row {
        spacing: 2
        InkButton { symbol: "rectangle"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "rect"; hint: Translation.tr("Rectangle (2 or R)"); onClicked: root.canvas.selectTool("rect") }
        InkButton { symbol: "change_history"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "diamond"; hint: Translation.tr("Diamond (3 or D)"); onClicked: root.canvas.selectTool("diamond") }
        InkButton { symbol: "circle"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "ellipse"; hint: Translation.tr("Ellipse (4 or O)"); onClicked: root.canvas.selectTool("ellipse") }
        InkButton { symbol: "arrow_right_alt"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "arrow"; hint: Translation.tr("Arrow (5 or A)"); onClicked: root.canvas.selectTool("arrow") }
        InkButton { symbol: "horizontal_rule"; quiet: true; toggled: !root.canvas.panMode && root.canvas.tool === "line"; hint: Translation.tr("Line (6 or L)"); onClicked: root.canvas.selectTool("line") }
        InkButton { symbol: "gesture"; quiet: true; toggled: root.canvas.roughShapes; hint: Translation.tr("Hand-drawn shape style"); onClicked: { root.canvas.roughShapes = !root.canvas.roughShapes; root.canvas.applyStyle({ rough: root.canvas.roughShapes }); } }
        InkButton { symbol: "format_color_fill"; quiet: true; toggled: root.canvas.fillShapes; hint: Translation.tr("Fill shapes"); onClicked: { root.canvas.fillShapes = !root.canvas.fillShapes; root.canvas.applyStyle({ filled: root.canvas.fillShapes }); } }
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
                onClicked: { root.canvas.strokeSize = modelData; root.canvas.applyStyle({ size: modelData }); }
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
                    onClicked: { root.canvas.panMode = false; root.canvas.colorId = swatch.modelData.id; root.canvas.applyStyle({ color: swatch.modelData.id }); }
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
        InkButton { symbol: "grid_4x4"; quiet: true; toggled: root.canvas.bg === "grid"; hint: Translation.tr("Grid background (G)"); onClicked: root.canvas.setBg("grid") }
        InkButton { symbol: "grain"; quiet: true; toggled: root.canvas.bg === "dots"; hint: Translation.tr("Dots background"); onClicked: root.canvas.setBg("dots") }
        InkButton { symbol: "format_align_justify"; quiet: true; toggled: root.canvas.bg === "lines"; hint: Translation.tr("Lines background"); onClicked: root.canvas.setBg("lines") }
    }
}
