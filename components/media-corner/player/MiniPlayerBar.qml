pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/StreamsLogic.js" as Streams

// Floating cinema Now Playing bar for external mpv playback with live IPC controls.
Rectangle {
    id: root
    implicitHeight: Math.round(StudioSkin.unit * 4.4)
    radius: StudioSkin.radiusPill
    color: StudioSkin.glass
    border.width: 1
    border.color: StudioSkin.edgeStrong

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: StudioSkin.gapMd
        anchors.rightMargin: StudioSkin.gapMd
        spacing: StudioSkin.gapMd

        StIcon { glyph: "play_circle"; color: StudioSkin.brand }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StText {
                Layout.fillWidth: true
                text: PlayerState.currentItem ? String(PlayerState.currentItem.title || "") : ""
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            StText {
                text: PlayerState.activeBackend.toUpperCase() + " · "
                    + Streams.formatClock(PlayerState.position)
                    + (PlayerState.duration > 0 ? " / " + Streams.formatClock(PlayerState.duration) : "")
                role: "micro"
                color: StudioSkin.muted
                font.family: StudioSkin.fontMono
            }
        }

        StButton {
            visible: PlayerState.activeBackend === "mpv"
            glyph: "replay_10"
            variant: "ghost"
            compact: true
            onClicked: PlayerState.sendMpv(["seek", -10, "relative"])
        }
        StButton {
            visible: PlayerState.activeBackend === "mpv"
            glyph: PlayerState.paused ? "play_arrow" : "pause"
            variant: "primary"
            compact: true
            onClicked: PlayerState.togglePause()
        }
        StButton {
            visible: PlayerState.activeBackend === "mpv"
            glyph: "forward_10"
            variant: "ghost"
            compact: true
            onClicked: PlayerState.sendMpv(["seek", 10, "relative"])
        }
        StButton {
            visible: PlayerState.activeBackend === "mpv"
            glyph: "fullscreen"
            variant: "ghost"
            compact: true
            onClicked: PlayerState.sendMpv(["cycle", "fullscreen"])
        }
        StButton {
            glyph: "stop"
            variant: "danger"
            compact: true
            onClicked: PlayerState.stopPlayback(true)
        }
    }
}
