import QtQuick
import qs.services
import "../ui"
import "../state"

// Subtitles: the ones in the film, the ones the sources sent, or a search on OpenSubtitles.
Rectangle {
    id: root

    property var media: null
    property Item view: null
    function enter(): void { Nav.focus(first) }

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

            Txt { role: "heading"; text: Translation.tr("Subtitles") }
            Flow {
                width: parent.width
                spacing: Skin.px(6)
                Choice {
                    id: first
                    label: Translation.tr("None")
                    on: PlayerState.subtitleCues.length === 0 && (root.media?.activeSubtitleTrack ?? -1) < 0
                    onActivated: { PlayerState.clearExternalSubtitle(); root.media.activeSubtitleTrack = -1 }
                }
                Repeater {
                    model: root.media?.subtitleTracks ?? []
                    Choice {
                        required property var modelData
                        required property int index
                        label: modelData.stringValue(6) || Translation.tr("Track %1").arg(index + 1) // 6 is QMediaMetaData.Language
                        on: root.media.activeSubtitleTrack === index
                        onActivated: { PlayerState.clearExternalSubtitle(); root.media.activeSubtitleTrack = index }
                    }
                }
                Repeater {
                    model: PlayerState.foundSubtitles.slice(0, 12)
                    Choice {
                        required property var modelData
                        label: modelData.name
                        on: PlayerState.activeSubLabel === modelData.name
                        onActivated: { root.media.activeSubtitleTrack = -1; PlayerState.loadExternalSubtitle(modelData.url, modelData.name) }
                    }
                }
            }
            Item {
                width: parent.width; height: Skin.px(38)
                Txt { anchors.verticalCenter: parent.verticalCenter; role: "label"; text: Translation.tr("Size") }
                Row {
                    anchors.right: parent.right
                    spacing: Skin.px(6)
                    Repeater {
                        model: [["sm", "S"], ["md", "M"], ["lg", "L"], ["xl", "XL"]]
                        Choice { required property var modelData; label: modelData[1]; on: Corner.playerSubSize === modelData[0]; onActivated: Corner.set("playerSubSize", modelData[0]) }
                    }
                }
            }
            Item {
                width: parent.width; height: Skin.px(44)
                Txt { anchors.verticalCenter: parent.verticalCenter; role: "label"; text: Translation.tr("Timing") }
                Row {
                    anchors.right: parent.right
                    spacing: Skin.px(6)
                    IconBtn { icon: "remove"; label: Translation.tr("Half a second earlier"); onActivated: PlayerState.subtitleDelay -= 0.5 }
                    Txt { width: Skin.px(56); anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter; role: "label"; text: Translation.tr("%1 s").arg(PlayerState.subtitleDelay.toFixed(1)) }
                    IconBtn { icon: "add"; label: Translation.tr("Half a second later"); onActivated: PlayerState.subtitleDelay += 0.5 }
                }
            }
            Rectangle { width: parent.width; height: 1; color: Skin.rule }
            Field { id: words; width: parent.width; icon: "search"; label: Translation.tr("Search OpenSubtitles"); hint: PlayerState.currentItem?.title ?? ""; onAccepted: PlayerState.searchOpenSubtitles(words.text, Corner.subtitleLanguage) }
            Btn {
                visible: !PlayerState.openSubLoading
                label: Translation.tr("Search in %1").arg(Qt.locale(({ eng: "en", spa: "es", por: "pt", fre: "fr", deu: "de", ita: "it", jpn: "ja" })[Corner.subtitleLanguage] ?? "en").nativeLanguageName)
                onActivated: PlayerState.searchOpenSubtitles(words.text, Corner.subtitleLanguage)
            }
            Beam { visible: PlayerState.openSubLoading; running: visible; width: parent.width }
            Txt { visible: PlayerState.openSubError.length > 0; width: parent.width; text: PlayerState.openSubError; color: Skin.exit; wrapMode: Text.Wrap }
            Column {
                width: parent.width
                spacing: Skin.px(4)
                Repeater {
                    model: PlayerState.openSubResults
                    Btn { id: hit; required property var modelData; width: parent.width; bare: true; on: PlayerState.activeSubLabel === modelData.name; Accessible.name: modelData.name
                        Txt { anchors { fill: parent; leftMargin: Skin.px(12); rightMargin: Skin.px(12) } verticalAlignment: Text.AlignVCenter; text: hit.modelData.name }
                        onActivated: PlayerState.applyOpenSubtitle(hit.modelData)
                    }
                }
            }
        }
    }
}
