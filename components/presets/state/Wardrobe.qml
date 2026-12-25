pragma ComponentBehavior: Bound

// The presets and what can be done with them, shared by the window, the IPC calls and Day and night. It exists only
// while one of them needs it. Requests that came without the window are answered with a notification.
import QtQuick
import Quickshell
import qs.services
import "../logic/StoreLogic.js" as Files

Item {
    id: root
    readonly property alias store: store
    readonly property alias history: history
    readonly property alias trash: trash
    // The window is closed.
    property bool quiet: true
    // Requests waiting: { kind: "apply" | "file" | "next" | "previous" | "random" | "undo", name }.
    property var queue: []
    property bool answering: false
    // Nothing waits any more.
    signal idle()

    function request(kind: string, name: string): void {
        root.queue = root.queue.concat([{ kind: kind, name: name }]);
        root.work();
    }
    function work(): void {
        if (store.busy || !store.loaded) return;
        if (root.queue.length === 0) { root.idle(); return; }
        const next = root.queue[0];
        root.queue = root.queue.slice(1);
        root.answering = true;
        if (next.kind === "undo") {
            if (store.canUndo) history.undo(); else store.finish(false, Translation.tr("There is nothing to undo."));
            return;
        }
        const found = root.find(next.kind, next.name);
        if (found !== null) store.applyPreset(found.file, PresetOptions.applyWallpaper, undefined);
        else store.finish(false, next.kind === "apply" || next.kind === "file" ? Translation.tr("No preset is named %1.").arg(next.kind === "file" ? Files.stem(next.name) : next.name) : Translation.tr("There are no presets to apply here."));
    }
    function find(kind: string, name: string): var {
        if (kind === "apply") return store.byName(name);
        if (kind === "file") return store.presetAt(store.rootDir + "/" + name);
        const scope = Files.scopeOf(store.presets, store.selectedFolder);
        const names = scope.map(p => p.name);
        const last = PresetIndex.lastApplied;
        const pick = kind === "next" ? Files.nextName(names, last) : kind === "previous" ? Files.previousName(names, last) : Files.randomName(names, last, Math.random());
        return scope.find(p => p.name === pick) ?? null;
    }
    function answered(ok: bool, message: string): void {
        if (store.loaded) PresetIndex.setNames(store.presets.map(p => p.name));
        if (root.quiet && message !== "" && (root.answering || !store.loaded))
            Quickshell.execDetached(["notify-send", "-a", "Presets", "-i", "preferences-desktop-theme", ok ? Translation.tr("Presets") : Translation.tr("Presets could not do that"), message]);
        root.answering = false;
        if (!store.loaded) { root.queue = []; root.idle(); return; }
        again.restart();
    }
    // The next request starts on a turn of its own, when the one before has told everyone it is done.
    Timer { id: again; interval: 0; onTriggered: root.work() }

    PresetStore {
        id: store
        rootDir: PresetOptions.rootDir
        withWallpaper: PresetOptions.applyWallpaper
        onSelectedFolderChanged: PresetOptions.set("lastFolder", store.selectedFolder)
        onDone: (ok, message) => root.answered(ok, message)
        onApplied: name => PresetIndex.setLast(name)
        onMoved: (from, to) => ["dayPreset", "nightPreset"].forEach(key => PresetOptions.set(key, Files.followRel(PresetOptions[key], from, to)))
    }
    LookHistory { id: history; store: store }
    TrashBin { id: trash; store: store }
    Connections {
        target: PresetOptions
        function onRootDirChanged(): void { store.refresh() }
    }
    Component.onCompleted: {
        store.selectedFolder = PresetOptions.lastFolder;
        store.refresh();
    }
}
