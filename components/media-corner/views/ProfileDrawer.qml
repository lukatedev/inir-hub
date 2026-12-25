pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Clean Liquid Glass Profile Slide-Over Drawer: Profile info, Switch Profiles, and Settings entries only.
// (Themes, Layouts, Liquid Glass, and Grid controls live exclusively in Settings -> Appearance.)
Item {
    id: root
    property bool open: MediaOptions.profileDrawerOpen
    anchors.fill: parent
    visible: root.open || slideX < root.width - 2
    z: 55

    readonly property int drawerW: Math.min(Math.round(StudioSkin.unit * 26), Math.round(root.width * 0.85))
    property real slideX: root.open ? (root.width - root.drawerW) : root.width
    Behavior on slideX { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        color: StudioSkin.scrimSoft
        opacity: root.open ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: StudioSkin.animMedium } }
        MouseArea { anchors.fill: parent; onClicked: { SoundEffects.playBack(); MediaOptions.profileDrawerOpen = false } }
    }

    LiquidGlass {
        x: root.slideX
        y: StudioSkin.gapSm
        width: root.drawerW - StudioSkin.gapSm
        height: root.height - StudioSkin.gapSm * 2
        cornerRadius: StudioSkin.radiusLg
        tint: StudioSkin.glass

        MouseArea { anchors.fill: parent }

        Flickable {
            anchors.fill: parent
            anchors.margins: StudioSkin.gapMd
            contentWidth: width
            contentHeight: drawerCol.implicitHeight + StudioSkin.gapLg
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: StScrollBar {}

            ColumnLayout {
                id: drawerCol
                width: parent.width
                spacing: StudioSkin.gapMd

                // Active Profile Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm

                    ProfileAvatar {
                        avatarSize: Math.round(StudioSkin.unit * 4.0)
                        photoUrl: String(ProfileStore.activeProfile.photoUrl || "")
                        glyph: String(ProfileStore.activeProfile.avatarGlyph || "person")
                        colorId: String(ProfileStore.activeProfile.avatarColor || "crimson")
                        border.width: 2
                        border.color: StudioSkin.glassBorder
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StText { text: String(ProfileStore.activeProfile.name || ""); role: "heading"; elide: Text.ElideRight; Layout.fillWidth: true }
                        StText {
                            text: "@" + String(ProfileStore.activeProfile.handle || "")
                            role: "micro"
                            color: StudioSkin.muted
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    StButton {
                        glyph: "close"
                        variant: "ghost"
                        compact: true
                        onClicked: { SoundEffects.playBack(); MediaOptions.profileDrawerOpen = false }
                    }
                }

                // Taste summary badges
                Flow {
                    visible: ProfileStore.favoriteGenres.length > 0
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    Repeater {
                        model: ProfileStore.favoriteGenres.slice(0, 4)
                        StBadge { required property string modelData; text: modelData; tone: "neutral" }
                    }
                }

                StButton {
                    Layout.fillWidth: true
                    label: Translation.tr("Switch or Manage Profiles")
                    glyph: "switch_account"
                    variant: "primary"
                    onClicked: {
                        SoundEffects.playSelect()
                        MediaOptions.profileDrawerOpen = false
                        MediaOptions.profileGateVisible = true
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: StudioSkin.edge }

                StText { text: Translation.tr("Settings"); role: "meta"; color: StudioSkin.muted; font.weight: Font.DemiBold }

                Repeater {
                    model: [
                        { id: "appearance",    glyph: "palette",       label: Translation.tr("Appearance & Effects"), sub: Translation.tr("Themes, Liquid Glass, motion & layout") },
                        { id: "performance",   glyph: "speed",         label: Translation.tr("Performance"),          sub: Translation.tr("Effects, skeletons & artwork memory") },
                        { id: "player",        glyph: "smart_display", label: Translation.tr("Player & Subtitles"),   sub: Translation.tr("Playback engine, quality & OpenSubtitles") },
                        { id: "accessibility", glyph: "accessibility", label: Translation.tr("Accessibility"),        sub: Translation.tr("Text size, contrast & reduced motion") },
                        { id: "sources",       glyph: "extension",     label: Translation.tr("Sources & Accounts"),   sub: Translation.tr("Add-ons, CLIs, servers & channels") }
                    ]
                    Rectangle {
                        id: sBtn
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: sRow.implicitHeight + StudioSkin.gapSm * 2
                        radius: StudioSkin.radiusMd
                        color: sm.containsMouse ? StudioSkin.cardHover : StudioSkin.card
                        border.width: 1
                        border.color: sm.containsMouse ? StudioSkin.glassBorder : StudioSkin.edge
                        scale: (!StudioSkin.reduceMotion && sm.containsMouse) ? 1.015 : 1.0
                        Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }
                        Behavior on scale { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutCubic } }

                        RowLayout {
                            id: sRow
                            anchors.fill: parent
                            anchors.margins: StudioSkin.gapSm
                            spacing: StudioSkin.gapSm
                            Rectangle {
                                width: Math.round(StudioSkin.unit * 2.5)
                                height: width
                                radius: StudioSkin.radiusSm
                                color: StudioSkin.surface
                                StIcon { anchors.centerIn: parent; glyph: sBtn.modelData.glyph; color: StudioSkin.brand; size: Math.round(StudioSkin.fontBody * 1.35) }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                StText { Layout.fillWidth: true; text: sBtn.modelData.label; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                StText { Layout.fillWidth: true; text: sBtn.modelData.sub; role: "micro"; color: StudioSkin.muted; elide: Text.ElideRight }
                            }
                            StIcon { glyph: "chevron_right"; color: StudioSkin.muted; size: Math.round(StudioSkin.fontBody * 1.15) }
                        }

                        MouseArea {
                            id: sm
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: SoundEffects.playNav()
                            onClicked: { SoundEffects.playSelect(); MediaOptions.openSettings(sBtn.modelData.id) }
                        }
                    }
                }
            }
        }
    }
}
