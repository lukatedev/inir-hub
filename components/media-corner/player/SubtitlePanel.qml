pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Near-native OpenSubtitles & Subtitle styling drawer inside the built-in video player.
Rectangle {
    id: root
    property var embeddedTracks: []
    property int activeEmbedded: -1
    signal selectEmbedded(int index)
    signal closeRequested()

    property string searchDraft: ""
    property string langFilter: MediaOptions.subtitleLanguage || "eng"

    radius: StudioSkin.radiusMd
    color: StudioSkin.surface
    border.width: 1
    border.color: StudioSkin.glassBorder
    clip: true

    MouseArea { anchors.fill: parent }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: StudioSkin.gapMd
        spacing: StudioSkin.gapSm

        RowLayout {
            Layout.fillWidth: true
            StIcon { glyph: "subtitles"; color: StudioSkin.brand }
            StText { text: Translation.tr("Subtitles & OpenSubtitles"); role: "subhead"; font.weight: Font.Bold; Layout.fillWidth: true }
            StButton { glyph: "close"; variant: "ghost"; compact: true; onClicked: root.closeRequested() }
        }

        // Live style & sync controls
        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            StText { text: Translation.tr("Size"); role: "micro"; color: StudioSkin.muted }
            StPill { label: "S"; selected: MediaOptions.playerSubSize === "sm"; onClicked: MediaOptions.set("playerSubSize", "sm") }
            StPill { label: "M"; selected: MediaOptions.playerSubSize === "md"; onClicked: MediaOptions.set("playerSubSize", "md") }
            StPill { label: "L"; selected: MediaOptions.playerSubSize === "lg"; onClicked: MediaOptions.set("playerSubSize", "lg") }
            StPill { label: "XL"; selected: MediaOptions.playerSubSize === "xl"; onClicked: MediaOptions.set("playerSubSize", "xl") }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            StText { text: Translation.tr("Sync"); role: "micro"; color: StudioSkin.muted }
            StButton { label: "-0.5s"; variant: "secondary"; compact: true; onClicked: PlayerState.subtitleDelay -= 0.5 }
            StText { text: (PlayerState.subtitleDelay >= 0 ? "+" : "") + PlayerState.subtitleDelay.toFixed(1) + "s"; role: "micro"; font.family: StudioSkin.fontMono }
            StButton { label: "+0.5s"; variant: "secondary"; compact: true; onClicked: PlayerState.subtitleDelay += 0.5 }
            StButton { label: Translation.tr("Reset"); variant: "ghost"; compact: true; onClicked: PlayerState.subtitleDelay = 0 }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            StPill { label: Translation.tr("Off"); selected: root.activeEmbedded < 0 && PlayerState.subtitleCues.length === 0; onClicked: { root.selectEmbedded(-1); PlayerState.clearExternalSubtitle() } }
            Repeater {
                model: root.embeddedTracks.length
                StPill {
                    required property int index
                    label: Translation.tr("Track %1").arg(index + 1)
                    selected: root.activeEmbedded === index
                    onClicked: { PlayerState.clearExternalSubtitle(); root.selectEmbedded(index) }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: StudioSkin.edge }

        // OpenSubtitles live search right inside playback
        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            StText { text: "OpenSubtitles"; role: "meta"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            StPill { label: "EN"; selected: root.langFilter === "eng"; onClicked: { root.langFilter = "eng"; PlayerState.searchOpenSubtitles(root.searchDraft, "eng") } }
            StPill { label: "ES"; selected: root.langFilter === "spa"; onClicked: { root.langFilter = "spa"; PlayerState.searchOpenSubtitles(root.searchDraft, "spa") } }
            StPill { label: "PT"; selected: root.langFilter === "por"; onClicked: { root.langFilter = "por"; PlayerState.searchOpenSubtitles(root.searchDraft, "por") } }
            StPill { label: "FR"; selected: root.langFilter === "fre"; onClicked: { root.langFilter = "fre"; PlayerState.searchOpenSubtitles(root.searchDraft, "fre") } }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            StField {
                Layout.fillWidth: true
                text: root.searchDraft
                placeholderText: PlayerState.currentItem ? String(PlayerState.currentItem.title || "") : Translation.tr("Search subtitles…")
                onEdited: v => root.searchDraft = v
                onAccepted: PlayerState.searchOpenSubtitles(root.searchDraft, root.langFilter)
            }
            StButton {
                glyph: "search"
                variant: "brand"
                compact: true
                enabled: !PlayerState.openSubLoading
                onClicked: PlayerState.searchOpenSubtitles(root.searchDraft, root.langFilter)
            }
        }

        StText { visible: PlayerState.openSubLoading; text: Translation.tr("Searching OpenSubtitles…"); role: "micro"; color: StudioSkin.muted }
        StText { visible: PlayerState.openSubError.length > 0; text: PlayerState.openSubError; role: "micro"; color: StudioSkin.danger; wrapMode: Text.WordWrap; Layout.fillWidth: true }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: PlayerState.openSubResults
            ScrollBar.vertical: StScrollBar {}

            delegate: Rectangle {
                id: subRow
                required property var modelData
                width: ListView.view.width
                height: Math.round(StudioSkin.unit * 2.8)
                radius: StudioSkin.radiusSm
                color: sm.containsMouse ? StudioSkin.cardHover : StudioSkin.card
                border.width: 1
                border.color: PlayerState.activeSubLabel === subRow.modelData.name ? StudioSkin.brand : StudioSkin.edge

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: StudioSkin.gapSm
                    anchors.rightMargin: StudioSkin.gapSm
                    spacing: StudioSkin.gapXs
                    StText { Layout.fillWidth: true; text: String(subRow.modelData.name || ""); role: "micro"; elide: Text.ElideRight }
                    StBadge { text: String(subRow.modelData.lang || "").toUpperCase() }
                }

                MouseArea {
                    id: sm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectEmbedded(-1)
                        PlayerState.applyOpenSubtitle(subRow.modelData)
                    }
                }
            }
        }
    }
}
