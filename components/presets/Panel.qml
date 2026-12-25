pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "skin"
import "state"
import "views"

Scope {
    id: root
    property bool opened: false
    // The window or something asked for over IPC or by Day and night needs the presets. They go only once the window is
    // destroyed, so nothing in it loses them while it closes.
    property bool needed: false
    property bool windowAlive: false
    onOpenedChanged: if (root.opened) root.needed = true; else release.restart()

    function ask(kind: string, name: string): void {
        root.needed = true;
        core.item.request(kind, name);
    }

    LazyLoader {
        id: core
        active: root.needed
        component: Wardrobe {
            quiet: !root.opened
            onIdle: release.restart()
        }
    }
    Timer {
        id: release
        interval: 0
        onTriggered: if (!root.opened && !root.windowAlive && core.item && !core.item.store.busy && core.item.queue.length === 0) root.needed = false
    }

    LazyLoader {
        active: PresetOptions.dayNight
        component: DayNight { onWanted: rel => root.ask("file", rel) }
    }

    LazyLoader {
        active: root.opened && core.item !== null
        component: FloatingWindow {
            title: Translation.tr("Presets")
            visible: true
            color: PrSkin.page
            implicitWidth: Math.round(PrSkin.body * 84)
            implicitHeight: Math.round(PrSkin.body * 50)
            minimumSize: Qt.size(Math.round(PrSkin.body * 24), Math.round(PrSkin.body * 24))
            onClosed: root.opened = false
            Component.onCompleted: root.windowAlive = true
            Component.onDestruction: { root.windowAlive = false; release.restart(); }
            PresetsBody {
                anchors.fill: parent
                wardrobe: core.item
                onCloseRequested: root.opened = false
            }
        }
    }

    /// Presets: save the look of the desktop and apply it again.
    ///
    /// ```kdl
    /// Mod+Shift+P { spawn "inir" "presets" "toggle"; }
    /// ```
    IpcHandler {
        target: "presets"
        /// Open the window, or close it when it is open
        function toggle(): void { root.opened = !root.opened }
        /// Open the window
        function open(): void { root.opened = true }
        /// Close the window
        function close(): void { root.opened = false }
        /// Apply the preset with this name, without opening the window
        function apply(name: string): void { root.ask("apply", name) }
        /// Apply the preset after the last one applied, by name, in the folder chosen in the window (every folder when it shows All presets)
        function next(): void { root.ask("next", "") }
        /// Apply the preset before the last one applied, in the same folder as next
        function previous(): void { root.ask("previous", "") }
        /// Apply a random preset, not the last one applied, from the same folder as next
        function random(): void { root.ask("random", "") }
        /// Bring back the look from before the last preset applied
        function undo(): void { root.ask("undo", "") }
        /// The names of the presets, one per line, as they were last read
        function list(): string { return PresetIndex.readNames().join("\n") }
    }
}
