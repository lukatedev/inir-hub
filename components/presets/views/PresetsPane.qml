import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/PresetLogic.js" as Logic
import "../logic/StoreLogic.js" as Files

// The presets of the chosen folder: name, family, groups, how many settings, when it was made.
Rectangle {
    id: root
    required property var store
    property string current: ""
    property string heading: ""
    property bool narrow: false
    property string query: ""
    readonly property bool typing: search.focused
    readonly property var shown: root.store.presets.filter(p => (root.store.selectedFolder === "" || p.folder === root.store.selectedFolder)
        && (root.query === "" || p.name.toLowerCase().indexOf(root.query.trim().toLowerCase()) >= 0))
    readonly property string listState: Files.listState(root.store.loaded, root.store.loadFailed, root.store.presets.length, root.shown.length)
    signal picked(string file)
    signal navigate(int by)
    signal saveRequested()
    signal importRequested()
    signal foldersRequested()
    signal renameRequested(string file)
    signal duplicateRequested(string file)
    signal exportRequested(string file)
    signal deleteRequested(string file)
    color: PrSkin.page
    radius: 0

    function focusSearch(): void { search.focusField(); search.selectAll(); }
    function clearSearch(): void { search.text = ""; }
    // The chosen preset stays in view when the keyboard moves to it.
    onCurrentChanged: {
        const at = root.shown.findIndex(p => p.file === root.current);
        if (at >= 0) list.positionViewAtIndex(at, ListView.Contain);
    }

    function groupLabel(id: string): string {
        const group = Logic.GROUPS.find(g => g.id === id);
        return group ? Translation.tr(group.label) : id;
    }
    function when(made: string): string {
        const ms = Files.madeMs(made);
        return isNaN(ms) ? Translation.tr("Unknown date") : Qt.formatDate(new Date(ms), Locale.ShortFormat);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: PrSkin.gap
        spacing: PrSkin.gap
        RowLayout {
            Layout.fillWidth: true
            PrButton { visible: root.narrow; symbol: "arrow_back"; quiet: true; hint: Translation.tr("Folders"); onClicked: root.foldersRequested() }
            PrText { Layout.fillWidth: true; Layout.leftMargin: PrSkin.small; text: root.heading; role: "label" }
            PrButton { symbol: "file_open"; quiet: true; hint: Translation.tr("Import a look file"); enabled: !root.store.busy; onClicked: root.importRequested() }
            PrButton { label: Translation.tr("Save current look"); symbol: "add"; primary: true; enabled: !root.store.busy; onClicked: root.saveRequested() }
        }
        PrField {
            id: search
            Layout.fillWidth: true
            icon: "search"
            placeholder: Translation.tr("Search presets")
            onTextChanged: root.query = text
            onNavigate: by => root.navigate(by)
        }
        PrText {
            visible: PresetOptions.rootInvalid
            Layout.fillWidth: true
            wrapMode: Text.Wrap; role: "meta"; color: PrSkin.danger
            text: Translation.tr("The presets folder in the settings cannot be used: showing the default folder. Choose one in Presets folder.")
        }
        PrText {
            visible: root.store.skipped > 0
            Layout.fillWidth: true
            wrapMode: Text.Wrap; role: "meta"; color: PrSkin.muted
            text: Translation.tr("%1 files in the folder are not presets and are ignored.").arg(root.store.skipped)
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: root.shown
            ScrollBar.vertical: PrScrollBar {}
            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool on: root.current === row.modelData.file
                width: ListView.view.width
                height: content.implicitHeight + PrSkin.gap * 2
                radius: PrSkin.smallRadius
                color: row.on ? PrSkin.listOn : area.containsMouse ? PrSkin.hover : "transparent"
                Behavior on color { ColorAnimation { duration: PrSkin.feedbackMs; easing.type: Easing.OutCubic } }
                ColumnLayout {
                    id: content
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: PrSkin.gap
                    anchors.rightMargin: PrSkin.gap
                    spacing: PrSkin.small / 2
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: PrSkin.small
                        PrText { Layout.fillWidth: true; text: row.modelData.name; color: row.on ? PrSkin.listOnInk : PrSkin.text; role: row.on ? "label" : "body" }
                        Chip { visible: row.modelData.family !== ""; text: Files.familyLabel(row.modelData.family) }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: PrSkin.small / 2
                        Repeater {
                            model: row.modelData.groups
                            Chip { required property string modelData; text: root.groupLabel(modelData) }
                        }
                    }
                    PrText {
                        Layout.fillWidth: true
                        role: "meta"; color: PrSkin.muted
                        text: Translation.tr("%1 settings").arg(row.modelData.settings) + "  ·  " + root.when(row.modelData.made)
                            + (row.modelData.folder !== "" && root.store.selectedFolder === "" ? "  ·  " + row.modelData.folder : "")
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) { root.picked(row.modelData.file); return; }
                        const f = row.modelData.file;
                        rowMenu.model = [
                            { text: Translation.tr("Rename"), iconName: "edit", action: () => root.renameRequested(f) },
                            { text: Translation.tr("Duplicate"), iconName: "content_copy", action: () => root.duplicateRequested(f) },
                            { text: Translation.tr("Export look"), iconName: "download", action: () => root.exportRequested(f) },
                            { divider: true },
                            { text: Translation.tr("Move to trash"), iconName: "delete", danger: true, action: () => root.deleteRequested(f) }
                        ];
                        rowMenu.open(row, Qt.point(mouse.x, mouse.y));
                    }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - PrSkin.pad * 2
                visible: root.listState !== "list"
                spacing: PrSkin.gap
                PrText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: root.listState === "failed" ? PrSkin.danger : PrSkin.muted
                    text: root.listState === "failed" ? Translation.tr("Could not read the presets folder.")
                        : root.listState === "reading" ? Translation.tr("Reading the presets folder…")
                        : root.listState === "empty" ? Translation.tr("No presets yet. Save current look stores how your desktop looks now.")
                        : root.query !== "" ? Translation.tr("No preset matches the search.")
                        : Translation.tr("No presets in this folder.")
                }
                PrButton {
                    visible: root.listState === "failed"
                    Layout.alignment: Qt.AlignHCenter
                    label: Translation.tr("Try again"); symbol: "refresh"
                    enabled: !root.store.busy
                    onClicked: root.store.refresh()
                }
            }
        }
    }
    PrMenu { id: rowMenu }
}
