pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/StreamsLogic.js" as Streams

// Clean, jargon-free Sources & Accounts panel (Stremio add-ons, OPDS/Suwayomi/RSS/JSON/Local, CLIs, Platform accounts).
Flickable {
    id: root
    contentWidth: width
    contentHeight: col.implicitHeight + StudioSkin.padPage * 2
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: StScrollBar {}

    property string stremioUrl: ""
    property var stremioPreview: null
    property string stremioError: ""
    property bool stremioBusy: false

    property string genericType: "opds"
    property string genericName: ""
    property string genericAddr: ""
    property bool genericAllowLocal: false
    property string genericError: ""

    property string ytKeyDraft: ""
    property string twitchClientDraft: ""
    property string twitchTokenDraft: ""
    property string kickTokenDraft: ""

    readonly property var sourceTypes: [
        { id: "opds",         label: "OPDS" },
        { id: "suwayomi",     label: "Suwayomi" },
        { id: "json-catalog", label: "JSON Catalog" },
        { id: "rss",          label: "RSS / Atom" },
        { id: "local-folder", label: Translation.tr("Local Folder") },
        { id: "web",          label: Translation.tr("Web Search") }
    ]

    function inspectAddon(): void {
        root.stremioError = ""
        root.stremioPreview = null
        root.stremioBusy = true
        SourceStore.inspectStremioAddon(root.stremioUrl, (preview, err) => {
            root.stremioBusy = false
            root.stremioError = err
            root.stremioPreview = preview
        })
    }

    function addGeneric(): void {
        root.genericError = SourceStore.addGenericSource(
            root.genericType, root.genericName, root.genericAddr, "all",
            root.genericAllowLocal || root.genericType === "suwayomi"
        )
        if (root.genericError.length === 0) {
            root.genericName = ""
            root.genericAddr = ""
            CatalogService.refreshCustomSources()
        }
    }

    ColumnLayout {
        id: col
        x: StudioSkin.padPage
        y: StudioSkin.gapSm
        width: root.width - StudioSkin.padPage * 2
        spacing: StudioSkin.gapLg

        StText { text: Translation.tr("Sources & Accounts"); role: "display" }

        // Connected sources
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: listCol.implicitHeight + StudioSkin.gapMd * 2
            radius: StudioSkin.radiusMd
            color: StudioSkin.surface
            border.width: 1
            border.color: StudioSkin.glassBorder

            ColumnLayout {
                id: listCol
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapSm

                RowLayout {
                    Layout.fillWidth: true
                    StText { text: Translation.tr("Connected Sources (%1)").arg(SourceStore.list.length); role: "heading"; Layout.fillWidth: true }
                    StButton { label: Translation.tr("Refresh"); glyph: "refresh"; variant: "secondary"; compact: true; enabled: !CatalogService.customLoading; onClicked: CatalogService.refreshCustomSources() }
                }

                StText { visible: SourceStore.list.length === 0; text: Translation.tr("No sources connected yet"); role: "meta"; color: StudioSkin.muted }

                Repeater {
                    model: SourceStore.list
                    Rectangle {
                        id: sItem
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        implicitHeight: sRow.implicitHeight + StudioSkin.gapSm * 2
                        radius: StudioSkin.radiusSm
                        color: StudioSkin.card
                        border.width: 1
                        border.color: StudioSkin.edge
                        RowLayout {
                            id: sRow
                            anchors.fill: parent
                            anchors.margins: StudioSkin.gapSm
                            spacing: StudioSkin.gapSm
                            StSwitch { checked: sItem.modelData.on; onToggled: { SourceStore.toggle(sItem.modelData.id); CatalogService.refreshCustomSources() } }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                StText { text: sItem.modelData.alias || sItem.modelData.name; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                                StText { text: String(sItem.modelData.type).toUpperCase() + " · " + String(sItem.modelData.path || Streams.hostOf(sItem.modelData.url || sItem.modelData.template)); role: "micro"; color: StudioSkin.muted; elide: Text.ElideRight; Layout.fillWidth: true }
                            }
                            StButton { glyph: "keyboard_arrow_up"; variant: "ghost"; compact: true; enabled: sItem.index > 0; onClicked: SourceStore.move(sItem.index, -1) }
                            StButton { glyph: "keyboard_arrow_down"; variant: "ghost"; compact: true; enabled: sItem.index < SourceStore.list.length - 1; onClicked: SourceStore.move(sItem.index, 1) }
                            StButton { glyph: "delete"; variant: "ghost"; compact: true; onClicked: { SourceStore.remove(sItem.modelData.id); CatalogService.refreshCustomSources() } }
                        }
                    }
                }
            }
        }

        // Stremio Add-on
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: stremioCol.implicitHeight + StudioSkin.gapMd * 2
            radius: StudioSkin.radiusMd
            color: StudioSkin.surface
            border.width: 1
            border.color: StudioSkin.glassBorder

            ColumnLayout {
                id: stremioCol
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapSm
                StText { text: Translation.tr("Stremio Add-ons"); role: "heading" }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StField { Layout.fillWidth: true; text: root.stremioUrl; placeholderText: "https://addon.example.com/manifest.json"; onEdited: v => root.stremioUrl = v; onAccepted: root.inspectAddon() }
                    StButton { label: root.stremioBusy ? Translation.tr("Checking…") : Translation.tr("Add"); glyph: "add"; variant: "brand"; enabled: !root.stremioBusy && root.stremioUrl.trim().length > 0; onClicked: root.inspectAddon() }
                }
                StText { visible: root.stremioError.length > 0; text: root.stremioError; role: "meta"; color: StudioSkin.danger; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Rectangle {
                    visible: root.stremioPreview !== null
                    Layout.fillWidth: true
                    implicitHeight: prevCol.implicitHeight + StudioSkin.gapMd * 2
                    radius: StudioSkin.radiusSm
                    color: StudioSkin.card
                    border.width: 1
                    border.color: StudioSkin.brand
                    ColumnLayout {
                        id: prevCol
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapMd
                        spacing: StudioSkin.gapXs
                        StText { text: root.stremioPreview ? String(root.stremioPreview.info.name || "") : ""; font.weight: Font.Bold }
                        StText { text: root.stremioPreview ? (root.stremioPreview.info.types || []).join(" · ") : ""; role: "meta"; color: StudioSkin.muted }
                        RowLayout {
                            spacing: StudioSkin.gapSm
                            StButton { label: Translation.tr("Confirm"); variant: "primary"; compact: true; onClicked: { if (SourceStore.addStremioPreview(root.stremioPreview)) { root.stremioPreview = null; root.stremioUrl = "" } } }
                            StButton { label: Translation.tr("Cancel"); variant: "ghost"; compact: true; onClicked: root.stremioPreview = null }
                        }
                    }
                }
            }
        }

        // Catalog, Manga/Book Server, Feed or Local Folder
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: genCol.implicitHeight + StudioSkin.gapMd * 2
            radius: StudioSkin.radiusMd
            color: StudioSkin.surface
            border.width: 1
            border.color: StudioSkin.glassBorder

            ColumnLayout {
                id: genCol
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapSm
                StText { text: Translation.tr("Catalogs, Servers & Local Media"); role: "heading" }
                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    Repeater {
                        model: root.sourceTypes
                        StPill { required property var modelData; label: modelData.label; selected: root.genericType === modelData.id; onClicked: root.genericType = modelData.id }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StField { Layout.preferredWidth: Math.round(StudioSkin.unit * 14); text: root.genericName; placeholderText: Translation.tr("Name"); onEdited: v => root.genericName = v }
                    StField {
                        Layout.fillWidth: true
                        text: root.genericAddr
                        placeholderText: root.genericType === "local-folder" ? "/home/user/Media"
                            : root.genericType === "suwayomi" ? "http://127.0.0.1:4567"
                            : root.genericType === "web" ? "https://example.com/search?q=%s"
                            : "https://example.com/catalog.xml"
                        onEdited: v => root.genericAddr = v
                        onAccepted: root.addGeneric()
                    }
                    StButton { label: Translation.tr("Add"); glyph: "add"; variant: "brand"; onClicked: root.addGeneric() }
                }
                RowLayout {
                    visible: root.genericType === "opds" || root.genericType === "rss" || root.genericType === "json-catalog"
                    spacing: StudioSkin.gapSm
                    StSwitch { checked: root.genericAllowLocal; onToggled: root.genericAllowLocal = !root.genericAllowLocal }
                    StText { text: Translation.tr("Local network server"); role: "meta"; color: StudioSkin.muted }
                }
                StText { visible: root.genericError.length > 0; text: root.genericError; role: "meta"; color: StudioSkin.danger; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            }
        }

        // CLI Integrations
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: cliCol.implicitHeight + StudioSkin.gapMd * 2
            radius: StudioSkin.radiusMd
            color: StudioSkin.surface
            border.width: 1
            border.color: StudioSkin.glassBorder

            ColumnLayout {
                id: cliCol
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapSm
                RowLayout {
                    Layout.fillWidth: true
                    StText { text: Translation.tr("CLI Providers"); role: "heading"; Layout.fillWidth: true }
                    StButton { label: Translation.tr("Rescan"); glyph: "refresh"; variant: "ghost"; compact: true; onClicked: SourceStore.detectTools() }
                }
                Repeater {
                    model: SourceStore.optionalClis()
                    RowLayout {
                        required property var modelData
                        readonly property bool installed: Boolean(SourceStore.detectedTools[modelData.binary])
                        Layout.fillWidth: true
                        spacing: StudioSkin.gapSm
                        StSwitch { enabled: installed; checked: SourceStore.isCliEnabled(modelData.id); onToggled: SourceStore.toggleCli(modelData.id) }
                        StText { Layout.fillWidth: true; text: modelData.label; font.weight: Font.Medium }
                        StBadge { text: installed ? Translation.tr("Ready") : Translation.tr("Not found"); tone: installed ? "match" : "neutral" }
                    }
                }
            }
        }

        // Connected Platform Accounts (clean copy)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: credCol.implicitHeight + StudioSkin.gapMd * 2
            radius: StudioSkin.radiusMd
            color: StudioSkin.surface
            border.width: 1
            border.color: StudioSkin.glassBorder

            ColumnLayout {
                id: credCol
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapSm
                StText { text: Translation.tr("Connected Accounts"); role: "heading" }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StField { Layout.fillWidth: true; echoMode: TextInput.Password; text: root.ytKeyDraft; placeholderText: MediaOptions.secretStatus.youtubeApiKey ? Translation.tr("YouTube connected") : Translation.tr("YouTube API key"); onEdited: v => root.ytKeyDraft = v }
                    StButton { label: Translation.tr("Save"); variant: "secondary"; compact: true; onClicked: { MediaOptions.saveSecret("youtubeApiKey", root.ytKeyDraft); root.ytKeyDraft = "" } }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StField { Layout.fillWidth: true; echoMode: TextInput.Password; text: root.twitchClientDraft; placeholderText: MediaOptions.secretStatus.twitchClientId ? Translation.tr("Twitch Client ID connected") : Translation.tr("Twitch Client ID"); onEdited: v => root.twitchClientDraft = v }
                    StButton { label: Translation.tr("Save"); variant: "secondary"; compact: true; onClicked: { MediaOptions.saveSecret("twitchClientId", root.twitchClientDraft); root.twitchClientDraft = "" } }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StField { Layout.fillWidth: true; echoMode: TextInput.Password; text: root.twitchTokenDraft; placeholderText: MediaOptions.secretStatus.twitchToken ? Translation.tr("Twitch Token connected") : Translation.tr("Twitch OAuth Token"); onEdited: v => root.twitchTokenDraft = v }
                    StButton { label: Translation.tr("Save"); variant: "secondary"; compact: true; onClicked: { MediaOptions.saveSecret("twitchToken", root.twitchTokenDraft); root.twitchTokenDraft = "" } }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StField { Layout.fillWidth: true; echoMode: TextInput.Password; text: root.kickTokenDraft; placeholderText: MediaOptions.secretStatus.kickToken ? Translation.tr("Kick connected") : Translation.tr("Kick API Token"); onEdited: v => root.kickTokenDraft = v }
                    StButton { label: Translation.tr("Save"); variant: "secondary"; compact: true; onClicked: { MediaOptions.saveSecret("kickToken", root.kickTokenDraft); root.kickTokenDraft = "" } }
                }
            }
        }
    }
}
