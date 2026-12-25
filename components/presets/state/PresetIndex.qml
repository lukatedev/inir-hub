pragma Singleton
pragma ComponentBehavior: Bound

// What Presets remembers between openings, in presets-index.json under the shell's state folder: the names it read last
// (for `inir presets list`), the preset applied last (for next and previous), the file that apply imported (for undo),
// and the half of the day it last changed the look for ("day", "night" or "").

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

Singleton {
    id: root
    property alias names: adapter.names
    property alias lastApplied: adapter.lastApplied
    property alias lastImport: adapter.lastImport
    property alias slot: adapter.slot
    property bool ready: false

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
    function setImport(name: string): void {
        if (adapter.lastImport !== name) adapter.lastImport = name;
    }
    function setSlot(name: string): void {
        if (adapter.slot !== name) adapter.slot = name;
    }
    function setLast(name: string): void {
        if (adapter.lastApplied !== name) adapter.lastApplied = name;
    }

    FileView {
        id: file
        path: Directories.stateUserPath + "/presets-index.json"
        blockLoading: true
        printErrors: false
        onLoaded: root.ready = true
        onLoadFailed: root.ready = true
        onAdapterUpdated: file.writeAdapter()
        JsonAdapter {
            id: adapter
            property list<string> names: []
            property string lastApplied: ""
            property string lastImport: ""
            property string slot: ""
        }
    }
}
