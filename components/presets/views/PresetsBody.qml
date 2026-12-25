pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../skin"
import "../state"
import "../logic/PresetLogic.js" as Logic
import "../logic/StoreLogic.js" as Files

// The whole window: folders, gallery and detail side by side (one at a time when it is narrow), the sheets and Escape.
Item {
    id: root
    required property var wardrobe
    readonly property var store: root.wardrobe.store
    readonly property var history: root.wardrobe.history
    signal closeRequested()

    readonly property bool narrow: width < PrSkin.body * 62
    property string page: "list"
    property string current: ""
    property string asking: ""
    property string target: ""
    property string followName: ""
    // The last message is about an apply, which its Undo takes back.
    property bool justApplied: false
    readonly property var preset: store.presetAt(root.current)
    readonly property var sheets: [ask, save, quick, historySheet, folderSheet, trashSheet, exportSheet, dayNightSheet]
    readonly property bool sheetOpen: root.sheets.some(s => s.open)
    readonly property string heading: store.selectedFolder === "" ? Translation.tr("All presets") : store.selectedFolder
    // What had the keyboard before a sheet opened, to give it back.
    property Item before: null
    readonly property Item focusNow: Window.activeFocusItem
    readonly property bool active: Window.active
    focus: true

    onFocusNowChanged: {
        let up = root.focusNow;
        while (up && up !== panes) up = up.parent;
        if (up) root.before = root.focusNow;
    }
    onSheetOpenChanged: if (root.sheetOpen) store.message = ""; else giveBack.restart()
    Timer {
        id: giveBack
        interval: 0
        onTriggered: if (root.before && root.before.visible && root.before.enabled) root.before.forceActiveFocus(Qt.TabFocusReason); else list.focusGrid();
    }
    // Settings may have changed the desktop while another window was in front.
    onActiveChanged: if (root.active) store.readCurrent()
    Component.onCompleted: { store.readCurrent(); giveBack.restart(); }
    // It opens on the preset that is on now, or on the first one.
    readonly property bool known: store.loaded && (store.currentLook !== null || store.lookFailed)
    onKnownChanged: {
        if (!root.known || list.begun) return;
        list.begun = true;
        const now = store.presets.find(p => store.differs[p.file] === 0) ?? store.presets[0];
        if (now && root.current === "") root.current = now.file;
    }

    Connections {
        target: root.store
        function onDone(ok: bool, message: string): void { root.settled() }
        function onGroupsReady(ids: var): void { root.groupsRead(ids) }
        function onApplied(name: string): void { root.justApplied = true }
        function onLookChanged(): void { root.store.readCurrent() }
        function onMoved(from: string, to: string): void {
            const rel = Files.relOf(root.store.rootDir, root.current);
            if (rel !== null) root.current = root.store.rootDir + "/" + Files.followRel(rel, from, to);
        }
        function onMessageChanged(): void {
            if (root.store.message === "") { root.justApplied = false; toastTimer.stop(); return; }
            toastTimer.restart();
            toastText.Accessible.announce(root.store.message, root.store.ok ? Accessible.Polite : Accessible.Assertive);
        }
    }
    Connections {
        target: PresetOptions
        function onRootDirChanged(): void { root.current = "" }
    }

    // After every change: go to a new preset.
    function settled(): void {
        if (root.followName === "") return;
        const found = store.byName(root.followName);
        root.followName = "";
        if (found !== null) root.current = found.file;
    }
    function select(file: string, opened: bool): void {
        root.current = file;
        if (root.narrow && opened) root.page = "detail";
    }
    function pickFolder(folder: string): void {
        store.selectedFolder = folder;
        if (root.narrow) root.page = "list";
    }
    function applyCurrent(): void {
        if (root.preset && !store.busy && detail.chosen.length > 0) store.applyPreset(root.current, PresetOptions.applyWallpaper, detail.chosen);
    }
    function findFocus(): void {
        if (quick.open) quick.focusSearch();
        else if (!root.sheetOpen) { if (root.narrow) root.page = "list"; list.focusSearch(); }
    }
    // Escape: the menu, then the sheet, then the search, then back to the gallery, then the window.
    function leave(): void {
        if (PrSkin.menu !== null) PrSkin.menu.close();
        else if (root.sheetOpen) root.sheets.forEach(s => s.open = false);
        else if (list.query !== "") { list.clearSearch(); list.focusGrid(); }
        else if (root.narrow && root.page !== "list") { root.page = "list"; list.focusGrid(); }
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
            deletePreset: [Translation.tr("Move preset to trash"), Translation.tr("%1 goes to the trash. Your desktop does not change.").arg(name), false, "", Translation.tr("Move to trash"), true]
        }[kind];
        ask.title = q[0]; ask.message = q[1]; ask.field = q[2]; ask.value = q[3]; ask.action = q[4]; ask.danger = q[5];
        ask.label = kind === "renamePreset" ? Translation.tr("Name") : Translation.tr("Folder name");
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
        // Its card goes back to the colours the preset names once those are edited by hand.
        if (Object.keys(edits).some(k => Logic.groupOf(k) === "theme")) delete preset.presetSwatch;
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
        id: panes
        anchors.fill: parent
        anchors.margins: PrSkin.small
        spacing: PrSkin.small
        FoldersPane {
            Layout.fillHeight: true
            Layout.fillWidth: root.narrow
            Layout.preferredWidth: PrSkin.body * 16
            visible: !root.narrow || root.page === "folders"
            store: root.store
            onPicked: folder => root.pickFolder(folder)
            onNewFolder: root.question("newFolder", "")
            onRenameFolder: name => root.question("renameFolder", name)
            onDeleteFolder: name => root.question("deleteFolder", name)
            onHistoryRequested: historySheet.open = true
            onDayNightRequested: dayNightSheet.open = true
            onTrashRequested: trashSheet.open = true
            onFolderSettingsRequested: folderSheet.open = true
        }
        PresetsPane {
            id: list
            Layout.fillHeight: true
            Layout.fillWidth: true
            visible: !root.narrow || root.page === "list"
            store: root.store
            current: root.current
            heading: root.heading
            narrow: root.narrow
            onPicked: (file, opened) => root.select(file, opened)
            onApplyRequested: root.applyCurrent()
            onRenameRequested: if (root.preset && !root.store.busy) root.question("renamePreset", "")
            onDeleteRequested: if (root.preset && !root.store.busy) root.question("deletePreset", "")
            onSaveRequested: root.openSave()
            onImportRequested: picker.open()
            onFoldersRequested: root.page = "folders"
        }
        DetailPane {
            id: detail
            Layout.fillHeight: true
            Layout.fillWidth: root.narrow
            Layout.preferredWidth: PrSkin.body * 28
            visible: !root.narrow || root.page === "detail"
            store: root.store
            preset: root.preset
            withWallpaper: PresetOptions.applyWallpaper
            narrow: root.narrow
            onApplyRequested: root.applyCurrent()
            onUndoRequested: root.history.undo()
            onUpdateRequested: root.openUpdate()
            onGroupsRequested: root.openEdit()
            onQuickEditRequested: root.openQuick()
            onRenameRequested: root.question("renamePreset", "")
            onDuplicateRequested: { root.followName = Translation.tr("%1 (copy)").arg(root.preset.name); root.store.duplicatePreset(root.current); }
            onExportRequested: { exportSheet.preset = root.preset; exportSheet.open = true; }
            onMoveTo: folder => root.store.movePreset(root.current, folder)
            onDeleteRequested: root.question("deletePreset", "")
            onWallpaperToggled: value => PresetOptions.set("applyWallpaper", value)
            onBackRequested: { root.page = "list"; list.focusGrid(); }
        }
    }

    // Look files dragged in from a file manager.
    DropArea {
        id: drop
        anchors.fill: parent
        keys: ["text/uri-list"]
        enabled: !root.sheetOpen
        onDropped: event => {
            event.accept(Qt.CopyAction);
            root.store.importFiles(Array.from(event.urls).map(Files.pathOfUrl), root.store.selectedFolder);
        }
    }
    Rectangle {
        visible: drop.containsDrag
        anchors.fill: parent
        anchors.margins: PrSkin.small
        radius: PrSkin.cardRadius
        color: PrSkin.sheet
        border.width: 2
        border.color: PrSkin.mark
        PrText { anchors.centerIn: parent; role: "title"; text: root.store.selectedFolder === "" ? Translation.tr("Drop look files to import them") : Translation.tr("Drop look files to import them in %1").arg(root.store.selectedFolder) }
    }
    FilePickerDialog {
        id: picker
        title: Translation.tr("Import a look file")
        nameFilters: [Translation.tr("Look files") + " (*.json)"]
        onAccepted: root.store.importFiles([Files.pathOfUrl(picker.selectedFile)], root.store.selectedFolder)
    }

    // What just happened, in words, with the way back.
    Rectangle {
        id: toast
        visible: root.store.message !== ""
        z: 30
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: PrSkin.pad * 2
        width: Math.min(root.width - PrSkin.pad * 2, toastRow.implicitWidth + PrSkin.pad * 2)
        height: toastRow.implicitHeight + PrSkin.gap * 2
        radius: PrSkin.radius
        color: PrSkin.sheet
        border.width: 1
        border.color: root.store.ok ? PrSkin.line : PrSkin.danger
        HoverHandler { onHoveredChanged: if (hovered) toastTimer.stop(); else if (toast.visible) toastTimer.restart() }
        RowLayout {
            id: toastRow
            anchors.centerIn: parent
            width: Math.min(implicitWidth, toast.width - PrSkin.pad * 2)
            spacing: PrSkin.gap
            PrGlyph { visible: !root.store.ok; name: "error"; color: PrSkin.danger }
            PrText { id: toastText; Layout.fillWidth: true; Layout.maximumWidth: PrSkin.body * 40; text: root.store.message; color: root.store.ok ? PrSkin.text : PrSkin.danger; wrapMode: Text.Wrap; elide: Text.ElideNone }
            PrButton { visible: root.store.ok && root.justApplied; label: Translation.tr("Undo"); symbol: "undo"; enabled: !root.store.busy; onClicked: root.history.undo() }
            PrButton { symbol: "close"; quiet: true; hint: Translation.tr("Dismiss"); onClicked: root.store.message = "" }
        }
        Timer { id: toastTimer; interval: 8000; onTriggered: root.store.message = "" }
    }

    AskSheet { id: ask; anchors.fill: parent; onAccepted: value => root.answered(value); onClosed: ask.open = false }
    SaveSheet {
        id: save
        anchors.fill: parent
        nihil: root.store.currentLook !== null && Logic.familyOf(root.store.currentLook) === "nihil"
        onSubmitted: (name, folder, groups) => root.submitted(name, folder, groups)
        onClosed: save.open = false
    }
    QuickEditSheet { id: quick; anchors.fill: parent; onSubmitted: edited => root.quickSaved(edited); onClosed: quick.open = false }
    HistorySheet { id: historySheet; anchors.fill: parent; history: root.history; store: root.store; onClosed: historySheet.open = false }
    FolderSheet { id: folderSheet; anchors.fill: parent; store: root.store; onClosed: folderSheet.open = false }
    TrashSheet { id: trashSheet; anchors.fill: parent; trash: root.wardrobe.trash; store: root.store; onClosed: trashSheet.open = false }
    ExportSheet { id: exportSheet; anchors.fill: parent; onSubmitted: (dir, forOthers) => { exportSheet.open = false; root.store.exportPreset(root.current, dir, forOthers); }; onClosed: exportSheet.open = false }
    DayNightSheet { id: dayNightSheet; anchors.fill: parent; store: root.store; onClosed: dayNightSheet.open = false }

    Shortcut { sequence: "Escape"; onActivated: root.leave() }
    Shortcut { sequence: "Ctrl+F"; onActivated: root.findFocus() }
}
