import QtQuick
import QtMultimedia
import Quickshell.Io
import "../ui"
import "../state"

// The lamp comes on: the corner is drawn, the beam opens from it and becomes the screen. Any key or click skips it.
Item {
    id: root

    signal done()

    Rectangle { id: dark; anchors.fill: parent; color: Skin.room }
    TapHandler { onTapped: root.done() }

    Item {
        id: sign
        anchors.centerIn: parent
        width: mark.width + Skin.px(26) + name.implicitWidth
        height: mark.height
        Mark { id: mark; size: Skin.px(108); frame: 0; beam: 0 }
        Item {
            x: mark.width + Skin.px(26)
            width: name.implicitWidth * reveal
            height: parent.height
            clip: true
            property real reveal: 0
            id: window
            Txt { id: name; role: "display"; size: 84; text: "Media Corner"; elide: Text.ElideNone; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    // The beam, growing from its own middle until it fills the room.
    Mark {
        id: flood
        size: Skin.px(108)
        x: sign.x; y: sign.y
        frame: 0
        visible: zoom.xScale > 1
        transform: Scale { id: zoom; origin.x: flood.size * 0.587; origin.y: flood.size * 0.66; yScale: xScale }
    }

    SequentialAnimation {
        id: play
        NumberAnimation { target: mark; property: "frame"; from: 0; to: 1; duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: Skin.travel }
        ParallelAnimation {
            NumberAnimation { target: mark; property: "beam"; from: 0; to: 1; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Skin.arrive }
            NumberAnimation { target: window; property: "reveal"; from: 0; to: 1; duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: Skin.arrive }
        }
        PauseAnimation { duration: 260 }
        ParallelAnimation {
            NumberAnimation { target: zoom; property: "xScale"; from: 1; to: (root.width + root.height) / flood.size * 6; duration: 520; easing.type: Easing.InQuart }
            ColorAnimation { target: flood; property: "light"; to: Skin.screen; duration: 520; easing.type: Easing.InQuad }
        }
        ScriptAction { script: { sign.visible = false; dark.visible = false } }
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 320; easing.type: Easing.OutCubic }
        ScriptAction { script: root.done() }
    }

    SoundEffect {
        id: sound
        volume: 0.55
        onStatusChanged: if (status === SoundEffect.Ready) root._begin()
    }
    Process {
        running: Corner.introSound
        command: ["python3", Corner.scriptPath("make_sound.py")]
        stdout: StdioCollector { onStreamFinished: { const path = text.trim(); if (path) sound.source = "file://" + path } }
    }
    // The picture waits a moment for its sound, never longer.
    Timer { interval: Corner.introSound ? 450 : 60; running: true; onTriggered: root._begin() }
    function _begin(): void {
        if (play.running) return
        if (sound.status === SoundEffect.Ready) sound.play()
        play.start()
    }
}
