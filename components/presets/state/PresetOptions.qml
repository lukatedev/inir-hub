pragma Singleton
pragma ComponentBehavior: Bound

// Presets' own options, in ~/.config/inir/plugins/presets.json.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import "../logic/StoreLogic.js" as Store

Singleton {
    id: root
    property alias root: adapter.root
    property alias lastFolder: adapter.lastFolder
    property alias applyWallpaper: adapter.applyWallpaper
    // Day and night: off until the person turns it on. The presets are paths inside the presets folder, the times HH:MM.
    property alias dayNight: adapter.dayNight
    property alias dayPreset: adapter.dayPreset
    property alias nightPreset: adapter.nightPreset
    property alias dayStart: adapter.dayStart
    property alias nightStart: adapter.nightStart
    // Where the presets live: the chosen absolute folder, or ~/.local/share/inir-presets.
    readonly property string defaultRoot: Quickshell.env("HOME") + "/.local/share/inir-presets"
    readonly property string rootDir: Store.validRoot(adapter.root) ? adapter.root : root.defaultRoot
    // A folder was set by hand that cannot be used: the window says so instead of using the default quietly.
    readonly property bool rootInvalid: adapter.root !== "" && !Store.validRoot(adapter.root)

    function set(name: string, value: var): void {
        if (adapter[name] !== value) adapter[name] = value;
    }

    FileView {
        id: file
        path: Directories.pluginFile("presets")
        printErrors: false
        onAdapterUpdated: file.writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) file.writeAdapter(); }
        JsonAdapter {
            id: adapter
            property string root: ""
            property string lastFolder: ""
            property bool applyWallpaper: true
            property bool dayNight: false
            property string dayPreset: ""
            property string nightPreset: ""
            property string dayStart: "07:00"
            property string nightStart: "19:00"
        }
    }
}
