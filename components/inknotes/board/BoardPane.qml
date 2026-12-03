import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/NotesLogic.js" as Logic

// The open whiteboard note: header, drawing toolbar, and interactive canvas.
Rectangle {
    id: root
    property string rel: ""
    property string folderName: ""
    property string saveState: "saved"
    property bool narrow: false
    readonly property alias canvas: boardCanvas
    readonly property bool has: root.rel !== ""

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
            InkButton {
                visible: !root.narrow; symbol: "folder"; quiet: true; toggled: InkOptions.showFolders
                hint: Translation.tr("Folders (Ctrl+\\)"); onClicked: root.foldersToggled()
            }
            InkButton {
                visible: !root.narrow; symbol: "format_list_bulleted"; quiet: true; toggled: InkOptions.showList
                hint: Translation.tr("Note list (Ctrl+Shift+\\)"); onClicked: root.listToggled()
            }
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
            InkButton {
                visible: root.has; symbol: "download"; quiet: true
                hint: Translation.tr("Export as PNG")
                onClicked: root.exportPngRequested()
            }
        }

        BoardToolbar {
            Layout.fillWidth: true
            canvas: boardCanvas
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
        }
    }
}
