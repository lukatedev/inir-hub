import QtQuick
import QtMultimedia
import qs.services
import "../ui"
import "../shell"
import "../state"
import "../logic/StreamsLogic.js" as Streams

// The film, and over it only what the hand asks for.
FocusScope {
    id: root

    property bool awake: true
    property bool fills: false
    property string panel: ""       // "", "subs" or "more"
    property string error: ""
    property bool _resumed: false
    property int sleepLeft: 0
    readonly property bool waiting: !root.error && (media.mediaStatus === MediaPlayer.LoadingMedia || media.mediaStatus === MediaPlayer.StalledMedia)
    readonly property bool hud: root.awake || PlayerState.paused || root.panel !== "" || root.error !== ""
    readonly property real remaining: PlayerState.duration - PlayerState.position
    readonly property var next: PlayerState.nextEpisodeObj
    readonly property bool closing: root.next !== null && PlayerState.duration > 300 && root.remaining < 40
    readonly property string line: PlayerState.subtitleTextAt(PlayerState.position)
    readonly property string where: {
        const e = PlayerState.currentEpisode
        if (!e) return ""
        return (e.season ? Translation.tr("S%1 E%2").arg(e.season).arg(e.episode) : Translation.tr("Episode %1").arg(e.episode)) + (e.title ? "  " + e.title : "")
    }

    function wake(): void { root.awake = true; rest.restart() }
    function skip(sec: real): void { PlayerState.seekTo(PlayerState.position + sec); root.wake() }
    function louder(by: real): void { PlayerState.muted = false; PlayerState.volume = Math.max(0, Math.min(1, PlayerState.volume + by)); root.wake() }
    function leave(): void { gone.restart() }
    function finish(): void {
        if (root.next && Corner.playerAutoNext) PlayerState.playNextEpisode()
        else PlayerState.stopPlayback(true)
    }

    Timer { id: gone; interval: 0; onTriggered: PlayerState.stopPlayback(true) }
    Timer { id: rest; interval: 3500; running: true; onTriggered: { root.awake = false; if (!root.panel) root.forceActiveFocus() } }
    Timer { interval: 60000; repeat: true; running: root.sleepLeft > 0; onTriggered: if (--root.sleepLeft === 0) PlayerState.paused = true }
    Timer { interval: 15000; repeat: true; running: !PlayerState.paused && !root.error; onTriggered: PlayerState.saveProgressNow() }

    // Left alone, the keys drive the film. Once a control holds the focus, the arrows move between controls.
    readonly property bool steering: !root.activeFocus || root.Window.activeFocusItem !== root
    Keys.onPressed: event => {
        const k = event.key
        event.accepted = true
        root.wake()
        if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace) {
            if (root.panel) { root.panel = ""; root.forceActiveFocus() }
            else root.leave()
        }
        else if (k === Qt.Key_Space || k === Qt.Key_K || k === Qt.Key_MediaTogglePlayPause) PlayerState.togglePause()
        else if (k === Qt.Key_J) root.skip(-10)
        else if (k === Qt.Key_L) root.skip(10)
        else if (k === Qt.Key_M) PlayerState.muted = !PlayerState.muted
        else if (k === Qt.Key_C) root.fills = !root.fills
        else if (k === Qt.Key_S) root.skip(85)
        else if (k === Qt.Key_N && root.next) PlayerState.playNextEpisode()
        else if (k === Qt.Key_Plus) root.louder(0.05)
        else if (k === Qt.Key_Minus) root.louder(-0.05)
        else if (root.steering) event.accepted = false
        else if (k === Qt.Key_Left) root.skip(-10)
        else if (k === Qt.Key_Right) root.skip(10)
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select) PlayerState.togglePause()
        else if (k === Qt.Key_Up && !Corner.tv) root.louder(0.05)
        else if (k === Qt.Key_Down && !Corner.tv) root.louder(-0.05)
        else if (k === Qt.Key_Up || k === Qt.Key_Down) { Nav.keys = true; Nav.focus(play) }
        else event.accepted = false
    }

    Rectangle { anchors.fill: parent; color: "black" } // literal: the bars around a film are black

    MediaPlayer {
        id: media
        source: PlayerState.resolvedUrl
        autoPlay: true
        playbackRate: PlayerState.playbackRate
        videoOutput: screen
        audioOutput: AudioOutput { volume: PlayerState.muted ? 0 : PlayerState.volume }
        onSourceChanged: { root._resumed = false; root.error = "" }
        onPositionChanged: if (root._resumed) PlayerState.position = media.position / 1000
        onDurationChanged: if (media.duration > 0) PlayerState.duration = media.duration / 1000
        onMediaStatusChanged: {
            if (media.mediaStatus === MediaPlayer.EndOfMedia) end.restart()
            // Not when the duration arrives: a stream cannot seek yet, and drops the jump without a word.
            if (root._resumed || (media.mediaStatus !== MediaPlayer.LoadedMedia && media.mediaStatus !== MediaPlayer.BufferedMedia)) return
            root._resumed = true
            if (PlayerState.position > 5) media.position = PlayerState.position * 1000
        }
        onErrorOccurred: (code, text) => { if (code !== MediaPlayer.NoError) root.error = text }
    }
    Timer { id: end; interval: 0; onTriggered: root.finish() }
    // Many of ani-cli's addresses only answer with headers this player cannot send: mpv takes those without being asked.
    Timer {
        interval: root.error ? 0 : 20000
        running: Boolean(PlayerState.currentStream?.cli) && Boolean(SourceStore.detectedTools["mpv"]) && (root.error !== "" || root.waiting)
        onTriggered: PlayerState.handoffToExternal("mpv")
    }
    Connections {
        target: PlayerState
        function onSeekRequested(seconds: real): void { media.position = seconds * 1000 }
        function onPausedChanged(): void { if (PlayerState.paused) media.pause(); else media.play() }
    }

    VideoOutput {
        id: screen
        anchors.fill: parent
        fillMode: root.fills ? VideoOutput.PreserveAspectCrop : VideoOutput.PreserveAspectFit
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.hud ? Qt.ArrowCursor : Qt.BlankCursor
        onPositionChanged: root.wake()
        onClicked: { if (root.panel) root.panel = ""; else PlayerState.togglePause(); root.forceActiveFocus() }
        onDoubleClicked: Corner.set("tv", !Corner.tv)
        onWheel: event => root.louder(event.angleDelta.y > 0 ? 0.05 : -0.05)
    }

    Item {
        id: over
        anchors.fill: parent
        opacity: root.hud ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Skin.ms(220) } }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Skin.shade(0.72) }
                GradientStop { position: 0.24; color: Skin.shade(PlayerState.paused ? 0.45 : 0) }
                GradientStop { position: 0.6; color: Skin.shade(PlayerState.paused ? 0.45 : 0) }
                GradientStop { position: 1; color: Skin.shade(0.9) }
            }
        }
        IconBtn { id: exit; x: Skin.px(28); y: Skin.px(26); icon: "arrow_back"; label: Translation.tr("Back"); tipBelow: true; onActivated: root.leave() }
        Column {
            anchors { left: exit.right; leftMargin: Skin.px(18); right: parent.right; rightMargin: Skin.px(28); verticalCenter: exit.verticalCenter }
            visible: !named.visible
            Txt { width: parent.width; role: "heading"; text: PlayerState.currentItem?.title ?? "" }
            Txt { width: parent.width; visible: text.length > 0; role: "small"; text: root.where; color: Skin.aisle }
        }
        // Paused, the picture says what this was: for whoever walks into the room. A line being read stays alone.
        Column {
            id: named
            visible: PlayerState.paused && !root.panel && !root.error && !root.line && root.height > Skin.px(560)
            x: Skin.margin
            anchors { bottom: bar.top; bottomMargin: Skin.px(48) }
            width: Math.min(parent.width - 2 * Skin.margin, Skin.px(680))
            spacing: Skin.px(14)
            TitleArt { width: parent.width; item: PlayerState.currentItem ?? ({}) }
            Txt { width: parent.width; visible: text.length > 0; role: "heading"; text: root.where }
            Txt { width: parent.width; text: PlayerState.currentEpisode?.overview || PlayerState.currentItem?.description || ""; wrapMode: Text.Wrap; maximumLineCount: 3 }
        }

        Column {
            id: bar
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Skin.px(28) }
            spacing: Skin.px(10)
            Row {
                width: parent.width
                spacing: Skin.px(16)
                Txt { id: now; anchors.verticalCenter: parent.verticalCenter; role: "label"; text: Streams.formatClock(PlayerState.position) }
                Seek { width: parent.width - now.width - rem.width - 2 * parent.spacing; onAsked: seconds => { PlayerState.seekTo(seconds); root.wake() } }
                Txt { id: rem; anchors.verticalCenter: parent.verticalCenter; role: "label"; color: Skin.aisle; text: PlayerState.duration > 0 ? "-" + Streams.formatClock(root.remaining) : "" }
            }
            Item {
                width: parent.width; height: Skin.px(54)
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Skin.px(8)
                    IconBtn { id: play; plain: true; size: 54; icon: PlayerState.paused ? "play_arrow" : "pause"; label: PlayerState.paused ? Translation.tr("Play") : Translation.tr("Pause"); onActivated: PlayerState.togglePause() }
                    IconBtn { anchors.verticalCenter: parent.verticalCenter; plain: true; icon: "replay_10"; label: Translation.tr("Back 10 seconds"); onActivated: root.skip(-10) }
                    IconBtn { anchors.verticalCenter: parent.verticalCenter; plain: true; icon: "forward_10"; label: Translation.tr("On 10 seconds"); onActivated: root.skip(10) }
                    IconBtn { anchors.verticalCenter: parent.verticalCenter; plain: true; icon: PlayerState.muted || PlayerState.volume === 0 ? "volume_off" : "volume_up"; label: PlayerState.muted ? Translation.tr("Sound on") : Translation.tr("Sound off"); onActivated: PlayerState.muted = !PlayerState.muted }
                    Txt { anchors.verticalCenter: parent.verticalCenter; role: "label"; color: Skin.aisle; text: PlayerState.muted ? "" : Math.round(PlayerState.volume * 100) + " %" }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: Skin.px(8)
                    Btn { visible: PlayerState.currentEpisode !== null && PlayerState.position < 300; bare: true; label: Translation.tr("Skip 85 s"); onActivated: root.skip(85) }
                    Btn { visible: root.next !== null; bare: true; icon: "skip_next"; label: Translation.tr("Next episode"); onActivated: over2.restart() }
                    IconBtn { plain: true; icon: "subtitles"; label: Translation.tr("Subtitles"); onActivated: root.panel = root.panel === "subs" ? "" : "subs" }
                    IconBtn { plain: true; icon: "tune"; label: Translation.tr("Sound, speed and more"); onActivated: root.panel = root.panel === "more" ? "" : "more" }
                    IconBtn { plain: true; icon: Corner.tv ? "fullscreen_exit" : "fullscreen"; label: Corner.tv ? Translation.tr("Leave full screen") : Translation.tr("Full screen"); onActivated: Corner.set("tv", !Corner.tv) }
                }
                Timer { id: over2; interval: 0; onTriggered: PlayerState.playNextEpisode() }
            }
        }
    }

    // Subtitles step up when the controls are showing.
    Item {
        id: caption
        readonly property real points: ({ sm: 22, md: 30, lg: 38, xl: 48 })[Corner.playerSubSize] ?? 30
        visible: root.line.length > 0
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: root.hud ? Skin.px(150) : Skin.px(56) }
        width: said.width + Skin.px(24); height: said.height + Skin.px(10)
        Rectangle { visible: Corner.playerSubPlate; anchors.fill: parent; radius: Skin.card; color: Skin.shade(0.78) }
        Txt {
            id: said
            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width * 0.8)
            size: caption.points
            text: root.line
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            style: Corner.playerSubPlate ? Text.Normal : Text.Outline
            styleColor: Skin.room
        }
    }

    Beam { visible: root.waiting; running: visible; anchors.centerIn: parent; width: Skin.px(260) }
    Say {
        visible: root.error.length > 0
        anchors.centerIn: parent
        width: Math.min(root.width - 2 * Skin.margin, Skin.px(520))
        title: Translation.tr("This stream stopped")
        detail: root.error
        action: SourceStore.detectedTools["mpv"] ? Translation.tr("Open it in mpv") : Translation.tr("Choose another source")
        onChosen: other.restart()
        Timer {
            id: other
            interval: 0
            onTriggered: {
                if (SourceStore.detectedTools["mpv"]) { PlayerState.handoffToExternal("mpv"); return }
                PlayerState.stopPlayback(false)
                PlayerState.phase = "choosing"
                Corner.watchSheetOpen = true
            }
        }
    }

    // The next episode, offered while the credits run.
    Pressable {
        id: coming
        visible: root.closing && !root.panel
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: Skin.px(28); bottomMargin: Skin.px(140) }
        width: Skin.px(340); height: Skin.px(192)
        radius: Skin.card
        label: Translation.tr("Next episode")
        onVisibleChanged: if (visible && Nav.keys) Nav.focus(coming)
        onActivated: over2.restart()
        Art { anchors.fill: parent; source: root.next?.image || PlayerState.currentItem?.banner || "" }
        Rectangle { anchors.fill: parent; color: Skin.shade(coming.lit ? 0.35 : 0.6) }
        Column {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Skin.px(16) }
            spacing: Skin.px(4)
            Txt { width: parent.width; role: "heading"; text: root.next?.title || Translation.tr("Episode %1").arg(root.next?.episode ?? "") }
            Txt { role: "label"; text: Corner.playerAutoNext ? Translation.tr("Starts in %1 s").arg(Math.max(0, Math.ceil(root.remaining))) : Translation.tr("Next episode") }
        }
    }

    Loader {
        id: side
        active: root.panel !== ""
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: Skin.px(28); bottomMargin: Skin.px(128) }
        width: Skin.px(420); height: Math.min(Skin.px(520), root.height - Skin.px(230))
        source: root.panel ? Qt.resolvedUrl(root.panel === "subs" ? "Subtitles.qml" : "More.qml") : ""
        onLoaded: if (Nav.keys) inside.restart()
        Timer { id: inside; interval: 20; onTriggered: { if (side.item) side.item.enter() } }
        Binding { target: side.item; property: "media"; value: media; when: side.item !== null }
        Binding { target: side.item; property: "view"; value: root; when: side.item !== null }
    }
}
