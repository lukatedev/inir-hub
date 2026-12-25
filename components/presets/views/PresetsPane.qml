pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/StoreLogic.js" as Files

// The gallery: the presets of the chosen folder as cards. Tab reaches it once, then the arrows move, Enter applies,
// F2 renames and Delete moves to the trash.
Rectangle {
    id: root
    required property var store
    property string current: ""
    property string heading: ""
    property bool narrow: false
    // The first preset is chosen by the window, once the look on the desktop is known.
    property bool begun: false
    property string query: ""
    readonly property var shown: root.store.presets.filter(p => (root.store.selectedFolder === "" || p.folder === root.store.selectedFolder)
        && (root.query === "" || p.name.toLowerCase().indexOf(root.query.trim().toLowerCase()) >= 0))
    readonly property string listState: Files.listState(root.store.loaded, root.store.loadFailed, root.store.presets.length, root.shown.length)
    // The preset was pressed or reached with the arrows; opened: also asked to be shown (a press, or Enter when narrow).
    signal picked(string file, bool opened)
    signal applyRequested()
    signal renameRequested()
    signal deleteRequested()
    signal saveRequested()
    signal importRequested()
    signal foldersRequested()
    color: PrSkin.side
    radius: PrSkin.cardRadius

    function focusSearch(): void { search.focusField(); search.selectAll(); }
    function focusGrid(): void { grid.forceActiveFocus(Qt.TabFocusReason) }
    function clearSearch(): void { search.text = ""; }
    function follow(): void { grid.currentIndex = root.shown.findIndex(p => p.file === root.current); }
    onCurrentChanged: root.follow()
    onShownChanged: followLater.restart()
    Timer { id: followLater; interval: 0; onTriggered: root.follow() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: PrSkin.gap
        spacing: PrSkin.gap
        RowLayout {
            Layout.fillWidth: true
            spacing: PrSkin.small
            PrButton { visible: root.narrow; symbol: "arrow_back"; quiet: true; hint: Translation.tr("Folders"); onClicked: root.foldersRequested() }
            PrText { Layout.fillWidth: true; Layout.leftMargin: PrSkin.small; text: root.heading; role: "title"; Accessible.role: Accessible.Heading }
            PrButton { symbol: "file_open"; label: root.narrow ? "" : Translation.tr("Import"); hint: Translation.tr("Import a look file"); enabled: !root.store.busy; onClicked: root.importRequested() }
            PrButton { symbol: "add"; label: root.narrow ? "" : Translation.tr("Save current look"); hint: Translation.tr("Save current look"); enabled: !root.store.busy; onClicked: root.saveRequested() }
        }
        PrField {
            id: search
            visible: root.store.presets.length > 0
            Layout.fillWidth: true
            icon: "search"
            label: Translation.tr("Search presets")
            placeholder: Translation.tr("Search presets")
            onTextChanged: root.query = text
            onAccepted: root.focusGrid()
            onLeaveDown: root.focusGrid()
        }
        PrText {
            visible: PresetOptions.rootInvalid
            Layout.fillWidth: true
            wrapMode: Text.Wrap; elide: Text.ElideNone; role: "meta"; color: PrSkin.danger
            text: Translation.tr("The presets folder in the settings cannot be used: showing the default folder. Choose one in Presets folder.")
        }
        PrText {
            visible: root.store.skipped > 0
            Layout.fillWidth: true
            wrapMode: Text.Wrap; elide: Text.ElideNone; role: "meta"; color: PrSkin.muted
            text: root.store.skipped === 1 ? Translation.tr("1 file in the folder is not a preset and is ignored.") : Translation.tr("%1 files in the folder are not presets and are ignored.").arg(root.store.skipped)
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            GridView {
                id: grid
                anchors.fill: parent
                readonly property int columns: Math.max(1, Math.floor(width / (PrSkin.body * 15)))
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: Math.floor((width - PrSkin.small) / columns)
                cellHeight: Math.round((cellWidth - PrSkin.gap - PrSkin.small * 2) * 10 / 16 + PrSkin.small * 3.5 + PrSkin.body * 3.2 + PrSkin.gap)
                model: root.shown
                currentIndex: -1
                highlightFollowsCurrentItem: true
                enabled: root.shown.length > 0
                activeFocusOnTab: true
                Accessible.role: Accessible.List
                Accessible.name: root.heading
                ScrollBar.vertical: PrScrollBar {}
                function go(to: int): void {
                    if (root.shown.length === 0) return;
                    root.picked(root.shown[Math.max(0, Math.min(root.shown.length - 1, to))].file, false);
                }
                onActiveFocusChanged: if (activeFocus && currentIndex < 0 && root.begun) go(0)
                Keys.onLeftPressed: go(currentIndex - 1)
                Keys.onRightPressed: go(currentIndex + 1)
                Keys.onUpPressed: currentIndex < columns ? search.focusField() : go(currentIndex - columns)
                Keys.onDownPressed: go(currentIndex + columns)
                Keys.onReturnPressed: event => grid.enter(event)
                Keys.onEnterPressed: event => grid.enter(event)
                Keys.onSpacePressed: if (currentIndex >= 0) root.picked(root.shown[currentIndex].file, true)
                Keys.onDeletePressed: if (currentIndex >= 0) root.deleteRequested()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_F2 && currentIndex >= 0) root.renameRequested();
                    else if (event.key === Qt.Key_Home) grid.go(0);
                    else if (event.key === Qt.Key_End) grid.go(root.shown.length - 1);
                    else return;
                    event.accepted = true;
                }
                function enter(event: var): void {
                    if (event.isAutoRepeat || currentIndex < 0) return;
                    if (root.narrow) root.picked(root.shown[currentIndex].file, true); else root.applyRequested();
                }
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    LookCard {
                        anchors.fill: parent
                        anchors.margins: PrSkin.gap / 2
                        preset: cell.modelData
                        differs: root.store.differs[cell.modelData.file] ?? -1
                        chosen: root.current === cell.modelData.file
                        keyed: grid.activeFocus && grid.currentIndex === cell.index
                        showFolder: root.store.selectedFolder === ""
                        onClicked: { grid.forceActiveFocus(Qt.MouseFocusReason); root.picked(cell.modelData.file, true); }
                    }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - PrSkin.pad * 2, PrSkin.body * 26)
                visible: root.listState !== "list"
                spacing: PrSkin.gap
                PrText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    color: root.listState === "failed" ? PrSkin.danger : PrSkin.muted
                    text: root.listState === "failed" ? Translation.tr("Could not read the presets folder.")
                        : root.listState === "reading" ? Translation.tr("Reading the presets folder…")
                        : root.listState === "empty" ? Translation.tr("No presets yet. Save how your desktop looks now, change it as much as you like, and come back to it whenever you want.")
                        : root.query !== "" ? Translation.tr("No preset matches the search.")
                        : Translation.tr("No presets in this folder. Save the current look here, or move a preset to it.")
                }
                PrButton {
                    visible: root.listState === "failed"
                    Layout.alignment: Qt.AlignHCenter
                    label: Translation.tr("Try again"); symbol: "refresh"
                    enabled: !root.store.busy
                    onClicked: root.store.refresh()
                }
                PrButton {
                    visible: root.listState === "empty"
                    Layout.alignment: Qt.AlignHCenter
                    label: Translation.tr("Save current look"); symbol: "add"; primary: true
                    enabled: !root.store.busy
                    onClicked: root.saveRequested()
                }
                PrButton {
                    visible: root.query !== "" && root.listState === "emptyFolder"
                    Layout.alignment: Qt.AlignHCenter
                    label: Translation.tr("Clear search")
                    onClicked: { root.clearSearch(); search.focusField(); }
                }
            }
        }
    }
}
