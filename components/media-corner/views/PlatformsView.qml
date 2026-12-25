pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Clean Live & Video Platforms view (YouTube, Twitch, Kick) loaded lazily on demand.
Flickable {
    id: root
    contentWidth: width
    contentHeight: col.implicitHeight + StudioSkin.padPage * 2
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: StScrollBar {}

    property string addPlatform: "youtube"
    property string channelName: ""
    property string channelHandleOrId: ""
    property string quickPlayUrl: ""
    property string formError: ""

    readonly property var profileChannels: ProfileStore.activeProfile ? (ProfileStore.activeProfile.channels || []) : []

    Component.onCompleted: CatalogService.ensurePlatformsLoaded()

    function submitChannel(): void {
        root.formError = ""
        const val = root.channelHandleOrId.trim()
        if (!val) { root.formError = Translation.tr("Enter a channel ID or username"); return }
        if (root.addPlatform === "youtube" && !val.startsWith("UC")) {
            root.formError = Translation.tr("Enter the YouTube channel ID starting with UC")
            return
        }
        ProfileStore.addChannel(
            root.addPlatform,
            root.addPlatform === "youtube" ? "" : val.replace(/^@/, ""),
            root.addPlatform === "youtube" ? val : "",
            root.channelName.trim() || val
        )
        root.channelName = ""
        root.channelHandleOrId = ""
        CatalogService.refreshPlatforms()
    }

    function playDirectLink(): void {
        const url = root.quickPlayUrl.trim()
        if (!url.startsWith("https://")) {
            root.formError = Translation.tr("Paste an HTTPS YouTube, Twitch, or Kick link")
            return
        }
        root.formError = ""
        PlayerState.beginWatch({
            id: "direct:" + Date.now(),
            kind: "video",
            title: url.replace(/^https?:\/\//, "").slice(0, 60),
            type: Translation.tr("Live & Video"),
            sourceType: "direct",
            streamPageUrl: url
        }, null)
    }

    ColumnLayout {
        id: col
        x: StudioSkin.padPage
        y: StudioSkin.gapMd
        width: root.width - StudioSkin.padPage * 2
        spacing: StudioSkin.gapLg

        RowLayout {
            Layout.fillWidth: true
            StText { text: Translation.tr("Live & Video"); role: "display"; Layout.fillWidth: true }
            StButton { label: Translation.tr("Refresh"); glyph: "refresh"; variant: "secondary"; compact: true; enabled: !CatalogService.platformsLoading; onClicked: CatalogService.refreshPlatforms() }
            StButton { label: Translation.tr("Accounts"); glyph: "key"; variant: "ghost"; compact: true; onClicked: MediaOptions.openSettings("sources") }
        }

        // Direct link quick player
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: quickRow.implicitHeight + StudioSkin.gapMd * 2
            radius: StudioSkin.radiusMd
            color: StudioSkin.surface
            border.width: 1
            border.color: StudioSkin.glassBorder

            RowLayout {
                id: quickRow
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapSm
                StIcon { glyph: "smart_display"; color: StudioSkin.brand }
                StField { Layout.fillWidth: true; text: root.quickPlayUrl; placeholderText: Translation.tr("Paste a YouTube, Twitch, or Kick URL…"); onEdited: v => root.quickPlayUrl = v; onAccepted: root.playDirectLink() }
                StButton { label: Translation.tr("Watch"); glyph: "play_arrow"; variant: "primary"; onClicked: root.playDirectLink() }
            }
        }

        // Follow channels for active profile
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: addCol.implicitHeight + StudioSkin.gapMd * 2
            radius: StudioSkin.radiusMd
            color: StudioSkin.surface
            border.width: 1
            border.color: StudioSkin.glassBorder

            ColumnLayout {
                id: addCol
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapSm

                RowLayout {
                    Layout.fillWidth: true
                    StText { text: Translation.tr("Follow Channels"); role: "heading"; Layout.fillWidth: true }
                    StPill { label: "YouTube"; selected: root.addPlatform === "youtube"; onClicked: root.addPlatform = "youtube" }
                    StPill { label: "Twitch"; selected: root.addPlatform === "twitch"; onClicked: root.addPlatform = "twitch" }
                    StPill { label: "Kick"; selected: root.addPlatform === "kick"; onClicked: root.addPlatform = "kick" }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StField { Layout.preferredWidth: Math.round(StudioSkin.unit * 14); text: root.channelName; placeholderText: Translation.tr("Name"); onEdited: v => root.channelName = v }
                    StField {
                        Layout.fillWidth: true
                        text: root.channelHandleOrId
                        placeholderText: root.addPlatform === "youtube" ? Translation.tr("Channel ID (UC…)") : Translation.tr("Username")
                        onEdited: v => root.channelHandleOrId = v
                        onAccepted: root.submitChannel()
                    }
                    StButton { label: Translation.tr("Follow"); glyph: "add"; variant: "brand"; onClicked: root.submitChannel() }
                }

                StText { visible: root.formError.length > 0; text: root.formError; role: "meta"; color: StudioSkin.danger }

                Flow {
                    visible: root.profileChannels.length > 0
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    Repeater {
                        model: root.profileChannels
                        Rectangle {
                            id: chip
                            required property var modelData
                            implicitHeight: Math.round(StudioSkin.controlH * 0.78)
                            implicitWidth: chipRow.implicitWidth + StudioSkin.gapMd
                            radius: StudioSkin.radiusPill
                            color: StudioSkin.card
                            border.width: 1
                            border.color: StudioSkin.edge
                            RowLayout {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: StudioSkin.gapXs
                                StText { text: String(chip.modelData.platform).toUpperCase() + " · " + String(chip.modelData.name); role: "micro" }
                                StIcon {
                                    glyph: "close"
                                    size: Math.round(StudioSkin.fontMicro * 1.3)
                                    color: StudioSkin.muted
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { ProfileStore.removeChannel(chip.modelData.id); CatalogService.refreshPlatforms() } }
                                }
                            }
                        }
                    }
                }
            }
        }

        StText { visible: CatalogService.platformsLoading; text: Translation.tr("Loading channels…"); color: StudioSkin.muted }
        StText { visible: CatalogService.platformsError.length > 0; text: CatalogService.platformsError; color: StudioSkin.danger; wrapMode: Text.WordWrap; Layout.fillWidth: true }

        MediaCarousel {
            Layout.fillWidth: true
            title: Translation.tr("Live Now & Latest")
            landscape: true
            items: CatalogService.platformItems
            onItemActivated: item => PlayerState.beginWatch(item, null)
        }
    }
}
