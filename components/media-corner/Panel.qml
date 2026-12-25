pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "shell"
import "state"
import "ui"

// Media Corner: a home cinema in a window of its own, or over the whole screen on a television. Nothing is built, asked
// or run while it is closed.
Scope {
    id: root

    LazyLoader {
        active: Corner.open && Corner.ready
        FloatingWindow {
            id: win
            // The compositor's own handle of this window: it is the one that can cover the whole screen everywhere.
            readonly property var handle: ToplevelManager.toplevels.values.find(t => t.title === win.title) ?? null
            function fit(): void { if (win.handle && win.handle.fullscreen !== Corner.tv) win.handle.fullscreen = Corner.tv }
            onHandleChanged: win.fit()
            title: "Media Corner"
            implicitWidth: 1320
            implicitHeight: 830
            minimumSize: Qt.size(960, 600)
            color: Skin.room
            Connections { target: Corner; function onTvChanged(): void { win.fit() } }
            onVisibleChanged: if (!visible) Corner.open = false
            Shell { anchors.fill: parent; focus: true; onCloseAsked: leave.restart() }
        }
    }
    // The window goes on the next turn, never inside the click that asked for it.
    Timer { id: leave; interval: 0; onTriggered: Corner.open = false }

    /// Media Corner: films, series, anime, manga, books and channels, in a window or on the TV.
    ///
    /// ```kdl
    /// Mod+Shift+M { spawn "inir" "media-corner" "toggle"; }
    /// ```
    IpcHandler {
        target: "media-corner"
        /// Open or close it
        function toggle(): void { Corner.open = !Corner.open }
        /// Open it
        function open(): void { Corner.open = true }
        /// Close it
        function close(): void { Corner.open = false }
        /// Open it over the whole screen, for a TV and the arrow keys
        function tv(): void { Corner.openOnTv() }
        /// Open it searching for a title
        function search(text: string): void { Corner.open = true; Corner.search(text) }
        /// Open it on a place: home, movies, series, anime, read, live, new, week, surprise, mine, settings
        function go(place: string): void {
            const places = ["home", "movies", "series", "anime", "read", "live", "new", "week", "surprise", "mine", "settings"]
            if (places.indexOf(place) < 0) return
            Corner.open = true
            Corner.go(place)
        }
        /// Pause what is playing
        function pause(): void { if (!PlayerState.paused) PlayerState.togglePause() }
        /// Go on with what is paused
        function resume(): void { if (PlayerState.paused) PlayerState.togglePause() }
        /// Pause or go on
        function togglePause(): void { PlayerState.togglePause() }
        /// Stop what is playing, keeping where it was
        function stop(): void { PlayerState.stopPlayback(true) }
        /// Play what ani-cli found, as JSON. It is what its button uses; false when Media Corner cannot take it
        function play(request: string): bool { return PlayerState.playFromCli(request) }
        /// Go to a point, in seconds, of what is playing
        function seek(seconds: real): void { PlayerState.seekTo(seconds) }
    }
}
