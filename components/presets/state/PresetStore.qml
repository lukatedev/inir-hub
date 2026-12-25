pragma ComponentBehavior: Bound

// The presets folder: what is in it and every change to it. Each change is one command run with an argument list
// (mkdir, mv, rm, find, test, inir look ...) or one small file written; the list is read again afterwards.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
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
    // The look on the desktop as last read by readCurrent, null before; differs is how many settings each preset would
    // change on it, by file (0: it is on now). withWallpaper: whether a wallpaper that is not the preset's counts.
    property var currentLook: null
    property bool readingLook: false
    property bool lookFailed: false
    property var differs: ({})
    property bool withWallpaper: true
    // The name of the file the last apply imported, "" for none: inir's snapshot from before it names it.
    readonly property string lastApply: PresetIndex.lastImport
    readonly property bool canUndo: root.lastApply !== ""

    signal done(bool ok, string message)
    signal groupsReady(var ids)
    signal applied(string name)
    // The desktop was changed from here.
    signal lookChanged()
    // A preset or a folder has another path inside the presets folder now.
    signal moved(string from, string to)

    onCurrentLookChanged: root.compare()
    onPresetsChanged: root.compare()
    onWithWallpaperChanged: root.compare()
    function compare(): void {
        const out = {};
        if (root.currentLook !== null)
            root.presets.forEach(p => out[p.file] = Logic.changes(root.currentLook, p.look, p.groups, root.withWallpaper).length);
        root.differs = out;
    }
    function readCurrent(): void {
        if (root.readingLook) return;
        root.readingLook = true;
        root.exportCurrent(look => {
            root.readingLook = false;
            root.lookFailed = look === null;
            if (look !== null) root.currentLook = look;
        });
    }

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

    // One file at a time, read synchronously.
    FileView {
        id: io
        property bool failed: false
        blockLoading: true
        printErrors: false
        onLoadFailed: failed = true
    }
    function readText(path: string): var {
        io.failed = false;
        io.path = "";
        io.path = path;
        if (io.failed) return null;
        try { return io.text(); } catch (e) { return null; }
    }
    function writeText(path: string, text: string): bool {
        const file = writers.createObject(root, { path: path });
        file.setText(text);
        const saved = !file.failed;
        file.destroy();
        return saved;
    }
    // A new one for each file: a FileView skips a write whose text it already holds, also after its path changed.
    Component {
        id: writers
        FileView {
            property bool failed: false
            preload: false
            blockWrites: true
            printErrors: false
            onSaveFailed: failed = true
        }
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

    // The palette of a preset saved before cards had one: its own custom theme, or the shell theme it names.
    function themeColours(look: var): var {
        const appearance = look.config.appearance ?? {};
        if (appearance.theme === "custom") return appearance.customTheme ?? null;
        const known = ThemePresets.presets.find(t => t.id === appearance.theme);
        return known && typeof known.colors === "object" ? known.colors : null;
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
            made: typeof look.made === "string" ? look.made : "",
            pinned: look.presetPinned === true,
            wallpaper: Logic.wallpaperOf(look),
            edges: Logic.edges(look),
            swatch: Logic.savedSwatch(look) ?? Logic.swatchFrom(root.themeColours(look)),
            look: look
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
            entries.sort(Files.byPinned);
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
            if (look !== null) root.currentLook = look;
            root.groupsReady(look === null ? [] : Logic.groupsPresent(look));
        });
    }
    // The colours on screen now, kept in a preset that holds the theme, for its card.
    function paint(preset: var, groupIds: var): void {
        const swatch = Logic.swatchFrom(Appearance.m3colors);
        if (groupIds.indexOf("theme") >= 0 && swatch !== null) preset.presetSwatch = swatch;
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
            root.moved(from, clean);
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
            root.paint(out, groupIds);
            root.writeNew(folder, out, Translation.tr("Saved %1.").arg(unique));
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
            if (look === null) { root.finish(false, reason); return; }
            const merged = Logic.mergeUpdate(old, look, groupIds);
            root.paint(merged, groupIds);
            write(merged);
            root.currentLook = look;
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
        delete look.presetPinned;
        root.writeNew(info.folder, look, Translation.tr("Saved %1.").arg(look.presetName));
    }
    // Look files from anywhere (full paths) become presets in folder, one after another; what could not be read is named.
    function importFiles(paths: var, folder: string): void {
        if (!root.begin()) return;
        const names = [];
        const bad = [];
        const queue = paths.slice();
        const taken = root.takenNames(folder, "");
        const next = () => {
            if (queue.length === 0) {
                const message = bad.length > 0 && names.length > 0 ? Translation.tr("Imported %1. Could not read %2.").arg(names.join(", ")).arg(bad.join(", "))
                    : bad.length > 0 ? Translation.tr("Not a look file Presets can read: %1").arg(bad.join(", "))
                    : names.length === 1 ? Translation.tr("Imported %1.").arg(names[0]) : Translation.tr("Imported %1 presets.").arg(names.length);
                root.reload(() => root.finish(bad.length === 0, message));
                return;
            }
            const path = queue.shift();
            const text = path === "" ? null : root.readText(path);
            const preset = text === null ? null : Logic.importLook(text, Files.stem(path));
            if (preset === null) { bad.push(Files.baseName(path)); next(); return; }
            preset.presetName = Logic.uniqueName(preset.presetName, taken);
            const file = Files.fileFor(root.rootDir, folder, Logic.slug(preset.presetName));
            taken.push(preset.presetName, Files.stem(file));
            root.run(["test", "-e", file], there => {
                if (there !== 0 && root.writeText(file, JSON.stringify(preset, null, 2))) names.push(preset.presetName); else bad.push(Files.baseName(path));
                next();
            });
        };
        next();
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

    function setPinned(file: string, on: bool): void {
        if (!root.begin()) return;
        const look = root.readPreset(file);
        if (look === null) { root.finish(false, Translation.tr("Could not read the preset.")); return; }
        if (on) look.presetPinned = true; else delete look.presetPinned;
        if (!root.writeText(file, JSON.stringify(look, null, 2))) { root.finish(false, Translation.tr("Could not save the preset.")); return; }
        root.settled("");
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
            else { root.moved(Files.relOf(root.rootDir, file), Files.relOf(root.rootDir, target)); write(); }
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
            else {
                root.moved(Files.relOf(root.rootDir, file), Files.relOf(root.rootDir, target));
                root.settled(Translation.tr("Moved %1.").arg(info.name));
            }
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
    // groupIds: the preset's groups to apply (undefined: all of them). done(ok, reason).
    function importMerged(file: string, withWallpaper: bool, groupIds: var, done: var): void {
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
            const argv = ["inir", "look", "import", merged].concat(withWallpaper ? [] : ["--no-wallpaper"]);
            root.run(argv, (code, out) => {
                root.run(["rm", "-f", "--", merged]);
                if (code === 0) PresetIndex.setImport(name);
                done(code === 0, Files.firstLine(out));
            });
        });
    }

    // The only one here that changes the desktop: the look is imported (LookHistory restores snapshots).
    function applyPreset(file: string, withWallpaper: bool, groupIds: var): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        if (info === null) { root.finish(false, Translation.tr("Could not read the preset.")); return; }
        root.importMerged(file, withWallpaper, groupIds, (ok, out) => {
            if (!ok) { root.finish(false, out || Translation.tr("Could not apply the preset.")); return; }
            root.applied(info.name);
            root.lookChanged();
            root.finish(true, Translation.tr("Applied %1.").arg(info.name));
        });
    }
    // A copy of the preset in the folder dir. forOthers: without the settings that name files under home, and unpinned.
    function exportPreset(file: string, dir: string, forOthers: bool): void {
        if (!root.begin()) return;
        const info = root.presetAt(file);
        const look = root.readPreset(file);
        const home = Quickshell.env("HOME");
        const folder = Files.expandPath(dir, home);
        if (info === null || look === null) { root.finish(false, Translation.tr("Could not read the preset.")); return; }
        if (folder === "") { root.finish(false, Translation.tr("Use a full path that starts with / or ~.")); return; }
        const dest = folder + "/" + Logic.slug(info.name) + Files.EXT;
        const out = forOthers ? Logic.shareable(look, home).preset : look;
        root.run(["test", "-d", folder], isDir => root.run(["test", "-e", dest], taken => {
            if (isDir !== 0) root.finish(false, Translation.tr("There is no folder %1.").arg(folder));
            else if (taken === 0) root.finish(false, Translation.tr("%1 already exists.").arg(dest));
            else if (!root.writeText(dest, JSON.stringify(out, null, 2))) root.finish(false, Translation.tr("Could not write %1.").arg(dest));
            else root.finish(true, Translation.tr("Exported to %1").arg(dest));
        }));
    }
}
