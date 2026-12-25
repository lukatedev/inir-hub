import QtQuick
import qs.services
import "../ui"
import "../state"
import "../logic/StreamsLogic.js" as Streams

// What another player is showing, with its controls when it takes them (mpv does).
Rectangle {
    id: root

    width: Skin.px(430); height: Skin.px(92)
    radius: Skin.sheet
    color: Skin.seatLit
    HoverHandler { }
    TapHandler { }

    Art { id: art; anchors { left: parent.left; top: parent.top; bottom: parent.bottom } width: Skin.px(66); source: PlayerState.currentItem?.image ?? "" }
    Column {
        anchors { left: art.right; leftMargin: Skin.px(14); right: keys.left; rightMargin: Skin.px(8); verticalCenter: parent.verticalCenter }
        spacing: Skin.px(3)
        Txt { width: parent.width; role: "heading"; size: 16; text: PlayerState.currentItem?.title ?? "" }
        Txt {
            width: parent.width; role: "small"; color: Skin.aisle
            text: PlayerState.duration > 0 ? Streams.formatClock(PlayerState.position) + " / " + Streams.formatClock(PlayerState.duration) : Translation.tr("Playing in %1").arg(PlayerState.activeBackend)
        }
    }
    Row {
        id: keys
        anchors { right: parent.right; rightMargin: Skin.px(10); verticalCenter: parent.verticalCenter }
        IconBtn { visible: PlayerState.mpvLinked; plain: true; icon: "replay_10"; label: Translation.tr("Back 10 seconds"); onActivated: PlayerState.seekTo(PlayerState.position - 10) }
        IconBtn { visible: PlayerState.mpvLinked; plain: true; icon: PlayerState.paused ? "play_arrow" : "pause"; label: PlayerState.paused ? Translation.tr("Play") : Translation.tr("Pause"); onActivated: PlayerState.togglePause() }
        IconBtn { plain: true; icon: "close"; label: PlayerState.activeBackend === "mpv" ? Translation.tr("Stop") : Translation.tr("Hide"); onActivated: gone.restart() }
    }
    Timer { id: gone; interval: 0; onTriggered: PlayerState.stopPlayback(true) }
    Rectangle { visible: PlayerState.duration > 0; anchors { left: art.right; bottom: parent.bottom } height: Skin.px(4); width: (parent.width - art.width) * Math.min(1, PlayerState.position / Math.max(1, PlayerState.duration)); color: Skin.lamp }
}
