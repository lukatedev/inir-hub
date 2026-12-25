import QtQuick
import QtMultimedia
import qs.services
import "../ui"
import "../state"

// Sound track, speed, picture, sleep timer and the other players.
Rectangle {
    id: root

    property var media: null
    property Item view: null
    function enter(): void { Nav.focus(speeds.itemAt(0)) }

    radius: Skin.sheet
    color: Skin.seat
    TapHandler { }
    HoverHandler { }
    WheelHandler { }

    Scroll {
        anchors { fill: parent; margins: Skin.px(14) }
        contentHeight: column.height + 2 * column.y
        pad: Skin.px(30)
        Column {
            id: column
            x: Skin.px(6); y: Skin.px(6)
            width: parent.width - 2 * x
            spacing: Skin.px(18)

            Column {
                visible: (root.media?.audioTracks.length ?? 0) > 1
                width: parent.width
                spacing: Skin.px(8)
                Txt { role: "heading"; size: 17; text: Translation.tr("Audio") }
                Flow {
                    width: parent.width
                    spacing: Skin.px(6)
                    Repeater {
                        model: root.media?.audioTracks ?? []
                        Choice { required property var modelData; required property int index; label: modelData.stringValue(6) || Translation.tr("Track %1").arg(index + 1); on: root.media.activeAudioTrack === index; onActivated: root.media.activeAudioTrack = index } // 6 is QMediaMetaData.Language
                    }
                }
            }
            Txt { role: "heading"; size: 17; text: Translation.tr("Speed") }
            Flow {
                width: parent.width
                spacing: Skin.px(6)
                Repeater {
                    id: speeds
                    model: [0.75, 1, 1.25, 1.5, 2]
                    Choice { required property real modelData; label: modelData + "x"; on: PlayerState.playbackRate === modelData; onActivated: PlayerState.playbackRate = modelData }
                }
            }
            Switch { width: parent.width; label: Translation.tr("Fill the screen"); detail: Translation.tr("Cuts the edges instead of showing black bars."); on: root.view?.fills ?? false; onActivated: root.view.fills = !root.view.fills }
            Txt { role: "heading"; size: 17; text: Translation.tr("Pause when I fall asleep") }
            Flow {
                width: parent.width
                spacing: Skin.px(6)
                Repeater {
                    model: [0, 15, 30, 60]
                    Choice { required property int modelData; label: modelData ? Translation.tr("%1 min").arg(modelData) : Translation.tr("Never"); on: modelData ? (root.view?.sleepLeft ?? 0) > 0 && root.view.sleepLeft <= modelData && root.view.sleepLeft > modelData / 2 : root.view?.sleepLeft === 0; onActivated: root.view.sleepLeft = modelData }
                }
            }
            Column {
                visible: rest.count > 0
                width: parent.width
                spacing: Skin.px(8)
                Txt { role: "heading"; size: 17; text: Translation.tr("Carry on in") }
                Flow {
                    width: parent.width
                    spacing: Skin.px(6)
                    Repeater {
                        id: rest
                        model: SourceStore.allowedPlayers().filter(p => p.binary && SourceStore.detectedTools[p.binary])
                        Btn { required property var modelData; icon: "open_in_new"; label: modelData.label.replace(/ \(.*$/, ""); onActivated: { hand.to = modelData.id; hand.restart() } }
                    }
                }
                Timer { id: hand; property string to: ""; interval: 0; onTriggered: PlayerState.handoffToExternal(hand.to) }
            }
        }
    }
}
