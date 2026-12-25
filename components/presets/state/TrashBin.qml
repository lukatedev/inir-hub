pragma ComponentBehavior: Bound

// The presets folder's trash: ROOT/.trash/<epochMs>/<path inside the presets folder>, one entry per preset or folder
// moved there. Only entries with that epoch name are listed, restored or deleted.

import QtQuick
import qs.services
import "../logic/PresetLogic.js" as Logic
import "../logic/StoreLogic.js" as Files

QtObject {
    id: root
    required property var store
    readonly property string dir: root.store.rootDir + "/" + Files.TRASH
    // [{ stamp, ms, files, dirs, name, folder }]: name is the preset's name when the entry holds one preset.
    property var entries: []
    property bool reading: false
    property bool failed: false

    function refresh(): void {
        root.reading = true;
        root.failed = false;
        root.store.run(["find", root.dir, "-mindepth", "1", "-maxdepth", "3", "-printf", "%y\t%P\n"], (code, out) => {
            if (code === 0) { root.show(Files.parseTrash(out)); return; }
            root.store.run(["test", "-d", root.dir], there => {
                root.reading = false;
                root.failed = there === 0;
                root.entries = [];
            });
        });
    }
    function show(list: var): void {
        list.forEach(e => {
            const one = e.files.length === 1 ? root.store.readPreset(root.dir + "/" + e.stamp + "/" + e.files[0]) : null;
            e.name = one !== null && typeof one.presetName === "string" ? one.presetName : e.files.length === 1 ? Files.stem(e.files[0]) : "";
            e.folder = e.files.length === 1 ? Files.folderOf(e.files[0]) : (e.dirs.length > 0 ? e.dirs[0].split("/")[0] : "");
        });
        root.entries = list;
        root.reading = false;
    }

    // Puts each file of the entry back where it was; a file whose place is taken stays in the trash.
    function restore(stamp: string): void {
        const entry = root.entries.find(e => e.stamp === stamp);
        if (!Files.isTrashStamp(stamp) || entry === undefined || !root.store.begin()) return;
        const base = root.dir + "/" + stamp;
        let kept = 0;
        const files = entry.files.slice();
        const next = () => {
            if (files.length === 0) {
                root.store.run(["find", base, "-depth", "-type", "d", "-empty", "-delete"], () => {
                    root.store.settled(kept === 0 ? Translation.tr("Restored from the trash.") : Translation.tr("%1 stayed in the trash: a preset with that name is already there.").arg(kept));
                    root.refresh();
                });
                return;
            }
            const rel = files.shift();
            const dest = root.store.rootDir + "/" + rel;
            root.store.run(["mkdir", "-p", "--", dest.slice(0, dest.lastIndexOf("/"))], () => root.store.moveNew(base + "/" + rel, dest, result => {
                if (result !== "ok") kept += 1;
                next();
            }));
        };
        const dirs = entry.dirs.map(d => root.store.rootDir + "/" + d);
        if (dirs.length > 0) root.store.run(["mkdir", "-p", "--"].concat(dirs), next); else next();
    }
    // Deletes every entry for good: only the epoch-named folders inside the trash.
    function empty(): void {
        const paths = root.entries.map(e => e.stamp).filter(Files.isTrashStamp).map(s => root.dir + "/" + s);
        if (paths.length === 0 || !root.store.begin()) return;
        root.store.run(["rm", "-r", "-f", "--"].concat(paths), code => {
            if (code !== 0) root.store.finish(false, Translation.tr("Could not empty the trash."));
            else root.store.settled(Translation.tr("The trash is empty."));
            root.refresh();
        });
    }
}
