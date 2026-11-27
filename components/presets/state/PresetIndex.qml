pragma Singleton
pragma ComponentBehavior: Bound

// What Presets remembers between openings, in presets-index.json under the shell's state folder: the names it read the
// last time its window was open (for `inir presets list` while it is closed) and the preset applied last (for next).
// It is read when first asked and written only while the window is open.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

Singleton {
    id: root
    property alias names: adapter.names
    property alias lastApplied: adapter.lastApplied

    // The names as the file holds them now: read on the spot, so the first IPC call after the shell starts has them.
    function readNames(): var {
        try {
            const saved = JSON.parse(file.text());
            return Array.isArray(saved.names) ? saved.names.filter(n => typeof n === "string") : [];
        } catch (e) {
            return [];
        }
    }
    function setNames(list: var): void {
        if (JSON.stringify(list) !== JSON.stringify(adapter.names)) adapter.names = list;
    }
    function setLast(name: string): void {
        if (adapter.lastApplied !== name) adapter.lastApplied = name;
    }

    FileView {
        id: file
        path: Directories.stateUserPath + "/presets-index.json"
        blockLoading: true
        printErrors: false
        onAdapterUpdated: file.writeAdapter()
        JsonAdapter {
            id: adapter
            property list<string> names: []
            property string lastApplied: ""
        }
    }
}
