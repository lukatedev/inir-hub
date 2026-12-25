pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtMultimedia
import qs.services
import "../skin"
import "../state"
import "../logic/StreamsLogic.js" as Streams

// Enhanced built-in QtMultimedia player:
// Near-native OpenSubtitles CC drawer, Skip Intro, Next Episode prompt, Sleep Timer, Dimmer, Controls Lock, Speed, Tracks, and mpv/VLC handoff.
Rectangle {
    id: root
    color: StudioSkin.playerBg
    focus: true

    property bool hudVisible: true
    property bool cropFill: false
    property bool tracksOpen: false
    property bool subsOpen: false
    property bool locked: false
    property real dimmerAlpha: 0.0
    property int sleepMinutesLeft: 0
    property string playerError: ""
    property bool appliedResume: false

    readonly property bool isPlaying: media.playbackState === MediaPlayer.PlayingState
    readonly property bool isBuffering: media.mediaStatus === MediaPlayer.LoadingMedia || media.mediaStatus === MediaPlayer.BufferingMedia
    readonly property real posSec: media.position / 1000.0
    readonly property real durSec: media.duration / 1000.0
    readonly property string activeSubText: PlayerState.subtitleTextAt(root.posSec)
    readonly property bool showNextPrompt: MediaOptions.playerAutoNext && PlayerState.nextEpisodeObj !== null
        && root.durSec > 180 && (root.durSec - root.posSec) <= 90 && (root.durSec - root.posSec) > 1
    readonly property var speeds: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]

    function wakeHud(): void {
        root.hudVisible = true
        if (root.isPlaying && !root.tracksOpen && !root.subsOpen) hideTimer.restart()
        else hideTimer.stop()
    }

    function seekSeconds(sec: real): void {
        if (media.duration <= 0) return
        const clamped = Math.max(0, Math.min(media.duration, Math.round(sec * 1000)))
        media.position = clamped
        PlayerState.position = clamped / 1000.0
        root.wakeHud()
    }

    function togglePlay(): void {
        if (root.locked) { root.wakeHud(); return }
        if (root.isPlaying) media.pause()
        else media.play()
        root.wakeHud()
    }

    Timer {
        id: hideTimer
        interval: 3500
        repeat: false
        onTriggered: if (root.isPlaying && !root.tracksOpen && !root.subsOpen) root.hudVisible = false
    }

    Timer {
        id: sleepTimer
        interval: 60000
        repeat: true
        running: root.sleepMinutesLeft > 0
        onTriggered: {
            root.sleepMinutesLeft--
            if (root.sleepMinutesLeft <= 0) PlayerState.stopPlayback(true)
        }
    }

    Keys.onSpacePressed: root.togglePlay()
    Keys.onLeftPressed: if (!root.locked) root.seekSeconds(root.posSec - 10)
    Keys.onRightPressed: if (!root.locked) root.seekSeconds(root.posSec + 10)
    Keys.onUpPressed: if (!root.locked) { PlayerState.volume = Math.min(1.0, PlayerState.volume + 0.08); root.wakeHud() }
    Keys.onDownPressed: if (!root.locked) { PlayerState.volume = Math.max(0.0, PlayerState.volume - 0.08); root.wakeHud() }
    Keys.onPressed: event => {
        if (root.locked) return
        if (event.key === Qt.Key_M) { PlayerState.muted = !PlayerState.muted; root.wakeHud(); event.accepted = true }
        else if (event.key === Qt.Key_K) { root.togglePlay(); event.accepted = true }
        else if (event.key === Qt.Key_J) { root.seekSeconds(root.posSec - 10); event.accepted = true }
        else if (event.key === Qt.Key_L) { root.seekSeconds(root.posSec + 10); event.accepted = true }
        else if (event.key === Qt.Key_C) { root.cropFill = !root.cropFill; root.wakeHud(); event.accepted = true }
        else if (event.key === Qt.Key_S) { root.seekSeconds(root.posSec + MediaOptions.playerIntroSkipSec); event.accepted = true }
    }

    Connections {
        target: PlayerState
        function onSeekRequested(seconds: real): void { root.seekSeconds(seconds) }
        function onPausedChanged(): void {
            if (PlayerState.paused && root.isPlaying) media.pause()
            else if (!PlayerState.paused && !root.isPlaying) media.play()
        }
    }

    MediaPlayer {
        id: media
        source: PlayerState.resolvedUrl
        autoPlay: true
        playbackRate: PlayerState.playbackRate
        videoOutput: videoOut
        audioOutput: AudioOutput { volume: PlayerState.muted ? 0.0 : PlayerState.volume }
        onPositionChanged: PlayerState.position = media.position / 1000.0
        onDurationChanged: {
            PlayerState.duration = media.duration / 1000.0
            if (!root.appliedResume && media.duration > 0 && PlayerState.position > 5) {
                root.appliedResume = true
                media.position = Math.min(media.duration - 2000, Math.round(PlayerState.position * 1000))
            }
        }
        onPlaybackStateChanged: {
            PlayerState.paused = (media.playbackState !== MediaPlayer.PlayingState)
            if (media.playbackState === MediaPlayer.PlayingState) hideTimer.restart()
            else { hideTimer.stop(); root.hudVisible = true }
        }
        onErrorOccurred: (err, msg) => {
            root.playerError = msg || Translation.tr("Could not play this stream in the built-in player. Try mpv or VLC.")
            root.hudVisible = true
        }
    }

    VideoOutput {
        id: videoOut
        anchors.fill: parent
        fillMode: root.cropFill ? VideoOutput.PreserveAspectCrop : VideoOutput.PreserveAspectFit
    }

    // Night-viewing software dimmer overlay
    Rectangle {
        anchors.fill: parent
        color: StudioSkin.playerBg
        opacity: root.dimmerAlpha
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: root.wakeHud()
        onClicked: root.togglePlay()
        onDoubleClicked: if (!root.locked) root.cropFill = !root.cropFill
    }

    // Cinema Subtitle Overlay (honors Accessibility & Player settings)
    Rectangle {
        visible: root.activeSubText.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: bottomHud.visible ? bottomHud.top : parent.bottom
        anchors.bottomMargin: StudioSkin.gapLg
        width: Math.min(parent.width - StudioSkin.padPage * 2, subLabel.implicitWidth + StudioSkin.gapLg * 1.4)
        height: subLabel.implicitHeight + StudioSkin.gapSm * 1.4
        radius: StudioSkin.radiusSm
        color: MediaOptions.playerSubBackdrop === "none" ? "transparent"
            : MediaOptions.playerSubBackdrop === "opaque" ? StudioSkin.playerSubOpaque : StudioSkin.playerHud

        StText {
            id: subLabel
            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width - StudioSkin.padPage * 3)
            text: root.activeSubText
            role: MediaOptions.playerSubSize === "sm" ? "body"
                : MediaOptions.playerSubSize === "lg" ? "heading"
                : MediaOptions.playerSubSize === "xl" ? "display" : "subhead"
            font.weight: Font.DemiBold
            color: StudioSkin.heroInk
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }

    // Next Episode Floating Pill Prompt
    Rectangle {
        visible: root.showNextPrompt && !root.locked
        anchors.right: parent.right
        anchors.bottom: bottomHud.visible ? bottomHud.top : parent.bottom
        anchors.margins: StudioSkin.padPage
        width: nextRow.implicitWidth + StudioSkin.gapMd * 2
        height: StudioSkin.controlH + StudioSkin.gapSm * 2
        radius: StudioSkin.radiusMd
        color: StudioSkin.surface
        border.width: 1
        border.color: StudioSkin.brand
        RowLayout {
            id: nextRow
            anchors.centerIn: parent
            spacing: StudioSkin.gapSm
            StText { text: Translation.tr("Up Next"); role: "meta"; color: StudioSkin.muted }
            StButton {
                label: Translation.tr("Next Episode")
                glyph: "skip_next"
                variant: "brand"
                compact: true
                onClicked: PlayerState.playNextEpisode()
            }
        }
    }

    // Buffering / Error Center Card
    Rectangle {
        visible: root.isBuffering || root.playerError.length > 0
        anchors.centerIn: parent
        width: Math.min(parent.width - StudioSkin.padPage * 2, Math.round(StudioSkin.unit * 32))
        height: statusCol.implicitHeight + StudioSkin.gapLg * 2
        radius: StudioSkin.radiusMd
        color: StudioSkin.playerHud
        border.width: 1
        border.color: root.playerError.length > 0 ? StudioSkin.danger : StudioSkin.glassBorder

        ColumnLayout {
            id: statusCol
            anchors.centerIn: parent
            width: parent.width - StudioSkin.gapLg * 2
            spacing: StudioSkin.gapSm
            StIcon { Layout.alignment: Qt.AlignHCenter; glyph: root.playerError.length > 0 ? "error" : "hourglass_top"; size: Math.round(StudioSkin.unit * 2.5); color: root.playerError.length > 0 ? StudioSkin.danger : StudioSkin.heroInk }
            StText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: root.playerError.length > 0 ? root.playerError : Translation.tr("Buffering stream…"); color: StudioSkin.heroInk; wrapMode: Text.WordWrap }
            RowLayout {
                visible: root.playerError.length > 0
                Layout.alignment: Qt.AlignHCenter
                spacing: StudioSkin.gapSm
                StButton { visible: Boolean(SourceStore.detectedTools["mpv"]); label: Translation.tr("Open in mpv"); glyph: "open_in_new"; variant: "primary"; compact: true; onClicked: PlayerState.handoffToExternal("mpv") }
                StButton { visible: Boolean(SourceStore.detectedTools["vlc"]); label: Translation.tr("Open in VLC"); glyph: "open_in_new"; variant: "hero"; compact: true; onClicked: PlayerState.handoffToExternal("vlc") }
                StButton { label: Translation.tr("Close"); variant: "ghost"; compact: true; onClicked: PlayerState.stopPlayback(true) }
            }
        }
    }

    // Locked-state subtle unlock pill
    StButton {
        visible: root.locked && root.hudVisible
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: StudioSkin.padPage
        label: Translation.tr("Unlock")
        glyph: "lock_open"
        variant: "brand"
        onClicked: { root.locked = false; root.wakeHud() }
    }

    // Top HUD Bar
    Rectangle {
        visible: root.hudVisible && !root.locked
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: StudioSkin.navHeight
        color: StudioSkin.playerHud

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: StudioSkin.padPage
            anchors.rightMargin: StudioSkin.padPage
            spacing: StudioSkin.gapSm

            StButton { label: Translation.tr("Back"); glyph: "arrow_back"; variant: "hero"; compact: true; onClicked: PlayerState.stopPlayback(true) }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StText { Layout.fillWidth: true; text: PlayerState.currentItem ? String(PlayerState.currentItem.title || "") : ""; role: "subhead"; font.weight: Font.Bold; color: StudioSkin.heroInk; elide: Text.ElideRight }
                StText {
                    visible: PlayerState.currentEpisode !== null || root.sleepMinutesLeft > 0
                    text: [
                        PlayerState.currentEpisode ? (PlayerState.currentEpisode.season !== undefined ? "S" + PlayerState.currentEpisode.season + "E" + PlayerState.currentEpisode.episode : Translation.tr("Episode %1").arg(PlayerState.currentEpisode.episode)) : "",
                        root.sleepMinutesLeft > 0 ? Translation.tr("Sleep in %1m").arg(root.sleepMinutesLeft) : ""
                    ].filter(Boolean).join(" · ")
                    role: "micro"
                    color: StudioSkin.heroMuted
                }
            }

            StButton { visible: Boolean(SourceStore.detectedTools["mpv"]); label: "mpv"; glyph: "open_in_new"; variant: "hero"; compact: true; onClicked: PlayerState.handoffToExternal("mpv") }
            StButton { visible: Boolean(SourceStore.detectedTools["vlc"]); label: "VLC"; glyph: "open_in_new"; variant: "hero"; compact: true; onClicked: PlayerState.handoffToExternal("vlc") }
            StButton { glyph: "lock"; variant: "hero"; compact: true; onClicked: { root.locked = true; root.tracksOpen = false; root.subsOpen = false } }
        }
    }

    // Near-native OpenSubtitles & Subtitles Drawer
    SubtitlePanel {
        visible: root.subsOpen && root.hudVisible && !root.locked
        anchors.right: parent.right
        anchors.bottom: bottomHud.top
        anchors.margins: StudioSkin.gapMd
        width: Math.min(Math.round(StudioSkin.unit * 28), root.width - StudioSkin.padPage * 2)
        height: Math.min(Math.round(StudioSkin.unit * 30), root.height - StudioSkin.navHeight - bottomHud.height - StudioSkin.gapLg * 2)
        embeddedTracks: media.subtitleTracks
        activeEmbedded: media.activeSubtitleTrack
        onSelectEmbedded: idx => media.activeSubtitleTrack = idx
        onCloseRequested: root.subsOpen = false
    }

    // Speed, Audio, Sleep Timer & Dimmer Popover
    Rectangle {
        visible: root.tracksOpen && root.hudVisible && !root.locked
        anchors.right: parent.right
        anchors.bottom: bottomHud.top
        anchors.margins: StudioSkin.gapMd
        width: Math.round(StudioSkin.unit * 25)
        height: tracksCol.implicitHeight + StudioSkin.gapMd * 2
        radius: StudioSkin.radiusMd
        color: StudioSkin.surface
        border.width: 1
        border.color: StudioSkin.glassBorder

        ColumnLayout {
            id: tracksCol
            anchors.fill: parent
            anchors.margins: StudioSkin.gapMd
            spacing: StudioSkin.gapSm

            StText { text: Translation.tr("Playback Speed"); role: "micro"; color: StudioSkin.muted }
            Flow {
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                Repeater {
                    model: root.speeds
                    StPill { required property real modelData; label: modelData + "x"; selected: Math.abs(PlayerState.playbackRate - modelData) < 0.01; onClicked: PlayerState.playbackRate = modelData }
                }
            }

            StText { text: Translation.tr("Sleep Timer"); role: "micro"; color: StudioSkin.muted }
            Flow {
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                StPill { label: Translation.tr("Off"); selected: root.sleepMinutesLeft === 0; onClicked: root.sleepMinutesLeft = 0 }
                StPill { label: "15m"; selected: root.sleepMinutesLeft === 15; onClicked: root.sleepMinutesLeft = 15 }
                StPill { label: "30m"; selected: root.sleepMinutesLeft === 30; onClicked: root.sleepMinutesLeft = 30 }
                StPill { label: "60m"; selected: root.sleepMinutesLeft === 60; onClicked: root.sleepMinutesLeft = 60 }
            }

            StText { text: Translation.tr("Brightness"); role: "micro"; color: StudioSkin.muted }
            Flow {
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                StPill { label: "100%"; selected: root.dimmerAlpha === 0.0; onClicked: root.dimmerAlpha = 0.0 }
                StPill { label: "80%"; selected: Math.abs(root.dimmerAlpha - 0.2) < 0.05; onClicked: root.dimmerAlpha = 0.2 }
                StPill { label: "65%"; selected: Math.abs(root.dimmerAlpha - 0.35) < 0.05; onClicked: root.dimmerAlpha = 0.35 }
            }

            StText { visible: media.audioTracks.length > 1; text: Translation.tr("Audio Track"); role: "micro"; color: StudioSkin.muted }
            Flow {
                visible: media.audioTracks.length > 1
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                Repeater {
                    model: media.audioTracks.length
                    StPill { required property int index; label: Translation.tr("Audio %1").arg(index + 1); selected: media.activeAudioTrack === index; onClicked: media.activeAudioTrack = index }
                }
            }
        }
    }

    // Bottom Controls HUD
    Rectangle {
        id: bottomHud
        visible: root.hudVisible && !root.locked
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.round(StudioSkin.unit * 6.8)
        color: StudioSkin.playerHud

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: StudioSkin.padPage
            anchors.rightMargin: StudioSkin.padPage
            anchors.topMargin: StudioSkin.gapSm
            anchors.bottomMargin: StudioSkin.gapSm
            spacing: StudioSkin.gapXs

            // Scrubbable Seek Bar
            Item {
                Layout.fillWidth: true
                height: Math.round(StudioSkin.unit * 1.4)
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 6
                    radius: 3
                    color: StudioSkin.progressTrack
                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: Math.round(parent.width * Math.max(0, Math.min(1, media.bufferProgress))); radius: 3; color: StudioSkin.edgeStrong }
                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: root.durSec > 0 ? Math.round(parent.width * Math.max(0, Math.min(1, root.posSec / root.durSec))) : 0; radius: 3; color: StudioSkin.brand }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => { if (root.durSec > 0) root.seekSeconds((mouse.x / width) * root.durSec) }
                    onPositionChanged: mouse => { if (pressed && root.durSec > 0) root.seekSeconds((mouse.x / width) * root.durSec) }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapSm

                StButton { glyph: "replay_10"; variant: "hero"; compact: true; onClicked: root.seekSeconds(root.posSec - 10) }
                StButton { glyph: root.isPlaying ? "pause" : "play_arrow"; variant: "primary"; compact: true; onClicked: root.togglePlay() }
                StButton { glyph: "forward_10"; variant: "hero"; compact: true; onClicked: root.seekSeconds(root.posSec + 10) }
                StButton {
                    label: "+" + MediaOptions.playerIntroSkipSec + "s"
                    glyph: "fast_forward"
                    variant: "hero"
                    compact: true
                    onClicked: root.seekSeconds(root.posSec + MediaOptions.playerIntroSkipSec)
                }

                StText {
                    text: Streams.formatClock(root.posSec) + " / " + Streams.formatClock(root.durSec)
                    role: "meta"
                    color: StudioSkin.heroInk
                    font.family: StudioSkin.fontMono
                }

                Item { Layout.fillWidth: true }

                StButton { glyph: PlayerState.muted || PlayerState.volume <= 0.01 ? "volume_off" : "volume_up"; variant: "hero"; compact: true; onClicked: PlayerState.muted = !PlayerState.muted }

                Item {
                    Layout.preferredWidth: Math.round(StudioSkin.unit * 6.0)
                    Layout.preferredHeight: Math.round(StudioSkin.unit * 1.4)
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 5
                        radius: 2.5
                        color: StudioSkin.progressTrack
                        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: Math.round(parent.width * (PlayerState.muted ? 0 : PlayerState.volume)); radius: 2.5; color: StudioSkin.heroInk }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => { PlayerState.muted = false; PlayerState.volume = Math.max(0, Math.min(1, mouse.x / width)) }
                        onPositionChanged: mouse => { if (pressed) { PlayerState.muted = false; PlayerState.volume = Math.max(0, Math.min(1, mouse.x / width)) } }
                    }
                }

                StButton {
                    glyph: "subtitles"
                    label: "CC"
                    variant: root.subsOpen ? "brand" : "hero"
                    compact: true
                    onClicked: {
                        root.tracksOpen = false
                        root.subsOpen = !root.subsOpen
                        if (root.subsOpen && PlayerState.openSubResults.length === 0 && MediaOptions.secretStatus.openSubtitlesKey) {
                            PlayerState.searchOpenSubtitles("", MediaOptions.subtitleLanguage)
                        }
                        root.wakeHud()
                    }
                }

                StButton { glyph: root.cropFill ? "fit_screen" : "crop_free"; variant: "hero"; compact: true; onClicked: root.cropFill = !root.cropFill }

                StButton {
                    glyph: "tune"
                    label: PlayerState.playbackRate !== 1.0 ? PlayerState.playbackRate + "x" : ""
                    variant: root.tracksOpen ? "brand" : "hero"
                    compact: true
                    onClicked: { root.subsOpen = false; root.tracksOpen = !root.tracksOpen; root.wakeHud() }
                }
            }
        }
    }
}
