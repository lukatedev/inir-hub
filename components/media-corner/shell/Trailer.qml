import QtQuick
import QtMultimedia

// A trailer over its picture. It shows itself when the first frame is up, and leaves the picture when it ends.
Item {
    id: root

    property string url: ""
    property bool playing: true
    property bool muted: true
    readonly property bool showing: player.playbackState !== MediaPlayer.StoppedState && player.position > 0
    signal ended()

    opacity: showing ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 600 } }

    MediaPlayer {
        id: player
        source: root.url
        videoOutput: out
        audioOutput: AudioOutput { muted: root.muted; volume: 0.6 }
        onSourceChanged: root.sync()
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) root.ended()
        onErrorOccurred: root.ended()
    }
    VideoOutput {
        id: out
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }
    function sync(): void {
        if (!root.url) return
        if (root.playing) player.play()
        else player.pause()
    }
    onPlayingChanged: root.sync()
    Component.onCompleted: root.sync()
}
