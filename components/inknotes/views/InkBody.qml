pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import "../skin"
import "../state"
import "../board"
import "../logic/NotesLogic.js" as Logic

// The whole window: three panes, the open note and its saving, the questions and the shortcuts.
Item {
    id: root
    property bool startWithNew: false
    signal closeRequested()

    readonly property bool narrow: width < InkSkin.body * 52
    property string page: "list"
    property string view: Logic.ALL
    property bool trashOpen: false
    property string current: ""
    readonly property bool isBoard: Logic.isBoard(root.current)
    property bool dirty: false
    property string saveState: "saved"
    property string asking: ""
    property string target: ""
    // The open note's text as last read from or written to its file (null: there was no file), and whether the file
    // changed outside Ink Notes since: then nothing is written until the person chooses.
    property var disk: ""
    property bool conflict: false
    // A passing word that is not an error (a copy made, a file exported); errors are the store's.
    property string notice: ""
    readonly property bool sheetOpen: ask.open || settings.open
    readonly property bool typing: notes.typing || ask.typing || settings.typing || editor.editor.edit.activeFocus || editor.editor.raw.activeFocus
    readonly property bool showFolders: root.narrow ? root.page === "folders" : InkOptions.showFolders
    readonly property bool showList: root.narrow ? root.page === "list" : InkOptions.showList
    readonly property bool showEditor: root.narrow ? root.page === "editor" : true
    readonly property string heading: root.view === Logic.ALL ? Translation.tr("All notes") : root.view === Logic.NONE ? Translation.tr("No folder") : root.view
    focus: true

    NotesStore {
        id: store
        folder: InkOptions.rootPath
        sort: InkOptions.sort
        pins: InkOptions.pins
        onCreated: rel => { root.select(rel); if (!Logic.isBoard(rel)) editor.editor.focusEditor(); }
        onRenamed: (from, to) => root.followMove(from, to)
        onRemoved: rel => {
            if (Logic.isUnder(root.current, rel)) root.clear();
            InkOptions.forget(rel);
        }
    }
    FileView {
        id: noteFile
        property bool failed: false
        // Every read is a fresh, blocking one: a save first reads the file to see whether it changed on disk.
        preload: false
        blockLoading: true
        blockAllReads: true
        blockWrites: true
        printErrors: false
        onSaveFailed: failed = true
        onLoadFailed: failed = true
    }
    FileView {
        id: exportFile
        property bool failed: false
        preload: false
        blockWrites: true
        printErrors: false
        onSaveFailed: failed = true
    }
    onTrashOpenChanged: if (root.trashOpen) store.refreshTrash()

    // Saving: a moment after typing stops, and before the note changes or the window closes.
    Timer { id: saveLater; interval: 700; onTriggered: root.flush() }
    function flush(): void {
        saveLater.stop();
        if (!root.dirty || root.current === "" || root.conflict) return;
        if (root.readDisk() !== root.disk) {
            root.conflict = true;
            root.saveState = "conflict";
            root.question("conflict", "");
            return;
        }
        root.write();
    }
    function readDisk(): var {
        noteFile.failed = false;
        noteFile.reload();
        return noteFile.failed ? null : noteFile.text();
    }
    function write(): void {
        const text = root.isBoard ? board.canvas.serialize() : editor.editor.markdown();
        noteFile.failed = false;
        noteFile.setText(text);
        const ok = !noteFile.failed;
        if (ok) root.disk = text;
        root.dirty = !ok;
        root.saveState = ok ? "saved" : "failed";
        if (ok) store.touch(root.current);
    }
    // The answer to a conflict: keep this version (write it over the file) or reload the file and drop it.
    function settle(keep: bool): void {
        root.conflict = false;
        if (keep) { root.write(); return; }
        root.disk = root.readDisk();
        if (root.isBoard) board.canvas.load(root.disk ?? "");
        else editor.editor.load(root.disk ?? "");
        root.dirty = false;
        root.saveState = root.disk === null ? "failed" : "saved";
    }
    function select(rel: string): void {
        if (root.conflict) { root.question("conflict", ""); return; }
        root.flush();
        if (root.conflict) return;
        root.current = rel;
        noteFile.failed = false;
        noteFile.path = store.path(rel);
        root.disk = noteFile.failed ? null : noteFile.text();
        if (Logic.isBoard(rel)) board.canvas.load(root.disk ?? "");
        else editor.editor.load(root.disk ?? "");
        root.dirty = false;
        root.saveState = noteFile.failed ? "failed" : "saved";
        InkOptions.set("lastNote", rel);
        root.trashOpen = false;
        if (root.narrow) root.page = "editor";
    }
    function clear(): void {
        root.current = "";
        root.dirty = false;
        root.conflict = false;
        root.disk = "";
        noteFile.path = "";
        editor.editor.load("");
        board.canvas.load("");
        InkOptions.set("lastNote", "");
    }
    function followMove(from: string, to: string): void {
        InkOptions.moved(from, to);
        if (root.view === from) root.view = to;
        if (root.current === from || root.current.indexOf(from + "/") === 0) {
            root.current = Logic.movedKey(root.current, from, to);
            noteFile.path = store.path(root.current);
        }
    }
    function newNote(): void {
        root.trashOpen = false;
        store.query = "";
        store.create(root.view === Logic.ALL ? "" : root.view, "text");
    }
    function newBoard(): void {
        root.trashOpen = false;
        store.query = "";
        store.create(root.view === Logic.ALL ? "" : root.view, "board");
    }
    function pick(view: string): void {
        root.view = view;
        root.trashOpen = false;
        if (root.narrow) root.page = "list";
    }
    // The open note as Markdown: on the clipboard, or as a copy in a file the person names.
    function copyNote(): void {
        if (root.current === "") return;
        Quickshell.clipboardText = editor.editor.markdown();
        root.notice = Translation.tr("Copied as Markdown.");
    }
    function exportTo(raw: string): void {
        const path = Logic.exportPath(raw, Directories.homePath);
        if (path === "" || path === store.path(root.current)) { store.fail(Translation.tr("Use an absolute path to a file, without \"..\".")); return; }
        const text = editor.editor.markdown();
        store.run(["test", "-e", path], code => {
            if (code === 0) { store.fail(Translation.tr("A file with that name already exists there.")); return; }
            exportFile.failed = false;
            exportFile.path = path;
            exportFile.setText(text);
            if (exportFile.failed) store.fail(Translation.tr("Could not export the note."));
            else root.notice = Translation.tr("Exported to %1").arg(path);
            exportFile.path = "";
        });
    }
    function exportPngTo(raw: string): void {
        const path = Logic.exportPath(raw, Directories.homePath, ".png");
        if (path === "") { store.fail(Translation.tr("Use an absolute path to a file, without \"..\".")); return; }
        store.run(["test", "-e", path], code => {
            if (code === 0) { store.fail(Translation.tr("A file with that name already exists there.")); return; }
            board.canvas.exportPng(path, ok => {
                if (!ok) store.fail(Translation.tr("Could not export the board."));
                else root.notice = Translation.tr("Exported to %1").arg(path);
            });
        });
    }
    function toggleFolders(): void { InkOptions.set("showFolders", !InkOptions.showFolders) }
    function toggleList(): void { InkOptions.set("showList", !InkOptions.showList) }
    function leave(): void {
        if (root.sheetOpen) { ask.open = false; settings.open = false; }
        else if (notes.typing && store.query !== "") notes.clearSearch();
        else if (root.typing) root.forceActiveFocus();
        else if (root.conflict) root.question("conflict", "");
        else { root.flush(); if (!root.conflict) root.closeRequested(); }
    }

    // Questions
    function question(kind: string, target: string): void {
        root.asking = kind;
        root.target = target;
        const q = {
            newFolder: [Translation.tr("New folder"), "", true, "", Translation.tr("Create"), false],
            renameFolder: [Translation.tr("Rename folder"), "", true, target, Translation.tr("Rename"), false],
            deleteFolder: [Translation.tr("Move folder to trash"), Translation.tr("The folder and its notes go to the trash."), false, "", Translation.tr("Move to trash"), true],
            renameNote: [Translation.tr("Rename note"), "", true, Logic.titleOf(target), Translation.tr("Rename"), false],
            emptyTrash: [Translation.tr("Empty trash"), Translation.tr("Everything in the trash is deleted for good."), false, "", Translation.tr("Empty trash"), true],
            link: [Translation.tr("Link"), "", true, "https://", Translation.tr("Add link"), false],
            exportNote: [Translation.tr("Export a copy"), Translation.tr("Writes this note as a Markdown file at the path below. The note itself stays where it is."), true,
                Directories.documentsPath + "/" + Logic.titleOf(root.current) + ".md", Translation.tr("Export"), false],
            exportBoard: [Translation.tr("Export as PNG"), Translation.tr("Saves the current board view as a PNG image at the path below."), true,
                Directories.documentsPath + "/" + Logic.titleOf(root.current) + ".png", Translation.tr("Export"), false],
            conflict: [Translation.tr("This note changed on disk"), Translation.tr("It was changed outside Ink Notes after you opened it. Keep your version to write it over the file, or reload the file and drop your changes."), false, "", Translation.tr("Keep my version"), false]
        }[kind];
        ask.title = q[0]; ask.message = q[1]; ask.field = q[2]; ask.value = q[3]; ask.action = q[4]; ask.danger = q[5];
        ask.alt = kind === "conflict" ? Translation.tr("Reload the file") : "";
        ask.open = true;
    }
    function answered(value: string): void {
        const kind = root.asking;
        const text = value.trim();
        ask.open = false;
        if (kind === "newFolder") store.createFolder(text);
        else if (kind === "renameFolder") store.renameFolder(root.target, text);
        else if (kind === "deleteFolder") store.toTrash(root.target);
        else if (kind === "renameNote") { root.flush(); store.rename(root.target, text); }
        else if (kind === "emptyTrash") store.emptyTrash();
        else if (kind === "link") { if (text !== "") editor.editor.link(text); editor.editor.focusEditor(); }
        else if (kind === "conflict") root.settle(true);
        else if (kind === "exportNote") root.exportTo(text);
        else if (kind === "exportBoard") root.exportPngTo(text);
    }

    Component.onCompleted: {
        store.refresh(() => {
            const last = InkOptions.lastNote;
            if (root.startWithNew) root.newNote();
            else if (last !== "" && store.notes.some(n => n.rel === last)) root.select(last);
        });
        store.purge(InkOptions.trashDays);
    }
    Component.onDestruction: root.flush()
    Connections {
        target: InkOptions
        function onRootPathChanged(): void {
            root.flush();
            root.clear();
            root.view = Logic.ALL;
            store.refresh();
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: InkSkin.paneGap
        spacing: InkSkin.paneGap
        FoldersPane {
            id: folders
            Layout.fillHeight: true
            Layout.fillWidth: root.narrow
            Layout.preferredWidth: InkSkin.body * 14
            visible: root.showFolders
            store: store
            view: root.view
            trashOpen: root.trashOpen
            onPicked: view => root.pick(view)
            onNewFolder: root.question("newFolder", "")
            onRenameFolder: name => root.question("renameFolder", name)
            onDeleteFolder: name => root.question("deleteFolder", name)
            onTrashRequested: { root.trashOpen = true; if (root.narrow) root.page = "list"; }
            onSettingsRequested: settings.open = true
        }
        Rectangle { visible: InkSkin.flush && folders.visible && !root.narrow; Layout.fillHeight: true; implicitWidth: 1; color: InkSkin.edge }
        NotesPane {
            id: notes
            Layout.fillHeight: true
            Layout.fillWidth: root.narrow
            Layout.preferredWidth: InkSkin.body * 19
            visible: root.showList && !root.trashOpen
            store: store
            current: root.current
            heading: root.heading
            onPicked: rel => root.select(rel)
            onNewNote: root.newNote()
            onNewBoard: root.newBoard()
            onRenameNote: rel => root.question("renameNote", rel)
            onTrashNote: rel => { if (rel === root.current) root.flush(); store.toTrash(rel); }
        }
        Rectangle { visible: InkSkin.flush && notes.visible && !root.narrow; Layout.fillHeight: true; implicitWidth: 1; color: InkSkin.edge }
        TrashView {
            Layout.fillHeight: true
            Layout.fillWidth: true
            visible: root.trashOpen && (!root.narrow || root.page !== "folders")
            store: store
            days: InkOptions.trashDays
            narrow: root.narrow
            onEmptyRequested: root.question("emptyTrash", "")
            onBackRequested: root.page = "folders"
        }
        EditorPane {
            id: editor
            Layout.fillHeight: true
            Layout.fillWidth: true
            visible: root.showEditor && !root.trashOpen && !root.isBoard
            rel: root.current
            folderName: Logic.folderOf(root.current)
            saveState: root.saveState
            narrow: root.narrow
            listShown: notes.visible
            onRenameRequested: root.question("renameNote", root.current)
            onBackRequested: root.page = "list"
            onFoldersToggled: root.toggleFolders()
            onListToggled: root.toggleList()
            onNewNote: root.newNote()
            onLinkRequested: root.question("link", "")
            onCopyRequested: root.copyNote()
            onExportRequested: root.question("exportNote", "")
            Connections {
                target: editor.editor
                function onEdited(): void {
                    root.dirty = true;
                    root.saveState = root.conflict ? "conflict" : "saving";
                    saveLater.restart();
                }
            }
        }
        BoardPane {
            id: board
            Layout.fillHeight: true
            Layout.fillWidth: true
            visible: root.showEditor && !root.trashOpen && root.isBoard
            rel: root.current
            folderName: Logic.folderOf(root.current)
            saveState: root.saveState
            narrow: root.narrow
            onRenameRequested: root.question("renameNote", root.current)
            onBackRequested: root.page = "list"
            onFoldersToggled: root.toggleFolders()
            onListToggled: root.toggleList()
            onExportPngRequested: root.question("exportBoard", "")
            Connections {
                target: board.canvas
                function onEdited(): void {
                    root.dirty = true;
                    root.saveState = root.conflict ? "conflict" : "saving";
                    saveLater.restart();
                }
            }
        }
    }

    Rectangle {
        id: toast
        readonly property bool failure: store.error !== ""
        visible: store.error !== "" || root.notice !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: InkSkin.pad
        width: Math.min(root.width - InkSkin.pad * 2, errorText.implicitWidth + InkSkin.pad * 2)
        height: errorText.implicitHeight + InkSkin.gap * 2
        radius: InkSkin.smallRadius
        color: InkSkin.sheet
        border.color: toast.failure ? InkSkin.danger : InkSkin.edge
        InkText { id: errorText; anchors.centerIn: parent; width: parent.width - InkSkin.pad; text: toast.failure ? store.error : root.notice; color: toast.failure ? InkSkin.danger : InkSkin.text; wrapMode: Text.Wrap; onTextChanged: toastLater.restart() }
        MouseArea { anchors.fill: parent; onClicked: { store.error = ""; root.notice = ""; } }
        Timer { id: toastLater; running: toast.visible; interval: 6000; onTriggered: { store.error = ""; root.notice = ""; } }
    }

    AskSheet {
        id: ask
        anchors.fill: parent
        onAccepted: value => root.answered(value)
        onAltChosen: { ask.open = false; root.settle(false); }
        onClosed: ask.open = false
    }
    SettingsSheet { id: settings; anchors.fill: parent; rootPath: InkOptions.rootPath; onClosed: settings.open = false }

    Shortcut { sequence: "Escape"; onActivated: root.leave() }
    Shortcut { sequence: "Ctrl+N"; enabled: !root.sheetOpen; onActivated: root.newNote() }
    Shortcut {
        sequence: "Ctrl+F"; enabled: !root.sheetOpen
        onActivated: { if (root.narrow) root.page = "list"; else if (!InkOptions.showList) root.toggleList(); root.trashOpen = false; notes.focusSearch(); }
    }
    // The note the keys act on: the one under the list's cursor while the list has the keyboard, else the open one.
    readonly property string keyTarget: notes.keyed && notes.highlighted !== "" ? notes.highlighted : root.current
    readonly property bool keysFree: !root.typing && !root.sheetOpen
    Shortcut { sequence: "Up"; enabled: root.keysFree && notes.visible; onActivated: notes.step(-1) }
    Shortcut { sequence: "Down"; enabled: root.keysFree && notes.visible; onActivated: notes.step(1) }
    Shortcut {
        sequences: ["Return", "Enter"]; enabled: root.keysFree && notes.keyed && notes.highlighted !== ""
        onActivated: { root.select(notes.highlighted); if (root.current === notes.highlighted) editor.editor.focusEditor(); }
    }
    Shortcut { sequence: "F2"; enabled: root.keysFree && root.keyTarget !== ""; onActivated: root.question("renameNote", root.keyTarget) }
    Shortcut {
        sequence: "Delete"; enabled: root.keysFree && root.keyTarget !== ""
        onActivated: { const rel = root.keyTarget; if (rel === root.current) root.flush(); store.toTrash(rel); }
    }
    Shortcut { sequence: "Ctrl+\\"; onActivated: root.toggleFolders() }
    Shortcut { sequences: ["Ctrl+Shift+\\", "Ctrl+|"]; onActivated: root.toggleList() }
    Shortcut { sequences: ["Ctrl+=", "Ctrl++"]; enabled: root.current !== ""; onActivated: editor.zoomBy(1) }
    Shortcut { sequence: "Ctrl+-"; enabled: root.current !== ""; onActivated: editor.zoomBy(-1) }
    Shortcut { sequence: "Ctrl+Shift+M"; enabled: root.current !== ""; onActivated: editor.toggleRaw() }
    Shortcut { sequence: "Ctrl+Shift+C"; enabled: root.current !== "" && !root.sheetOpen; onActivated: root.copyNote() }
    Shortcut { sequence: "Ctrl+Z"; enabled: root.isBoard && !root.sheetOpen && !root.typing; onActivated: board.canvas.undo() }
    Shortcut { sequence: "Ctrl+Shift+Z"; enabled: root.isBoard && !root.sheetOpen && !root.typing; onActivated: board.canvas.redo() }
    Shortcut { sequence: "Ctrl+Shift+T"; onActivated: InkOptions.set("showToolbar", !InkOptions.showToolbar) }
}
