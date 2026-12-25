import QtQuick
import qs.services
import "../ui"
import "../state"
import "../logic/SourceLogic.js" as Sources

// Where to watch it: what the person's own sources found, and with which player and subtitles it opens.
FocusScope {
    id: root

    readonly property var item: PlayerState.currentItem ?? ({})
    readonly property var episode: PlayerState.currentEpisode
    readonly property bool busy: PlayerState.phase === "finding" || PlayerState.phase === "resolving"
    readonly property var streams: PlayerState.foundStreams
    readonly property var clis: SourceStore.optionalClis().filter(c => SourceStore.isCliEnabled(c.id) && SourceStore.detectedTools[c.binary]
        && (root.item.kind === "anime" ? c.category === "anime" : c.category !== "anime") && root.item.kind !== "video")
    property string backend: Corner.defaultPlayer
    property real p: 0

    onBusyChanged: if (!root.busy && Nav.keys) land.restart()
    Timer { id: land; interval: 40; onTriggered: Nav.start() }
    Component.onCompleted: root.p = 1
    Behavior on p { NumberAnimation { duration: Skin.ms(340); easing.type: Easing.BezierSpline; easing.bezierCurve: Skin.arrive } }

    Rectangle {
        anchors.fill: parent
        color: Skin.shade(0.72)
        opacity: root.p
        TapHandler { onTapped: Corner.watchSheetOpen = false }
        HoverHandler { }
        WheelHandler { }
    }
    Rectangle {
        id: panel
        x: root.width - width * root.p
        width: Math.min(root.width * 0.62, Skin.px(600))
        height: root.height
        color: Skin.room
        clip: true
        TapHandler { }

        Art {
            id: picture
            width: parent.width; height: Skin.px(230)
            source: root.episode?.image || root.item.banner || root.item.image || ""
            fallback: root.item.image ?? ""
            decodeWidth: 1280
        }
        Rectangle {
            anchors.fill: picture
            gradient: Gradient {
                GradientStop { position: 0.1; color: Skin.shade(0.2) }
                GradientStop { position: 1; color: Skin.room }
            }
        }
        IconBtn {
            anchors { right: parent.right; top: parent.top; margins: Skin.px(18) }
            icon: "close"; label: Translation.tr("Close")
            onActivated: gone.restart()
            Timer { id: gone; interval: 0; onTriggered: Corner.watchSheetOpen = false }
        }

        Scroll {
            anchors { fill: parent; topMargin: Skin.px(150) }
            contentHeight: column.height + Skin.px(50)
            Column {
                id: column
                x: Skin.px(34)
                width: parent.width - Skin.px(68)
                spacing: Skin.px(26)

                Column {
                    width: parent.width
                    spacing: Skin.px(4)
                    Txt { width: parent.width; role: "title"; text: root.item.title ?? ""; wrapMode: Text.Wrap; maximumLineCount: 2 }
                    Txt {
                        width: parent.width
                        visible: root.episode !== null
                        role: "label"; size: 15; color: Skin.aisle
                        text: root.episode ? (root.episode.season ? Translation.tr("S%1 E%2").arg(root.episode.season).arg(root.episode.episode) : Translation.tr("Episode %1").arg(root.episode.episode))
                            + (root.episode.title ? "  " + root.episode.title : "") : ""
                    }
                }

                Say {
                    visible: root.busy
                    width: parent.width
                    busy: true
                    title: PlayerState.phase === "resolving" ? Translation.tr("Opening the stream") : Translation.tr("Asking your sources")
                    detail: Programs.asking || SourceStore.stremioStreamAddons.map(a => a.alias || a.name).join(", ")
                }
                Say {
                    visible: !root.busy && PlayerState.errorMessage.length > 0
                    width: parent.width
                    title: Translation.tr("That did not open")
                    detail: PlayerState.errorMessage
                    action: Translation.tr("Try again")
                    onChosen: retry.restart()
                    Timer { id: retry; interval: 0; onTriggered: Programs.failed ? Programs.ask(Programs.failed, "", root.backend) : PlayerState.beginWatch(PlayerState.currentItem, PlayerState.currentEpisode) }
                }
                Say {
                    visible: !root.busy && root.streams.length === 0 && !PlayerState.errorMessage && root.item.kind !== "video"
                    width: parent.width
                    title: SourceStore.stremioStreamAddons.length ? Translation.tr("Your sources do not have it") : Translation.tr("You have no sources yet")
                    detail: SourceStore.stremioStreamAddons.length ? Translation.tr("Try another episode, or add another source.")
                        : Translation.tr("Media Corner shows what exists; you choose where it plays from. Add a Stremio add-on you trust, or a folder with your own files.")
                    action: Translation.tr("Add a source")
                    onChosen: away.restart()
                    Timer { id: away; interval: 0; onTriggered: { Corner.settingsTab = "sources"; Corner.go("settings") } }
                }

                Column {
                    visible: root.streams.length > 0
                    width: parent.width
                    spacing: Skin.px(4)
                    Txt { visible: Boolean(root.streams[0]?.pick) && !root.streams[0].url; role: "heading"; size: 17; text: Translation.tr("Which one is it?"); bottomPadding: Skin.px(6) }
                    Repeater {
                        model: root.streams.slice(0, 40)
                        Pressable {
                            id: row
                            required property var modelData
                            width: parent.width
                            height: Skin.px(62)
                            label: modelData.name
                            onActivated: go.restart()
                            Timer { id: go; interval: 0; onTriggered: row.modelData.url ? PlayerState.playStream(row.modelData, root.backend, true) : Programs.ask(row.modelData.cli, row.modelData.pick, root.backend) }
                            Rectangle { anchors.fill: parent; radius: row.radius; color: row.lit ? Skin.screen : Skin.seat }
                            Icon { id: sign; anchors { left: parent.left; leftMargin: Skin.px(16); verticalCenter: parent.verticalCenter } text: "play_arrow"; fill: 1; color: row.lit ? Skin.room : Skin.screen }
                            Column {
                                anchors { left: sign.right; right: parent.right; margins: Skin.px(14); verticalCenter: parent.verticalCenter }
                                spacing: Skin.px(2)
                                Txt { width: parent.width; role: "label"; size: 15; text: row.label; color: row.lit ? Skin.room : Skin.screen }
                                Txt { width: parent.width; role: "small"; text: row.modelData.source; color: row.lit ? Skin.room : Skin.aisle }
                            }
                        }
                    }
                }

                Column {
                    visible: root.streams.length > 0
                    width: parent.width
                    spacing: Skin.px(10)
                    Txt { role: "heading"; size: 17; text: Translation.tr("Play it in") }
                    Flow {
                        width: parent.width
                        spacing: Skin.px(6)
                        Repeater {
                            model: SourceStore.allowedPlayers().filter(p => !p.binary || SourceStore.detectedTools[p.binary])
                            Choice {
                                required property var modelData
                                label: modelData.binary ? modelData.label.replace(/ \(.*$/, "") : Translation.tr("This window")
                                on: root.backend === modelData.id
                                onActivated: root.backend = modelData.id
                            }
                        }
                    }
                }
                Column {
                    visible: PlayerState.foundSubtitles.length > 0
                    width: parent.width
                    spacing: Skin.px(10)
                    Txt { role: "heading"; size: 17; text: Translation.tr("Subtitles") }
                    Flow {
                        width: parent.width
                        spacing: Skin.px(6)
                        Choice { label: Translation.tr("None"); on: !PlayerState.selectedSubtitle; onActivated: PlayerState.selectedSubtitle = null }
                        Repeater {
                            model: PlayerState.foundSubtitles.slice(0, 14)
                            Choice { required property var modelData; label: modelData.name; on: PlayerState.selectedSubtitle?.url === modelData.url; onActivated: PlayerState.selectedSubtitle = modelData }
                        }
                    }
                }
                Column {
                    visible: !root.busy && (SourceStore.webSources.length > 0 || root.clis.length > 0)
                    width: parent.width
                    spacing: Skin.px(10)
                    Txt { role: "heading"; size: 17; text: Translation.tr("Look for it in") }
                    Flow {
                        width: parent.width
                        spacing: Skin.px(6)
                        Repeater {
                            model: SourceStore.webSources
                            Btn {
                                required property var modelData
                                icon: "open_in_new"; label: modelData.alias || modelData.name
                                onActivated: { const url = Sources.webSearchUrl(modelData.template, root.item.title); if (url) Qt.openUrlExternally(url) }
                            }
                        }
                        Repeater {
                            model: root.clis
                            Btn {
                                id: program
                                required property var modelData
                                readonly property bool here: modelData.category === "anime"
                                icon: here ? "search" : "terminal"; label: modelData.label
                                onActivated: start.restart()
                                Timer { id: start; interval: 0; onTriggered: program.here ? Programs.ask(program.modelData.id, "", root.backend) : Programs.openTerminal(program.modelData.id) }
                            }
                        }
                    }
                }
            }
        }
    }
}
