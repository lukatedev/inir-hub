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
    // What IPC asked for: "apply" with pendingApply as the name, "next" or "random".
    property string pendingKind: ""
    property string pendingApply: ""

    function ask(kind: string, name: string): void {
        root.pendingApply = name;
        root.pendingKind = kind;
        root.opened = true;
    }

    // Cleared on the next turn: clearing inside the change that delivered the name loops the binding.
    Timer { id: clearRequest; interval: 0; onTriggered: { root.pendingKind = ""; root.pendingApply = ""; } }

    LazyLoader {
        active: root.opened
        component: FloatingWindow {
            title: Translation.tr("Presets")
            visible: true
            color: PrSkin.page
            implicitWidth: Math.round(PrSkin.body * 72)
            implicitHeight: Math.round(PrSkin.body * 42)
            minimumSize: Qt.size(Math.round(PrSkin.body * 24), Math.round(PrSkin.body * 24))
            onClosed: root.opened = false
            PresetsBody {
                anchors.fill: parent
                requestedKind: root.pendingKind
                requestedName: root.pendingApply
                onRequestHandled: clearRequest.restart()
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
        /// Open the window and apply the preset with this name
        function apply(name: string): void { root.ask("apply", name) }
        /// Open the window and apply the preset after the last one applied, by name, in the folder chosen in the window (every folder when it shows All presets)
        function next(): void { root.ask("next", "") }
        /// Open the window and apply a random preset (not the last one applied) from the folder chosen in the window (every folder when it shows All presets)
        function random(): void { root.ask("random", "") }
        /// The names of the presets, one per line, as the window read them the last time it was open
        function list(): string { return PresetIndex.readNames().join("\n") }
    }
}
