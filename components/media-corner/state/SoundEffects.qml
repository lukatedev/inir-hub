pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

// Netflix-style tactile UI sound engine (nav tick, select chime, back pulse).
// Generates tiny cached WAVs once and stays silent unless enabled and window is open.
Singleton {
    id: root

    property string navUrl: ""
    property string selectUrl: ""
    property string backUrl: ""
    property real lastTickAt: 0

    readonly property bool enabled: MediaOptions.open && MediaOptions.soundEffects && !MediaOptions.a11yReduceMotion

    function playNav(): void {
        if (!root.enabled || !root.navUrl) return
        const now = Date.now()
        if (now - root.lastTickAt < 45) return
        root.lastTickAt = now
        navSfx.play()
    }

    function playSelect(): void {
        if (!root.enabled || !root.selectUrl) return
        selectSfx.play()
    }

    function playBack(): void {
        if (!root.enabled || !root.backUrl) return
        backSfx.play()
    }

    SoundEffect {
        id: navSfx
        source: root.navUrl
        volume: MediaOptions.soundVolume
    }
    SoundEffect {
        id: selectSfx
        source: root.selectUrl
        volume: MediaOptions.soundVolume
    }
    SoundEffect {
        id: backSfx
        source: root.backUrl
        volume: MediaOptions.soundVolume
    }

    Process {
        id: genProc
        command: ["python3", MediaOptions.scriptPath("sfx_gen.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.nav) root.navUrl = data.nav
                    if (data.select) root.selectUrl = data.select
                    if (data.back) root.backUrl = data.back
                } catch (e) {}
            }
        }
    }

    Connections {
        target: MediaOptions
        function onOpenChanged(): void {
            if (MediaOptions.open && !root.navUrl && !genProc.running) genProc.running = true
            else if (!MediaOptions.open) genProc.running = false
        }
    }
}
