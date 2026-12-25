pragma ComponentBehavior: Bound

// The snapshots inir takes before each import or restore, and going back to one. The list is read each time it is
// needed: a restore adds a snapshot, so a snapshot's number is looked up again by its file just before restoring.

import QtQuick
import qs.services
import "../logic/HistoryLogic.js" as History
import "../logic/StoreLogic.js" as Files

QtObject {
    id: root
    required property var store
    property var entries: []
    property bool reading: false
    property bool failed: false

    // done(list or null, reason).
    function readList(done: var): void {
        root.store.run(["inir", "look", "history", "--json"], (code, out) => {
            const list = code === 0 ? History.parseHistory(out) : null;
            done(list, list !== null ? "" : (Files.firstLine(out) || Translation.tr("Could not read the history.")));
        });
    }
    function refresh(): void {
        root.reading = true;
        root.failed = false;
        root.readList(list => {
            root.reading = false;
            root.failed = list === null;
            root.entries = list ?? [];
        });
    }
    // Runs inir look restore for the snapshot file; message tells what came back.
    function restoreFile(file: string, message: string): void {
        if (!root.store.begin()) return;
        root.readList((list, reason) => {
            const n = list === null ? -1 : History.numberOf(list, file);
            if (n < 0) { root.store.finish(false, reason || Translation.tr("That snapshot is gone.")); return; }
            root.store.run(["inir", "look", "restore", String(n)], (code, out) => {
                if (code !== 0) { root.store.finish(false, Files.firstLine(out) || Translation.tr("Could not undo.")); return; }
                PresetIndex.setImport("");
                root.store.lookChanged();
                root.store.finish(true, message);
                root.refresh();
            });
        });
    }
    function restore(file: string): void {
        root.restoreFile(file, Translation.tr("That look is back."));
    }
    // The snapshot taken right before the last apply, found by the name of the file that apply imported.
    function undo(): void {
        if (root.store.busy) return;
        root.store.busy = true;
        root.readList((list, reason) => {
            root.store.busy = false;
            const n = list === null ? -1 : History.beforeImport(list, root.store.lastApply);
            if (n < 0) { if (list !== null) PresetIndex.setImport(""); root.store.finish(false, reason || Translation.tr("The snapshot from before the last apply is gone.")); return; }
            root.restoreFile(list.find(e => e.n === n).file, Translation.tr("The look before the last apply is back."));
        });
    }
}
