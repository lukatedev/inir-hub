pragma ComponentBehavior: Bound
import QtQuick
import QtMultimedia
import qs.services
import "../skin"
import "../state"

// Inline live trailer preview player for Hero & Detail surfaces (auto-plays after dwell delay with sound toggle).
Item {
    id: root
    property string trailerId: ""
    property string previewTitle: ""
    property bool active: false
    property int dwellMs: 2400

    readonly property string wantKey: {
        const cleanId = String(root.trailerId || "").trim()
        const cleanTitle = String(root.previewTitle || "").trim()
        return cleanId.length >= 6 ? ("id:" + cleanId) : (cleanTitle.length > 0 ? ("q:" + cleanTitle.toLowerCase()) : "")
    }
    readonly property bool matched: root.wantKey.length > 0 && PreviewState.activeKey === root.wantKey
    readonly property bool playingNow: root.active && root.matched
        && PreviewState.resolvedUrl.length > 0 && videoMedia.playbackState === MediaPlayer.PlayingState

    function schedule(): void {
        dwellTimer.stop()
        if (root.active && root.wantKey.length > 0 && MediaOptions.autoPreview && MediaOptions.perfAnimations) {
            dwellTimer.restart()
        } else if (!root.active && root.matched) {
            PreviewState.clear()
        }
    }

    Component.onCompleted: root.schedule()
    onWantKeyChanged: root.schedule()
    onActiveChanged: root.schedule()
    Component.onDestruction: {
        dwellTimer.stop()
        if (root.matched) PreviewState.clear()
    }

    Timer {
        id: dwellTimer
        interval: root.dwellMs
        repeat: false
        onTriggered: if (root.active && root.wantKey.length > 0) PreviewState.requestPreview(root.trailerId, root.previewTitle)
    }

    MediaPlayer {
        id: videoMedia
        source: (root.active && root.matched && MediaOptions.open && !PlayerState.builtinOpen)
            ? PreviewState.resolvedUrl : ""
        autoPlay: true
        loops: MediaPlayer.Infinite
        videoOutput: prevOut
        audioOutput: AudioOutput { volume: PreviewState.muted ? 0.0 : 0.45 }
        onSourceChanged: if (source.toString().length > 0) play()
    }

    VideoOutput {
        id: prevOut
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        opacity: root.playingNow ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: StudioSkin.animSlow } }
    }

    // Floating status / mute pill while preview is loading or live
    Row {
        visible: root.active && root.matched && (PreviewState.resolving || root.playingNow)
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: StudioSkin.padPage
        z: 15
        spacing: StudioSkin.gapXs

        StBadge {
            text: root.playingNow ? Translation.tr("LIVE PREVIEW") : Translation.tr("Loading preview…")
            tone: root.playingNow ? "brand" : "neutral"
        }

        StButton {
            visible: root.playingNow
            glyph: PreviewState.muted ? "volume_off" : "volume_up"
            variant: "hero"
            compact: true
            onClicked: PreviewState.muted = !PreviewState.muted
        }
    }
}
