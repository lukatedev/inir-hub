pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../player"
import "../reader"

// Full-width Media Corner shell:
// - Auto-hidden Liquid Glass Sidebar (z: 62) that blurs the entire app behind it via GPU MultiEffect
// - Global CardShowcaseOverlay (z: 48) so 3D flipped cards & open 3D Books/Mangas float above EVERYTHING
Rectangle {
    id: root
    color: StudioSkin.canvas
    focus: true
    signal closeRequested()

    readonly property bool blurBackground: MediaOptions.sidebarOpen && MediaOptions.perfGlassEffects && MediaOptions.glassBlur > 0.01

    Connections {
        target: MediaOptions
        function onThemeTransitionRequested(headline: string, subline: string, applyFn: var): void {
            transitionVeil.trigger(headline, subline, applyFn)
        }
    }

    Keys.onPressed: event => {
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
            topBar.focusSearch(); event.accepted = true
        } else if (event.key === Qt.Key_Slash && !MediaOptions.profileGateVisible && !PlayerState.builtinOpen) {
            topBar.focusSearch(); event.accepted = true
        } else if (event.key === Qt.Key_Tab && !MediaOptions.profileGateVisible && !PlayerState.builtinOpen && !ReaderState.open) {
            SoundEffects.playNav()
            MediaOptions.closeShowcase()
            MediaOptions.sidebarOpen = !MediaOptions.sidebarOpen
            event.accepted = true
        } else if (((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Left) || event.key === Qt.Key_Back) {
            if (MediaOptions.goBack()) { SoundEffects.playBack(); event.accepted = true }
        } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Right) {
            if (MediaOptions.goForward()) { SoundEffects.playNav(); event.accepted = true }
        }
    }

    Keys.onEscapePressed: {
        SoundEffects.playBack()
        if (MediaOptions.showcaseItem !== null) { MediaOptions.closeShowcase(); return }
        if (MediaOptions.sidebarOpen) { MediaOptions.sidebarOpen = false; return }
        if (PlayerState.builtinOpen) { PlayerState.stopPlayback(true); return }
        if (ReaderState.open) { ReaderState.close(); return }
        if (MediaOptions.watchSheetOpen) { MediaOptions.watchSheetOpen = false; return }
        if (MediaOptions.profileDrawerOpen) { MediaOptions.profileDrawerOpen = false; return }
        if (MediaOptions.notificationsOpen) { MediaOptions.notificationsOpen = false; return }
        if (MediaOptions.profileGateVisible) { MediaOptions.profileGateVisible = false; return }
        if (MediaOptions.canGoBack) { MediaOptions.goBack(); return }
        if (MediaOptions.place !== "home") { MediaOptions.navigate("home"); return }
        root.closeRequested()
    }

    // Full-width content canvas (blurs cleanly when the Liquid Glass Sidebar is open!)
    Item {
        id: appCanvas
        anchors.fill: parent
        z: 10
        visible: !MediaOptions.profileGateVisible && !PlayerState.builtinOpen && !ReaderState.open
        layer.enabled: root.blurBackground
        layer.smooth: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: MediaOptions.glassBlur
            blurMax: 32
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            TopNavBar { id: topBar; Layout.fillWidth: true }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Loader { anchors.fill: parent; active: MediaOptions.place === "home"; sourceComponent: Component { HomeView {} } }
                Loader { anchors.fill: parent; active: MediaOptions.place === "continue"; sourceComponent: Component { ContinueView {} } }
                Loader { anchors.fill: parent; active: MediaOptions.place === "genres"; sourceComponent: Component { GenresView {} } }
                Loader {
                    anchors.fill: parent
                    active: MediaOptions.place === "movies" || MediaOptions.place === "anime"
                        || MediaOptions.place === "manga" || MediaOptions.place === "books"
                        || MediaOptions.place === "mylist"
                    sourceComponent: Component { CatalogView { section: MediaOptions.place } }
                }
                Loader { anchors.fill: parent; active: MediaOptions.place === "live"; sourceComponent: Component { PlatformsView {} } }
                Loader { anchors.fill: parent; active: MediaOptions.place === "search"; sourceComponent: Component { SearchView {} } }
                Loader { anchors.fill: parent; active: MediaOptions.place === "detail" && MediaOptions.activeDetail !== null; sourceComponent: Component { DetailView {} } }
                Loader { anchors.fill: parent; active: MediaOptions.place === "settings"; sourceComponent: Component { SettingsView {} } }
            }
        }
    }

    // Floating Now Playing bar (external mpv)
    Loader {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: StudioSkin.gapMd
        z: 40
        active: PlayerState.active && !PlayerState.builtinOpen && !MediaOptions.profileGateVisible
        sourceComponent: Component { MiniPlayerBar {} }
    }

    // Global 3D Card & Open-Book/Manga Showcase Portal (ALWAYS above every view, never clipped!)
    CardShowcaseOverlay {}

    // Stream & Player Picker Sheet
    Loader { anchors.fill: parent; z: 50; active: MediaOptions.watchSheetOpen; sourceComponent: Component { WatchPickerSheet {} } }

    // Clean Slide-Over Drawers
    ProfileDrawer {}
    NotificationDrawer {}

    // Auto-hidden Liquid Glass Sidebar Overlay (blurs everything behind it!)
    FloatingPillRail {}

    // Full-screen Built-in Video Player & Manga/Book Readers
    Loader { anchors.fill: parent; z: 70; active: PlayerState.builtinOpen; sourceComponent: Component { BuiltinPlayerView {} } }
    Loader { anchors.fill: parent; z: 75; active: ReaderState.open && ReaderState.readerKind === "manga"; sourceComponent: Component { MangaReaderView {} } }
    Loader { anchors.fill: parent; z: 75; active: ReaderState.open && ReaderState.readerKind === "book"; sourceComponent: Component { BookReaderView {} } }

    // Profile Gate + Onboarding
    Loader { anchors.fill: parent; z: 90; active: MediaOptions.profileGateVisible; sourceComponent: Component { ProfileGate {} } }

    // Lush Theme / Layout / Preset Transition Curtain
    ThemeTransitionVeil { id: transitionVeil }
}
