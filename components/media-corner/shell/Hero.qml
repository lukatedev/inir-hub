import QtQuick
import qs.services
import "../ui"
import "../state"

// The screen at the top of a page: one title at a time, its trailer after a moment, and the next ones waiting beside.
Item {
    id: root

    property var items: []
    property int at: 0
    property bool live: true        // on screen and nothing in front of it
    property bool held: false       // the person stopped it
    readonly property var item: root.items[root.at] ?? null
    readonly property bool rolling: trailer.active && (trailer.item?.showing ?? false)

    function next(): void { if (root.items.length > 1) root.at = (root.at + 1) % root.items.length }
    onItemsChanged: root.at = 0
    onItemChanged: root._cue()
    onLiveChanged: root._cue()
    function _cue(): void {
        trailer.active = false
        PreviewState.clear()
        if (root.live && root.item && !root.held) wait.restart()
        else wait.stop()
    }

    Timer {
        id: wait
        interval: 2600
        onTriggered: PreviewState.requestPreview(root.item.trailer ?? "", root.item.trailer ? "" : root.item.title + " trailer")
    }
    // Without a trailer the picture stays its time and leaves.
    Timer {
        interval: 12000
        running: root.live && !root.held && !root.rolling && !PreviewState.resolving && Corner.motion && root.items.length > 1
        onTriggered: root.next()
    }
    Connections {
        target: PreviewState
        function onResolvedUrlChanged(): void { if (PreviewState.resolvedUrl && root.live && !Corner.peek) trailer.active = true }
    }

    Item {
        id: picture
        anchors.fill: parent
        clip: true
        Art {
            id: art
            anchors.fill: parent
            plate: false
            source: root.item?.banner ?? ""
            fallback: root.item?.image ?? ""
            align: Image.AlignRight
            transformOrigin: Item.Right
            NumberAnimation on scale { id: push; from: 1.06; to: 1; duration: 7000; easing.type: Easing.OutCubic; running: false }
            onReadyChanged: if (ready && Corner.motion) push.restart()
            onSourceChanged: if (Corner.motion) push.restart()
        }
        Loader {
            id: trailer
            anchors.fill: parent
            active: false
            sourceComponent: Trailer {
                url: PreviewState.resolvedUrl
                muted: PreviewState.muted
                playing: root.live && !root.held
                onEnded: { trailer.active = false; root.next() }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Skin.shade(0.94) }
                GradientStop { position: 0.34; color: Skin.shade(0.66) }
                GradientStop { position: 0.7; color: Skin.shade(0) }
            }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.5
            gradient: Gradient {
                GradientStop { position: 0; color: Skin.shade(0) }
                GradientStop { position: 1; color: Skin.room }
            }
        }
    }

    Column {
        id: words
        anchors { left: parent.left; leftMargin: Skin.rail + Skin.margin; bottom: parent.bottom; bottomMargin: Skin.px(54) }
        width: Math.min(root.width * 0.46, Skin.px(560))
        spacing: Skin.px(16)
        visible: root.item !== null

        TitleArt { width: parent.width; item: root.item ?? ({}); tall: Skin.px(150) }
        Facts { item: root.item ?? ({}); genres: 2 }
        Txt {
            width: parent.width
            // The words step back while the trailer speaks.
            visible: !root.rolling
            text: root.item?.description ?? ""
            wrapMode: Text.Wrap
            maximumLineCount: 3
        }
        Row {
            spacing: Skin.px(10)
            Btn {
                main: true
                icon: "play_arrow"
                label: root.item && Launch.left(root.item) ? Translation.tr("Keep watching") : Translation.tr("Watch")
                onActivated: Launch.start(root.item)
            }
            Btn {
                icon: "info"
                filled: false
                label: Translation.tr("About it")
                onActivated: Corner.openTitle(root.item, null)
            }
            ListBtn { item: root.item }
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: Skin.margin; bottom: parent.bottom; bottomMargin: Skin.px(54) }
        spacing: Skin.px(8)
        IconBtn {
            visible: root.rolling
            anchors.bottom: parent.bottom
            icon: PreviewState.muted ? "volume_off" : "volume_up"
            label: PreviewState.muted ? Translation.tr("Turn the sound on") : Translation.tr("Mute")
            onActivated: PreviewState.muted = !PreviewState.muted
        }
        IconBtn {
            anchors.bottom: parent.bottom
            icon: root.held ? "play_arrow" : "pause"
            filled: true
            label: root.held ? Translation.tr("Let it run") : Translation.tr("Stop here")
            onActivated: { root.held = !root.held; if (!trailer.active) root._cue() }
        }
        Item { width: Skin.px(6); height: 1 }
        Repeater {
            model: root.items
            Pressable {
                id: frame
                required property var modelData
                required property int index
                readonly property bool on: frame.index === root.at
                label: frame.modelData.title
                radius: Skin.card
                width: Skin.px(frame.on ? 112 : 84)
                height: Skin.px(63)
                opacity: frame.on || frame.lit ? 1 : 0.6
                onActivated: root.at = frame.index
                Behavior on width { NumberAnimation { duration: Skin.ms(300); easing.type: Easing.OutCubic } }
                Item {
                    anchors.fill: parent
                    clip: true
                    Art { anchors.centerIn: parent; width: Skin.px(112); height: parent.height; source: frame.modelData.banner; title: "" }
                }
                Rectangle { visible: frame.on; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Skin.px(3); color: Skin.lamp }
            }
        }
    }
}
