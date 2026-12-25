pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import "../skin"
import "../state"
import "../logic/PresetLogic.js" as Logic
import "../logic/StoreLogic.js" as Files

// The whole window: three panes, the questions, the sheets and Escape.
Item {
    id: root
    // What IPC asked for: "apply" (requestedName), "next" or "random"; "" for nothing.
    property string requestedKind: ""
    property string requestedName: ""
    // The request already answered: the owner clears it a turn later, and a change of the folder in between must not apply it twice.
    property string served: ""
    signal requestHandled()
    signal closeRequested()

    readonly property bool narrow: width < PrSkin.body * 52
    property string page: "list"
    property string current: ""
    property string asking: ""
    property string target: ""
    property string followName: ""
    readonly property var preset: store.presetAt(root.current)
    readonly property bool sheetOpen: ask.open || save.open || preview.open || quick.open || historySheet.open || importSheet.open || folderSheet.open || trashSheet.open
    readonly property bool typing: ask.typing || save.typing || quick.typing || list.typing || importSheet.typing || folderSheet.typing
    readonly property string heading: store.selectedFolder === "" ? Translation.tr("All presets") : store.selectedFolder
    focus: true

    PresetStore {
        id: store
        rootDir: PresetOptions.rootDir
        onSelectedFolderChanged: PresetOptions.set("lastFolder", store.selectedFolder)
        onGroupsReady: ids => root.groupsRead(ids)
        onDone: root.settled()
        onApplied: name => PresetIndex.setLast(name)
    }
    LookHistory { id: history; store: store }
    TrashBin { id: trash; store: store }
    Connections {
        target: PresetOptions
        function onRootDirChanged(): void { root.current = ""; store.refresh(); }
    }
    Component.onCompleted: {
        store.selectedFolder = PresetOptions.lastFolder;
        store.refresh();
    }
    onRequestedKindChanged: {
        if (root.requestedKind === "") root.served = "";
        root.tryRequest();
    }

    // After every change: follow a renamed, moved or new preset, and answer an apply asked for by name.
    function settled(): void {
        if (store.loaded) PresetIndex.setNames(store.presets.map(p => p.name));
        if (root.followName !== "") {
            const found = store.byName(root.followName);
            root.followName = "";
            if (found !== null) root.current = found.file;
        }
        root.tryRequest();
    }
    function tryRequest(): void {
        const kind = root.requestedKind;
        const key = kind + "\t" + root.requestedName;
        if (kind === "" || key === root.served || !store.loaded || store.busy) return;
        root.served = key;
        root.requestHandled();
        let found = null;
        if (kind === "apply") {
            found = store.byName(root.requestedName);
            if (found === null) { store.ok = false; store.message = Translation.tr("No preset is named %1.").arg(root.requestedName); return; }
        } else {
            const scope = Files.scopeOf(store.presets, store.selectedFolder);
            const names = scope.map(p => p.name);
            const name = kind === "next" ? Files.nextName(names, PresetIndex.lastApplied) : Files.randomName(names, PresetIndex.lastApplied, Math.random());
            found = scope.find(p => p.name === name) ?? null;
            if (found === null) { store.ok = false; store.message = Translation.tr("There are no presets to apply here."); return; }
        }
        root.select(found.file);
        store.applyPreset(found.file, PresetOptions.applyWallpaper, undefined);
    }
    function select(file: string): void {
        root.current = file;
        if (root.narrow) root.page = "detail";
    }
    function pickFolder(folder: string): void {
        store.selectedFolder = folder;
        if (root.narrow) root.page = "list";
    }
    // Keyboard: the arrows move through the list, Enter applies, Delete trashes, F2 renames.
    function move(by: int): void {
        const shown = list.shown;
        if (shown.length === 0) return;
        const at = shown.findIndex(p => p.file === root.current);
        root.current = shown[at < 0 ? (by > 0 ? 0 : shown.length - 1) : Math.max(0, Math.min(shown.length - 1, at + by))].file;
    }
    function applyCurrent(): void {
        if (root.preset && !store.busy && detail.chosen.length > 0) detail.applyRequested(detail.chosen);
    }
    function findFocus(): void {
        if (quick.open) quick.focusSearch();
        else if (!root.sheetOpen) { if (root.narrow) root.page = "list"; list.focusSearch(); }
    }

    function leave(): void {
        if (root.sheetOpen) { ask.open = false; save.open = false; preview.open = false; quick.open = false; historySheet.open = false; importSheet.open = false; folderSheet.open = false; trashSheet.open = false; }
        else if (list.query !== "") { list.clearSearch(); root.forceActiveFocus(); }
        else if (root.typing) root.forceActiveFocus();
        else root.closeRequested();
    }

    // Questions
    function question(kind: string, target: string): void {
        root.asking = kind;
        root.target = target;
        const name = root.preset ? root.preset.name : "";
        const q = {
            newFolder: [Translation.tr("New folder"), "", true, "", Translation.tr("Create"), false],
            renameFolder: [Translation.tr("Rename folder"), "", true, target, Translation.tr("Rename"), false],
            deleteFolder: [Translation.tr("Move folder to trash"), Translation.tr("The folder and its presets go to the trash."), false, "", Translation.tr("Move to trash"), true],
            renamePreset: [Translation.tr("Rename preset"), "", true, name, Translation.tr("Rename"), false],
            exportPreset: [Translation.tr("Export look"), Translation.tr("Saves a copy of this preset as a look file at the path below."), true,
                Directories.documentsPath + "/" + Logic.slug(name) + ".look.json", Translation.tr("Export"), false],
            deletePreset: [Translation.tr("Delete preset"), Translation.tr("%1 goes to the trash. Your desktop does not change.").arg(name), false, "", Translation.tr("Move to trash"), true]
        }[kind];
        ask.title = q[0]; ask.message = q[1]; ask.field = q[2]; ask.value = q[3]; ask.action = q[4]; ask.danger = q[5];
        ask.open = true;
    }
    function answered(value: string): void {
        const kind = root.asking;
        const text = value.trim();
        ask.open = false;
        if (kind === "newFolder") store.createFolder(text);
        else if (kind === "renameFolder") store.renameFolder(root.target, text);
        else if (kind === "deleteFolder") store.deleteFolder(root.target);
        else if (kind === "renamePreset" && root.preset) { root.followName = text; store.renamePreset(root.preset.file, text); }
        else if (kind === "exportPreset" && root.preset) store.exportPreset(root.preset.file, text);
        else if (kind === "deletePreset" && root.preset) {
            const file = root.preset.file;
            root.current = "";
            if (root.narrow) root.page = "list";
            store.deletePreset(file);
        }
    }

    // Group sheet
    function openSave(): void {
        save.mode = "save";
        save.presetName = "";
        save.folder = store.selectedFolder;
        save.folders = store.folders;
        save.available = [];
        save.selected = [];
        save.reading = true;
        save.open = true;
        store.availableGroups();
    }
    function openUpdate(): void {
        if (!root.preset) return;
        save.mode = "update";
        save.available = [];
        save.selected = [];
        save.reading = true;
        save.open = true;
        store.availableGroups();
    }
    function openEdit(): void {
        if (!root.preset) return;
        save.mode = "edit";
        save.available = root.preset.groups;
        save.selected = root.preset.groups;
        save.reading = false;
        save.open = true;
    }
    function openQuick(): void {
        if (!root.preset) return;
        const loaded = store.readPreset(root.preset.file);
        if (loaded === null) { store.ok = false; store.message = Translation.tr("Could not read the preset."); return; }
        quick.preset = loaded;
        quick.open = true;
    }
    // A setting brought back takes its value from the current look, which is read first then.
    function quickSaved(edits: var): void {
        quick.open = false;
        if (!root.preset) return;
        const file = root.preset.file;
        const preset = quick.preset;
        if (!Object.keys(edits).some(k => edits[k].back)) { store.saveEdited(file, Logic.applyEdits(preset, edits, null)); return; }
        store.exportCurrent((look, reason) => {
            if (look === null) { store.ok = false; store.message = reason; return; }
            store.saveEdited(file, Logic.applyEdits(preset, edits, look));
        });
    }
    function groupsRead(ids: var): void {
        if (!save.open || !save.reading) return;
        save.available = ids;
        save.selected = save.mode === "update" && root.preset ? root.preset.groups.filter(g => ids.indexOf(g) >= 0) : ids;
        save.reading = false;
    }
    function submitted(name: string, folder: string, groups: var): void {
        save.open = false;
        if (save.mode === "save") { root.followName = name; store.savePreset(name, folder, groups); }
        else if (root.preset) store.updatePreset(root.preset.file, groups, save.mode === "update");
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 0
        spacing: 0
        FoldersPane {
            Layout.fillHeight: true
            Layout.fillWidth: root.narrow
            Layout.preferredWidth: PrSkin.body * 14
            visible: !root.narrow || root.page === "folders"
            store: store
            onPicked: folder => root.pickFolder(folder)
            onNewFolder: root.question("newFolder", "")
            onRenameFolder: name => root.question("renameFolder", name)
            onDeleteFolder: name => root.question("deleteFolder", name)
            onHistoryRequested: historySheet.open = true
            onTrashRequested: trashSheet.open = true
            onFolderSettingsRequested: folderSheet.open = true
        }
        Rectangle { visible: !root.narrow; Layout.fillHeight: true; implicitWidth: 1; color: PrSkin.edge }
        PresetsPane {
            id: list
            Layout.fillHeight: true
            Layout.fillWidth: root.narrow
            Layout.preferredWidth: PrSkin.body * 22
            visible: !root.narrow || root.page === "list"
            store: store
            current: root.current
            heading: root.heading
            narrow: root.narrow
            onPicked: file => root.select(file)
            onNavigate: by => root.move(by)
            onSaveRequested: root.openSave()
            onImportRequested: { importSheet.folders = store.folders; importSheet.folder = store.selectedFolder; importSheet.open = true; }
            onFoldersRequested: root.page = "folders"
            onRenameRequested: file => { root.current = file; root.question("renamePreset", ""); }
            onDuplicateRequested: file => { const p = store.presetAt(file); if (p) { root.followName = Translation.tr("%1 (copy)").arg(p.name); store.duplicatePreset(file); } }
            onExportRequested: file => { root.current = file; root.question("exportPreset", ""); }
            onDeleteRequested: file => { root.current = file; root.question("deletePreset", ""); }
        }
        Rectangle { visible: !root.narrow; Layout.fillHeight: true; implicitWidth: 1; color: PrSkin.edge }
        DetailPane {
            id: detail
            Layout.fillHeight: true
            Layout.fillWidth: true
            visible: !root.narrow || root.page === "detail"
            store: store
            preset: root.preset
            withWallpaper: PresetOptions.applyWallpaper
            narrow: root.narrow
            onApplyRequested: groups => store.applyPreset(root.preset.file, PresetOptions.applyWallpaper, groups)
            onPreviewRequested: groups => { preview.open = true; store.previewApply(root.preset.file, PresetOptions.applyWallpaper, groups); }
            onUndoRequested: history.undo()
            onUpdateRequested: root.openUpdate()
            onGroupsRequested: root.openEdit()
            onQuickEditRequested: root.openQuick()
            onRenameRequested: root.question("renamePreset", "")
            onDuplicateRequested: { root.followName = Translation.tr("%1 (copy)").arg(root.preset.name); store.duplicatePreset(root.preset.file); }
            onExportRequested: root.question("exportPreset", "")
            onMoveTo: folder => { if (root.preset) { root.followName = root.preset.name; store.movePreset(root.preset.file, folder); } }
            onDeleteRequested: root.question("deletePreset", "")
            onWallpaperToggled: enabled => PresetOptions.set("applyWallpaper", enabled)
            onBackRequested: root.page = "list"
        }
    }

    Rectangle {
        visible: store.message !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: PrSkin.pad
        width: Math.min(root.width - PrSkin.pad * 2, toastRow.implicitWidth + PrSkin.pad * 2)
        height: toastRow.implicitHeight + PrSkin.gap * 2
        radius: PrSkin.smallRadius
        color: PrSkin.sheet
        border.color: store.ok ? PrSkin.edge : PrSkin.danger
        RowLayout {
            id: toastRow
            anchors.centerIn: parent
            width: parent.width - PrSkin.pad
            spacing: PrSkin.gap
            PrText { Layout.fillWidth: true; text: store.message; color: store.ok ? PrSkin.text : PrSkin.danger; wrapMode: Text.Wrap; elide: Text.ElideNone }
            PrButton { visible: store.ok && store.canUndo; label: Translation.tr("Undo"); symbol: "undo"; enabled: !store.busy; onClicked: history.undo() }
        }
        MouseArea { anchors.fill: parent; z: -1; onClicked: store.message = "" }
        // Restarted for every new message, so each one gets its full time.
        Timer { id: toastTimer; interval: 8000; onTriggered: store.message = "" }
        Connections {
            target: store
            function onMessageChanged(): void { if (store.message !== "") toastTimer.restart(); else toastTimer.stop(); }
        }
    }

    AskSheet { id: ask; anchors.fill: parent; onAccepted: value => root.answered(value); onClosed: ask.open = false }
    SaveSheet { id: save; anchors.fill: parent; onSubmitted: (name, folder, groups) => root.submitted(name, folder, groups); onClosed: save.open = false }
    QuickEditSheet { id: quick; anchors.fill: parent; onSubmitted: edited => root.quickSaved(edited); onClosed: quick.open = false }
    HistorySheet { id: historySheet; anchors.fill: parent; history: history; store: store; onClosed: historySheet.open = false }
    ImportSheet { id: importSheet; anchors.fill: parent; onSubmitted: (path, folder) => { importSheet.open = false; store.importFile(path, folder); }; onClosed: importSheet.open = false }
    FolderSheet { id: folderSheet; anchors.fill: parent; store: store; onClosed: folderSheet.open = false }
    TrashSheet { id: trashSheet; anchors.fill: parent; trash: trash; store: store; onClosed: trashSheet.open = false }
    PreviewSheet { id: preview; anchors.fill: parent; store: store; onClosed: preview.open = false }

    Shortcut { sequence: "Escape"; onActivated: root.leave() }
    Shortcut { sequence: "Ctrl+F"; onActivated: root.findFocus() }
    Shortcut { sequences: ["Up"]; enabled: !root.sheetOpen && !root.typing; onActivated: root.move(-1) }
    Shortcut { sequences: ["Down"]; enabled: !root.sheetOpen && !root.typing; onActivated: root.move(1) }
    Shortcut { sequences: ["Return", "Enter"]; enabled: !root.sheetOpen && !root.typing; onActivated: root.applyCurrent() }
    Shortcut { sequence: "Delete"; enabled: !root.sheetOpen && !root.typing && root.preset !== null && !store.busy; onActivated: root.question("deletePreset", "") }
    Shortcut { sequence: "F2"; enabled: !root.sheetOpen && !root.typing && root.preset !== null && !store.busy; onActivated: root.question("renamePreset", "") }
}
