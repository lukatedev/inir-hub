pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "skin"
import "state"
import "views"

// Media Corner: standalone cinema streaming, live video, manga and book platform for every iNiR family.
// Nothing is built or runs while the window is closed.
Scope {
    id: root

    LazyLoader {
        active: MediaOptions.open
        component: FloatingWindow {
            id: win
            title: Translation.tr("Media Corner")
            visible: true
            color: StudioSkin.canvas
            implicitWidth: Math.round(StudioSkin.unit * 84)
            implicitHeight: Math.round(StudioSkin.unit * 54)
            minimumSize: Qt.size(Math.round(StudioSkin.unit * 42), Math.round(StudioSkin.unit * 30))
            onClosed: MediaOptions.open = false

            readonly property var niriWindow: (NiriService.windows ?? []).find(w => w.title === win.title && w.pid === Quickshell.processId) ?? null
            property bool focusedOnce: false
            onNiriWindowChanged: if (win.niriWindow && !win.focusedOnce) {
                win.focusedOnce = true
                NiriService.focusWindow(win.niriWindow.id)
            }
            onVisibleChanged: if (!win.visible) win.focusedOnce = false

            StudioBody {
                anchors.fill: parent
                onCloseRequested: MediaOptions.open = false
            }
        }
    }

    /// Media Corner: cinema streaming, live channels, manga and books with profiles and local recommendations.
    ///
    /// ```kdl
    /// Mod+Shift+M { spawn "inir" "media-corner" "toggle"; }
    /// ```
    IpcHandler {
        target: "media-corner"
        /// Open or close Media Corner
        function toggle(): void { MediaOptions.open = !MediaOptions.open }
        /// Open Media Corner
        function open(): void { MediaOptions.open = true }
        /// Close Media Corner and stop playback
        function close(): void { MediaOptions.open = false }
        /// Open Media Corner searching across movies, series, anime, manga, books and local sources
        function search(text: string): void {
            MediaOptions.open = true
            MediaOptions.profileGateVisible = false
            MediaOptions.openSearch(text)
        }
        /// Navigate directly to a section: home, continue, genres, movies, anime, live, manga, books, mylist, settings
        function go(place: string): void {
            const allowed = ["home", "continue", "genres", "movies", "anime", "live", "manga", "books", "mylist", "settings", "sources", "customize"]
            if (allowed.indexOf(place) === -1) return
            MediaOptions.open = true
            MediaOptions.profileGateVisible = false
            MediaOptions.navigate(place)
        }
        /// Switch to a profile by name or id
        function profile(nameOrId: string): void {
            const match = ProfileStore.profiles.find(p => p.id === nameOrId || String(p.name).toLowerCase() === String(nameOrId).toLowerCase())
            if (match) ProfileStore.selectProfile(match.id)
            MediaOptions.open = true
        }
        /// Pause or resume current video playback
        function togglePause(): void { PlayerState.togglePause() }
        /// Seek current playback to a position in seconds
        function seek(seconds: real): void { PlayerState.seekTo(seconds) }
        /// Stop current video playback and save progress
        function stop(): void { PlayerState.stopPlayback(true) }
    }
}
