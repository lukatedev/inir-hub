pragma ComponentBehavior: Bound

// The presets folder: what is in it and every change to it. Each change is one command run with an argument list
// (mkdir, mv, rm, find, test, inir look ...) or one small file written; the list is read again afterwards.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../logic/PresetLogic.js" as Logic
import "../logic/StoreLogic.js" as Files

Item {
    id: root
    required property string rootDir
    property var folders: []
    property var presets: []
    // Every *.look.json listed in the folder (paths inside it), also the ones that could not be read.
    property var files: []
    property string selectedFolder: ""
    property bool busy: false
    property bool loaded: false
    // The last read of the folder failed: the list says so and offers to try again.
    property bool loadFailed: false
    property bool scanning: false
    property int skipped: 0
    property string message: ""
    property bool ok: true
    property string previewText: ""
    property bool canUndo: false
    // The name of the file the last apply imported: inir's snapshot from before it names it.
    property string lastApply: ""

    signal done(bool ok, string message)
    signal groupsReady(var ids)
    signal applied(string name)

    function presetAt(file: string): var {
        return root.presets.find(p => p.file === file) ?? null;
    }
    function byName(name: string): var {
        const key = name.trim().toLowerCase();
        return root.presets.find(p => p.name.toLowerCase() === key) ?? null;
    }

    // One command, its exit code and its output (standard output, then errors) handed to done.
    function run(argv: var, done: var): void {
        const job = jobs.createObject(root, { command: argv });
        job.finished.connect((code, out) => { if (done) done(code, out); job.destroy(); });
        job.running = true;
    }
    Component {
        id: jobs
        Process {
            id: job
            signal finished(int code, string out)
            property int status: -1
            property int streams: 0
            stdout: StdioCollector { id: out; onStreamFinished: { job.streams += 1; job.settle() } }
            stderr: StdioCollector { id: err; onStreamFinished: { job.streams += 1; job.settle() } }
            onExited: code => { job.status = code; job.settle() }
            function settle(): void { if (job.streams >= 2 && job.status >= 0) job.finished(job.status, out.text + (err.text !== "" ? "\n" + err.text : "")) }
        }
    }

    // One file at a time, read or written synchronously.
    FileView {
        id: io
        property bool failed: false
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoadFailed: failed = true
        onSaveFailed: failed = true
    }
    function readText(path: string): var {
        io.failed = false;
        io.path = "";
        io.path = path;
        if (io.failed) return null;
        try { return io.text(); } catch (e) { return null; }
    }
    function writeText(path: string, text: string): bool {
        io.path = path;
        io.failed = false;
        io.setText(text);
        return !io.failed;
    }

    function finish(ok: bool, message: string): void {
        root.busy = false;
        root.ok = ok;
        root.message = message;
        root.done(ok, message);
    }
    function begin(): bool {
        if (root.busy) return false;
        root.busy = true;
        root.message = "";
        return true;
    }

    function entryOf(rel: string, text: var): var {
        const look = Logic.parsePreset(text);
        if (look === null) return null;
        const info = Logic.summarize(look);
        const known = Logic.GROUPS.map(g => g.id);
        return {
            folder: Files.folderOf(rel),
            name: typeof look.presetName === "string" && look.presetName !== "" ? look.presetName : Files.stem(rel),
            file: root.rootDir + "/" + rel,
            family: info.family ?? "",
            groups: Array.isArray(look.presetGroups) ? look.presetGroups.filter(id => known.indexOf(id) >= 0) : info.groups,
            settings: info.settings,
            hasWallpaper: info.hasWallpaper,
            made: typeof look.made === "string" ? look.made : ""
        };
    }

    // Reads the folder again. Not tied to busy: the caller decides.
    function reload(done: var): void {
        root.loadFailed = false;
        root.run(["mkdir", "-p", "--", root.rootDir], () => root.run([
            "find", root.rootDir, "-mindepth", "1", "-maxdepth", "2", "-name", ".*", "-prune",
            "-o", "-type", "d", "-printf", "d\t%P\n",
            "-o", "-type", "f", "-name", "*" + Files.EXT, "-printf", "f\t%P\n"
        ], (code, text) => {
            if (code !== 0) {
                root.loadFailed = true;
                root.finish(false, Translation.tr("Could not read the presets folder."));
                return;
            }
            const listing = Files.parseListing(text);
            const entries = [];
            let bad = 0;
            listing.files.forEach(rel => {
                const body = root.readText(root.rootDir + "/" + rel);
                const entry = body === null ? null : root.entryOf(rel, body);
                if (entry === null) bad += 1; else entries.push(entry);
            });
            entries.sort(Files.byName);
            root.folders = listing.folders;
            root.files = listing.files;
            root.presets = entries;
            root.skipped = bad;
            if (root.selectedFolder !== "" && listing.folders.indexOf(root.selectedFolder) < 0) root.selectedFolder = "";
            root.loaded = true;
            if (done) done();
        }));
    }
    function refresh(): void {
        if (!root.begin()) return;
        root.reload(() => root.finish(true, ""));
    }
    // The change is made: read the folder again, then report.
    function settled(message: string): void {
        root.reload(() => root.finish(true, message));
    }

    // The current look, exported to a temporary file and read: done(look or null, reason).
    function exportCurrent(done: var): void {
        const tmp = root.rootDir + "/" + Files.WORK + "/export-" + Date.now() + Files.EXT;
        root.run(["mkdir", "-p", "--", root.rootDir + "/" + Files.WORK], code => {
            if (code !== 0) { done(null, Translation.tr("Could not create the presets folder.")); return; }
            root.run(["inir", "look", "export", tmp], (status, out) => {
                const text = status === 0 ? root.readText(tmp) : null;
                root.run(["rm", "-f", "--", tmp]);
                const look = text === null ? null : Logic.parsePreset(text);
                done(look, look !== null ? "" : (Files.firstLine(out) || Translation.tr("Could not read the current look.")));
            });
        });
    }
    function availableGroups(): void {
        if (root.scanning) return;
        root.scanning = true;
        root.exportCurrent(look => {
            root.scanning = false;
            root.groupsReady(look === null ? [] : Logic.groupsPresent(look));
        });
    }

    // Moves src to dst only when dst is free, and checks that it moved: mv -n answers 0 also when it skips.
    // done("ok" | "exists" | "failed").
    function moveNew(src: string, dst: string, done: var): void {
        root.run(["test", "-e", dst], before => {
            if (before === 0) { done(Files.moveOutcome(true, -1, true)); return; }
            root.run(["mv", "-T", "-n", "--", src, dst], code => root.run(["test", "-e", src], after => {
                done(Files.moveOutcome(false, code, after === 0));
            }));
        });
    }

    // The trash is ROOT/.trash/<epochMs>/<path inside the presets folder>.
    function toTrash(rel: string, failure: string, success: string): void {
        const dest = Files.trashDest(root.rootDir, String(Date.now()), rel);
        root.run(["mkdir", "-p", "--", dest.slice(0, dest.lastIndexOf("/"))], () => root.moveNew(
            root.rootDir + "/" + rel, dest, result => {
                if (result !== "ok") root.finish(false, failure); else root.settled(success);
            }));
    }

    function folderExists(name: string): bool {
        return root.folders.some(f => f.toLowerCase() === name.toLowerCase());
    }
    function createFolder(name: string): void {
        const clean = Files.cleanFolder(name);
        if (!root.begin()) return;
        if (clean === "" || root.folderExists(clean)) { root.finish(false, Translation.tr("That name cannot be used.")); return; }
        root.run(["mkdir", "--", root.rootDir + "/" + clean], code => {
            if (code !== 0) { root.finish(false, Translation.tr("Could not create the folder.")); return; }
            root.selectedFolder = clean;
            root.settled(Translation.tr("Folder %1 created.").arg(clean));
        });
    }
    function renameFolder(from: string, to: string): void {
        const clean = Files.cleanFolder(to);
        if (!root.begin()) return;
        if (clean === "" || (clean.toLowerCase() !== from.toLowerCase() && root.folderExists(clean))) { root.finish(false, Translation.tr("That name cannot be used.")); return; }
        root.moveNew(root.rootDir + "/" + from, root.rootDir + "/" + clean, result => {
            if (result === "exists") { root.finish(false, Translation.tr("That name cannot be used.")); return; }
            if (result !== "ok") { root.finish(false, Translation.tr("Could not rename the folder.")); return; }
            if (root.selectedFolder === from) root.selectedFolder = clean;
            root.settled(Translation.tr("Folder renamed to %1.").arg(clean));
        });
    }
    function deleteFolder(name: string): void {
        if (!root.begin()) return;
        if (root.selectedFolder === name) root.selectedFolder = "";
        root.toTrash(name, Translation.tr("Could not move the folder to the trash."), Translation.tr("Folder %1 moved to the trash.").arg(name));
    }

    function takenNames(folder: string, except: string): var {
        return Files.takenNames(root.rootDir, root.presets, root.files, folder, except);
    }

    function savePreset(name: string, folder: string, groupIds: var): void {
        if (!root.begin()) return;
        const clean = name.trim();
        if (clean === "" || groupIds.length === 0 || (folder !== "" && !root.folderExists(folder))) { root.finish(false, Translation.tr("That name cannot be used.")); return; }
        root.exportCurrent((look, reason) => {
            if (look === null) { root.finish(false, reason); return; }
            const unique = Logic.uniqueName(clean, root.takenNames(folder, ""));
            const out = Logic.filterLook(look, groupIds);
            out.presetName = unique;
            const file = Files.fileFor(root.rootDir, folder, Logic.slug(unique));
            root.run(["mkdir", "-p", "--", file.slice(0, file.lastIndexOf("/"))], () => root.run(["test", "-e", file], taken => {
                if (taken === 0) { root.finish(false, Translation.tr("A preset with that name already exists there.")); return; }
                if (!root.writeText(file, JSON.stringify(out, null, 2))) { root.finish(false, Translation.tr("Could not save the preset.")); return; }
                root.settled(Translation.tr("Saved %1.").arg(unique));
            }));
        });
    }

    // recapture: groupIds are the groups read again from the current look, the rest stay as saved. Otherwise groupIds
    // are the groups the preset keeps, and it only drops the ones left out.
    function updatePreset(file: string, groupIds: var, recapture: bool): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        const text = info === null ? null : root.readText(file);
        const old = text === null ? null : Logic.parsePreset(text);
        if (old === null || groupIds.length === 0) { root.finish(false, Translation.tr("Could not read the preset.")); return; }
        const write = merged => {
            merged.presetName = info.name;
            if (!root.writeText(file, JSON.stringify(merged, null, 2))) { root.finish(false, Translation.tr("Could not save the preset.")); return; }
            root.settled(Translation.tr("Updated %1.").arg(info.name));
        };
        if (!recapture) { write(Logic.filterLook(old, groupIds)); return; }
        root.exportCurrent((look, reason) => {
            if (look === null) root.finish(false, reason); else write(Logic.mergeUpdate(old, look, groupIds));
        });
    }

    // Writes preset as a new file named after its presetName in folder, never over an existing one.
    function writeNew(folder: string, preset: var, message: string): void {
        const file = Files.fileFor(root.rootDir, folder, Logic.slug(preset.presetName));
        root.run(["mkdir", "-p", "--", file.slice(0, file.lastIndexOf("/"))], () => root.run(["test", "-e", file], taken => {
            if (taken === 0) { root.finish(false, Translation.tr("A preset with that name already exists there.")); return; }
            if (!root.writeText(file, JSON.stringify(preset, null, 2))) { root.finish(false, Translation.tr("Could not save the preset.")); return; }
            root.settled(message);
        }));
    }
    function duplicatePreset(file: string): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        const look = info === null ? null : root.readPreset(file);
        if (look === null) { root.finish(false, Translation.tr("Could not read the preset.")); return; }
        look.presetName = Logic.uniqueName(Translation.tr("%1 (copy)").arg(info.name), root.takenNames(info.folder, ""));
        root.writeNew(info.folder, look, Translation.tr("Saved %1.").arg(look.presetName));
    }
    // A look file from anywhere (a path the person typed, ~ allowed) becomes a preset in folder.
    function importFile(path: string, folder: string): void {
        if (!root.begin()) return;
        const full = Files.expandPath(path, Quickshell.env("HOME"));
        if (full === "" || (folder !== "" && !root.folderExists(folder))) { root.finish(false, Translation.tr("Enter the full path of a look file.")); return; }
        const text = root.readText(full);
        if (text === null) { root.finish(false, Translation.tr("Could not read %1.").arg(full)); return; }
        const preset = Logic.importLook(text, Files.stem(full));
        if (preset === null) { root.finish(false, Translation.tr("That file is not a look file with settings Presets keeps.")); return; }
        preset.presetName = Logic.uniqueName(preset.presetName, root.takenNames(folder, ""));
        root.writeNew(folder, preset, Translation.tr("Imported %1.").arg(preset.presetName));
    }

    function readPreset(file: string): var {
        const text = root.readText(file);
        return text === null ? null : Logic.parsePreset(text);
    }
    // preset: the whole file content with the edited settings; it keeps presetName, presetGroups, family and the rest.
    function saveEdited(file: string, preset: var): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        if (info === null || Logic.parsePreset(JSON.stringify(preset)) === null || !root.writeText(file, JSON.stringify(preset, null, 2))) {
            root.finish(false, Translation.tr("Could not save the preset."));
            return;
        }
        root.settled(Translation.tr("Saved changes to %1.").arg(info.name));
    }

    function renamePreset(file: string, newName: string): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        const clean = newName.trim();
        const text = info === null || clean === "" ? null : root.readText(file);
        const look = text === null ? null : Logic.parsePreset(text);
        if (look === null) { root.finish(false, Translation.tr("That name cannot be used.")); return; }
        const slugs = root.takenNames(info.folder, file).map(Logic.slug);
        if (slugs.indexOf(Logic.slug(clean)) >= 0) { root.finish(false, Translation.tr("A preset with that name already exists there.")); return; }
        look.presetName = clean;
        const target = Files.fileFor(root.rootDir, info.folder, Logic.slug(clean));
        const write = () => {
            if (!root.writeText(target, JSON.stringify(look, null, 2))) { root.finish(false, Translation.tr("Could not save the preset.")); return; }
            root.settled(Translation.tr("Renamed to %1.").arg(clean));
        };
        if (target === file) { write(); return; }
        root.moveNew(file, target, result => {
            if (result === "exists") root.finish(false, Translation.tr("A preset with that name already exists there."));
            else if (result !== "ok") root.finish(false, Translation.tr("Could not rename the preset."));
            else write();
        });
    }

    function movePreset(file: string, folder: string): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        if (info === null || (folder !== "" && !root.folderExists(folder))) { root.finish(false, Translation.tr("Could not move the preset.")); return; }
        if (info.folder === folder) { root.finish(true, ""); return; }
        const slugs = root.takenNames(folder, "").map(Logic.slug);
        if (slugs.indexOf(Logic.slug(info.name)) >= 0 || slugs.indexOf(Files.stem(file)) >= 0) { root.finish(false, Translation.tr("A preset with that name already exists there.")); return; }
        const target = Files.fileFor(root.rootDir, folder, Files.stem(file));
        root.moveNew(file, target, result => {
            if (result === "exists") root.finish(false, Translation.tr("A preset with that name already exists there."));
            else if (result !== "ok") root.finish(false, Translation.tr("Could not move the preset."));
            else root.settled(Translation.tr("Moved %1.").arg(info.name));
        });
    }

    function deletePreset(file: string): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        const rel = Files.relOf(root.rootDir, file);
        if (info === null || rel === null) { root.finish(false, Translation.tr("Could not move the preset to the trash.")); return; }
        root.toTrash(rel, Translation.tr("Could not move the preset to the trash."), Translation.tr("%1 moved to the trash.").arg(info.name));
    }

    // The preset is laid over the current look first: inir treats every setting missing from an imported file as a default.
    // groupIds: the preset's groups to apply (undefined: all of them). done(ok, text): the import's output, or the reason it failed.
    function importMerged(file: string, withWallpaper: bool, dry: bool, groupIds: var, done: var): void {
        const text = root.readText(file);
        const preset = text === null ? null : Logic.parsePreset(text);
        if (preset === null) { done(false, Translation.tr("Could not read the preset.")); return; }
        root.exportCurrent(look => {
            if (look === null) { done(false, Translation.tr("Could not read the current look.")); return; }
            const name = "apply-" + Date.now() + Files.EXT;
            const merged = root.rootDir + "/" + Files.WORK + "/" + name;
            if (!root.writeText(merged, JSON.stringify(Logic.overlay(look, preset, groupIds)))) {
                root.run(["rm", "-f", "--", merged]);
                done(false, Translation.tr("Could not write the temporary file."));
                return;
            }
            const argv = ["inir", "look", "import", merged].concat(withWallpaper ? [] : ["--no-wallpaper"], dry ? ["--dry-run"] : []);
            root.run(argv, (code, out) => {
                root.run(["rm", "-f", "--", merged]);
                if (code === 0 && !dry) root.lastApply = name;
                done(code === 0, code === 0 ? out : Files.firstLine(out));
            });
        });
    }

    // The only one here that changes the desktop: the look is imported (LookHistory restores snapshots).
    function applyPreset(file: string, withWallpaper: bool, groupIds: var): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        if (info === null) { root.finish(false, Translation.tr("Could not read the preset.")); return; }
        root.importMerged(file, withWallpaper, false, groupIds, (ok, out) => {
            if (!ok) { root.finish(false, out || Translation.tr("Could not apply the preset.")); return; }
            root.canUndo = true;
            root.applied(info.name);
            root.finish(true, Translation.tr("Applied %1.").arg(info.name));
        });
    }
    function previewApply(file: string, withWallpaper: bool, groupIds: var): void {
        if (!root.begin()) return;
        root.previewText = "";
        root.importMerged(file, withWallpaper, true, groupIds, (ok, out) => {
            if (!ok) { root.finish(false, out || Translation.tr("Could not read the changes.")); return; }
            root.previewText = out.trim() !== "" ? out.trim() : Translation.tr("Nothing would change.");
            root.finish(true, "");
        });
    }
    function exportPreset(file: string, rawPath: string): void {
        if (!root.begin()) return;
        let dest = Files.expandPath(rawPath, Directories.homePath);
        if (dest === "") { root.finish(false, Translation.tr("Use an absolute path to a file, without \"..\".")); return; }
        if (!/\.json$/i.test(dest)) dest += ".look.json";
        if (dest === file) { root.finish(false, Translation.tr("A file with that name already exists there.")); return; }
        root.run(["test", "-e", dest], existsCode => {
            if (existsCode === 0) { root.finish(false, Translation.tr("A file with that name already exists there.")); return; }
            root.run(["cp", "-n", "--", file, dest], code => {
                if (code !== 0) { root.finish(false, Translation.tr("Could not export the preset.")); return; }
                root.finish(true, Translation.tr("Exported to %1").arg(dest));
            });
        });
    }
}
