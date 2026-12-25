pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/SourceLogic.js" as Sources

// Stream & Player Picker Sheet: choose Built-in / mpv / VLC, Stremio add-on streams, subtitles, optional CLIs, or Web search.
StSheet {
    id: root
    open: MediaOptions.watchSheetOpen
    title: PlayerState.currentItem ? Translation.tr("Watch %1").arg(PlayerState.currentItem.title) : Translation.tr("Watch")
    sheetWidth: Math.round(StudioSkin.unit * 46)
    onCloseRequested: MediaOptions.watchSheetOpen = false

    property string chosenBackend: MediaOptions.defaultPlayer

    // Player selector pills
    ColumnLayout {
        Layout.fillWidth: true
        spacing: StudioSkin.gapXs
        StText { text: Translation.tr("Play with"); role: "meta"; color: StudioSkin.muted }
        Flow {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            Repeater {
                model: SourceStore.allowedPlayers()
                StPill {
                    required property var modelData
                    readonly property bool available: modelData.id === "builtin" || Boolean(SourceStore.detectedTools[modelData.binary])
                    label: modelData.label + (available ? "" : " (" + Translation.tr("not installed") + ")")
                    selected: root.chosenBackend === modelData.id
                    enabled: available
                    onClicked: root.chosenBackend = modelData.id
                }
            }
        }
    }

    // Loading & error messages
    StText {
        visible: PlayerState.phase === "finding" || PlayerState.phase === "resolving"
        text: PlayerState.statusNote.length > 0 ? PlayerState.statusNote : Translation.tr("Searching your enabled sources for streams…")
        color: StudioSkin.muted
    }

    StText {
        visible: PlayerState.errorMessage.length > 0
        Layout.fillWidth: true
        text: PlayerState.errorMessage
        color: StudioSkin.danger
        wrapMode: Text.WordWrap
    }

    // Subtitle selection (if any subtitle add-ons returned tracks)
    ColumnLayout {
        visible: PlayerState.foundSubtitles.length > 0
        Layout.fillWidth: true
        spacing: StudioSkin.gapXs
        StText { text: Translation.tr("Subtitles"); role: "meta"; color: StudioSkin.muted }
        Flow {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            StPill {
                label: Translation.tr("Off")
                selected: PlayerState.selectedSubtitle === null
                onClicked: PlayerState.selectedSubtitle = null
            }
            Repeater {
                model: PlayerState.foundSubtitles.slice(0, 12)
                StPill {
                    required property var modelData
                    label: modelData.name + " (" + modelData.lang + ")"
                    selected: PlayerState.selectedSubtitle === modelData
                    onClicked: PlayerState.selectedSubtitle = modelData
                }
            }
        }
    }

    // Streams from user's Stremio add-ons / resolved direct streams
    ColumnLayout {
        Layout.fillWidth: true
        spacing: StudioSkin.gapXs
        StText {
            text: Translation.tr("Available Streams (%1)").arg(PlayerState.foundStreams.length)
            role: "subhead"
            font.weight: Font.DemiBold
        }

        StText {
            visible: PlayerState.phase === "choosing" && PlayerState.foundStreams.length === 0
            Layout.fillWidth: true
            text: SourceStore.stremioStreamAddons.length === 0
                ? Translation.tr("No Stremio add-ons added yet. Add your own in Sources, or launch an optional CLI / web source below.")
                : Translation.tr("Your add-ons returned no playable HTTPS streams for this title.")
            role: "meta"
            color: StudioSkin.muted
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: PlayerState.foundStreams.slice(0, 24)
            Rectangle {
                id: sRow
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: sLayout.implicitHeight + StudioSkin.gapSm * 2
                radius: StudioSkin.radiusSm
                color: sMouse.containsMouse ? StudioSkin.cardHover : StudioSkin.card
                border.width: 1
                border.color: StudioSkin.edge

                RowLayout {
                    id: sLayout
                    anchors.fill: parent
                    anchors.margins: StudioSkin.gapSm
                    spacing: StudioSkin.gapSm
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StText { Layout.fillWidth: true; text: String(sRow.modelData.name || "Stream"); font.weight: Font.Medium; elide: Text.ElideRight }
                        StText { Layout.fillWidth: true; text: String(sRow.modelData.source) + " · " + String(sRow.modelData.host); role: "micro"; color: StudioSkin.muted; elide: Text.ElideRight }
                    }
                    StButton {
                        label: Translation.tr("Play")
                        glyph: "play_arrow"
                        variant: "primary"
                        compact: true
                        onClicked: PlayerState.playStream(sRow.modelData, root.chosenBackend, true)
                    }
                }

                MouseArea {
                    id: sMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PlayerState.playStream(sRow.modelData, root.chosenBackend, true)
                }
            }
        }
    }

    // Optional user-installed CLI bridges (ani-cli, ani-cli-mx, mov-cli)
    ColumnLayout {
        visible: SourceStore.optionalClis().some(c => SourceStore.isCliEnabled(c.id))
        Layout.fillWidth: true
        spacing: StudioSkin.gapXs
        StText { text: Translation.tr("Optional CLI Providers"); role: "subhead"; font.weight: Font.DemiBold }
        Flow {
            Layout.fillWidth: true
            spacing: StudioSkin.gapSm
            Repeater {
                model: SourceStore.optionalClis()
                StButton {
                    required property var modelData
                    visible: SourceStore.isCliEnabled(modelData.id)
                    label: Translation.tr("Open in %1").arg(modelData.label)
                    glyph: "terminal"
                    variant: "secondary"
                    compact: true
                    onClicked: if (PlayerState.currentItem) PlayerState.launchOptionalCli(modelData.id, PlayerState.currentItem.title)
                }
            }
        }
    }

    // User-added web search templates
    ColumnLayout {
        visible: SourceStore.webSources.length > 0
        Layout.fillWidth: true
        spacing: StudioSkin.gapXs
        StText { text: Translation.tr("Web Search Sources"); role: "subhead"; font.weight: Font.DemiBold }
        Flow {
            Layout.fillWidth: true
            spacing: StudioSkin.gapSm
            Repeater {
                model: SourceStore.webSources
                StButton {
                    required property var modelData
                    label: modelData.alias || modelData.name
                    glyph: "open_in_new"
                    variant: "ghost"
                    compact: true
                    onClicked: {
                        const url = Sources.webSearchUrl(modelData.template, PlayerState.currentItem ? PlayerState.currentItem.title : "")
                        if (url) Qt.openUrlExternally(url)
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        StButton {
            label: Translation.tr("Manage Sources")
            glyph: "extension"
            variant: "ghost"
            onClicked: { MediaOptions.watchSheetOpen = false; MediaOptions.navigate("sources") }
        }
        Item { Layout.fillWidth: true }
        StButton { label: Translation.tr("Close"); variant: "secondary"; onClicked: MediaOptions.watchSheetOpen = false }
    }
}
