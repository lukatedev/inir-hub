import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/NotesLogic.js" as Logic

// The open whiteboard note: header, grouped toolbar card, interactive canvas with floating zoom/help pills and Excalidraw shortcuts.
Rectangle {
    id: root
    property string rel: ""
    property string folderName: ""
    property string saveState: "saved"
    property bool narrow: false
    property bool helpOpen: false
    readonly property alias canvas: boardCanvas
    readonly property bool has: root.rel !== ""
    readonly property bool shortcutsActive: root.visible && root.has && !boardCanvas.textOpen

    signal renameRequested()
    signal backRequested()
    signal foldersToggled()
    signal listToggled()
    signal exportPngRequested()

    color: InkSkin.paneFill
    radius: InkSkin.paneRadius

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: InkSkin.gap
        spacing: InkSkin.gap

        RowLayout {
            Layout.fillWidth: true
            spacing: InkSkin.small
            InkButton { visible: root.narrow; symbol: "arrow_back"; quiet: true; hint: Translation.tr("Back"); onClicked: root.backRequested() }
            InkButton { visible: !root.narrow; symbol: "folder"; quiet: true; toggled: InkOptions.showFolders; hint: Translation.tr("Folders (Ctrl+\\)"); onClicked: root.foldersToggled() }
            InkButton { visible: !root.narrow; symbol: "format_list_bulleted"; quiet: true; toggled: InkOptions.showList; hint: Translation.tr("Note list (Ctrl+Shift+\\)"); onClicked: root.listToggled() }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                InkText {
                    Layout.fillWidth: true
                    text: root.has ? Logic.titleOf(root.rel) : ""
                    role: "title"
                    MouseArea { anchors.fill: parent; enabled: root.has; cursorShape: Qt.PointingHandCursor; onClicked: root.renameRequested() }
                }
                InkText {
                    Layout.fillWidth: true
                    visible: root.has
                    role: "meta"; color: InkSkin.muted
                    text: (root.folderName !== "" ? root.folderName : Translation.tr("No folder")) + "  ·  "
                        + (root.saveState === "saving" ? Translation.tr("Saving…") : root.saveState === "failed" ? Translation.tr("Could not save")
                            : root.saveState === "conflict" ? Translation.tr("Changed on disk, not saved") : Translation.tr("Saved"))
                }
            }
            InkButton { visible: root.has; symbol: "help_outline"; quiet: true; toggled: root.helpOpen; hint: Translation.tr("Board shortcuts"); onClicked: root.helpOpen = !root.helpOpen }
            InkButton { visible: root.has; symbol: "download"; quiet: true; hint: Translation.tr("Export as PNG"); onClicked: root.exportPngRequested() }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: toolbar.implicitHeight + InkSkin.small * 2
            radius: InkSkin.smallRadius
            color: InkSkin.sheet
            border.width: 1
            border.color: InkSkin.edge
            BoardToolbar {
                id: toolbar
                anchors.fill: parent
                anchors.margins: InkSkin.small
                canvas: boardCanvas
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: InkSkin.smallRadius
            color: InkSkin.paneFill
            border.width: 1
            border.color: InkSkin.edge
            clip: true

            BoardCanvas {
                id: boardCanvas
                anchors.fill: parent
            }

            // Floating zoom pill (bottom-left, Excalidraw style)
            Rectangle {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: InkSkin.gap
                implicitWidth: zoomRow.implicitWidth + InkSkin.small * 2
                implicitHeight: zoomRow.implicitHeight + 4
                radius: InkSkin.smallRadius
                color: InkSkin.sheet
                border.width: 1
                border.color: InkSkin.edge
                Row {
                    id: zoomRow
                    anchors.centerIn: parent
                    spacing: 2
                    InkButton { symbol: "remove"; quiet: true; hint: Translation.tr("Zoom out (-)"); onClicked: boardCanvas.zoomBy(-0.15) }
                    InkButton { label: boardCanvas.zoomPercent + "%"; quiet: true; hint: Translation.tr("Reset zoom (0)"); onClicked: boardCanvas.resetView() }
                    InkButton { symbol: "add"; quiet: true; hint: Translation.tr("Zoom in (+)"); onClicked: boardCanvas.zoomBy(0.15) }
                }
            }

            // Compact shortcuts legend (bottom-right)
            Rectangle {
                visible: root.helpOpen
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: InkSkin.gap
                implicitWidth: helpCol.implicitWidth + InkSkin.pad * 2
                implicitHeight: helpCol.implicitHeight + InkSkin.pad * 2
                radius: InkSkin.smallRadius
                color: InkSkin.sheet
                border.width: 1
                border.color: InkSkin.edge
                ColumnLayout {
                    id: helpCol
                    anchors.centerIn: parent
                    spacing: 4
                    InkText { text: Translation.tr("Board shortcuts"); role: "label" }
                    InkText { role: "meta"; color: InkSkin.muted; text: "1/V " + Translation.tr("Select") + " · 2/R " + Translation.tr("Rectangle") + " · 3/D " + Translation.tr("Diamond") + " · 4/O " + Translation.tr("Ellipse") }
                    InkText { role: "meta"; color: InkSkin.muted; text: "5/A " + Translation.tr("Arrow") + " · 6/L " + Translation.tr("Line") + " · 7/P " + Translation.tr("Pen") + " · 8/T " + Translation.tr("Text") + " · 9/E " + Translation.tr("Eraser") }
                    InkText { role: "meta"; color: InkSkin.muted; text: "H " + Translation.tr("Pan") + " · G " + Translation.tr("Grid") + " · 0/+/- " + Translation.tr("Zoom") + " · Ctrl+A / Ctrl+D / Del" }
                }
            }
        }
    }

    // Excalidraw-style shortcuts
    Shortcut { sequences: ["1", "V"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("lasso") }
    Shortcut { sequences: ["2", "R"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("rect") }
    Shortcut { sequences: ["3", "D"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("diamond") }
    Shortcut { sequences: ["4", "O"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("ellipse") }
    Shortcut { sequences: ["5", "A"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("arrow") }
    Shortcut { sequences: ["6", "L"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("line") }
    Shortcut { sequences: ["7", "P"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("pen") }
    Shortcut { sequences: ["8", "T"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("text") }
    Shortcut { sequences: ["9", "E"]; enabled: root.shortcutsActive; onActivated: boardCanvas.selectTool("eraser") }
    Shortcut { sequence: "H"; enabled: root.shortcutsActive; onActivated: boardCanvas.panMode = !boardCanvas.panMode }
    Shortcut { sequence: "G"; enabled: root.shortcutsActive; onActivated: boardCanvas.toggleGrid() }
    Shortcut { sequence: "0"; enabled: root.shortcutsActive; onActivated: boardCanvas.resetView() }
    Shortcut { sequences: ["+", "="]; enabled: root.shortcutsActive; onActivated: boardCanvas.zoomBy(0.15) }
    Shortcut { sequence: "-"; enabled: root.shortcutsActive; onActivated: boardCanvas.zoomBy(-0.15) }
    Shortcut { sequence: "Ctrl+A"; enabled: root.shortcutsActive; onActivated: boardCanvas.selectAll() }
    Shortcut { sequence: "Ctrl+D"; enabled: root.shortcutsActive; onActivated: boardCanvas.duplicateSelection() }
    Shortcut { sequences: ["Delete", "Backspace"]; enabled: root.shortcutsActive; onActivated: boardCanvas.deleteSelection() }
}
