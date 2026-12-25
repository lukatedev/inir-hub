pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Clean VisionOS / Apple TV+ header: < > history, Liquid Glass search capsule, notification bell, and profile trigger.
Item {
    id: root
    implicitHeight: StudioSkin.navHeight

    function focusSearch(): void { searchBox.focusField() }

    Rectangle {
        anchors.fill: parent
        color: StudioSkin.glass
        Rectangle {
            visible: StudioSkin.liquidGlass
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 1
            color: StudioSkin.heroInk
            opacity: StudioSkin.dark ? 0.14 : 0.4
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: StudioSkin.edge
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: StudioSkin.padPage
        anchors.rightMargin: StudioSkin.padPage
        spacing: StudioSkin.gapMd

        // Back / Forward history arrows (< >)
        RowLayout {
            spacing: StudioSkin.gapXs
            StButton {
                glyph: "chevron_left"
                variant: "ghost"
                compact: true
                enabled: MediaOptions.canGoBack
                onClicked: { SoundEffects.playBack(); MediaOptions.goBack() }
            }
            StButton {
                glyph: "chevron_right"
                variant: "ghost"
                compact: true
                enabled: MediaOptions.canGoForward
                onClicked: { SoundEffects.playNav(); MediaOptions.goForward() }
            }
        }

        // Brand Logo -> opens / closes the Liquid Glass Sidebar
        Rectangle {
            implicitWidth: brandRow.implicitWidth + StudioSkin.gapMd
            implicitHeight: Math.round(StudioSkin.controlH * 0.94)
            radius: StudioSkin.radiusPill
            color: MediaOptions.sidebarOpen ? StudioSkin.cardHover : (logoMouse.containsMouse ? StudioSkin.cardHover : "transparent")
            border.width: (MediaOptions.sidebarOpen || logoMouse.containsMouse) ? 1 : 0
            border.color: StudioSkin.glassBorder
            Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }

            RowLayout {
                id: brandRow
                anchors.centerIn: parent
                spacing: StudioSkin.gapXs
                Rectangle {
                    width: Math.round(StudioSkin.unit * 2.0)
                    height: width
                    radius: StudioSkin.radiusSm
                    color: StudioSkin.brand
                    StIcon { anchors.centerIn: parent; glyph: MediaOptions.sidebarOpen ? "menu_open" : "play_arrow"; size: Math.round(StudioSkin.unit * 1.3); color: StudioSkin.onBrand }
                }
                StText { text: Translation.tr("Media Corner"); role: "subhead"; font.weight: Font.Bold }
            }
            MouseArea {
                id: logoMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    SoundEffects.playSelect()
                    MediaOptions.closeShowcase()
                    MediaOptions.profileDrawerOpen = false
                    MediaOptions.notificationsOpen = false
                    MediaOptions.sidebarOpen = !MediaOptions.sidebarOpen
                }
            }
        }

        // Search Capsule
        StField {
            id: searchBox
            Layout.fillWidth: true
            Layout.maximumWidth: Math.round(StudioSkin.unit * 26)
            radius: StudioSkin.radiusPill
            glyph: "search"
            placeholderText: Translation.tr("Search movies, anime, manga, books…")
            text: MediaOptions.query
            onEdited: val => {
                if (val.trim().length > 0) MediaOptions.openSearch(val)
                else if (MediaOptions.place === "search") MediaOptions.navigate("home")
            }
            onAccepted: if (text.trim().length > 0) MediaOptions.openSearch(text)
        }

        Item { Layout.fillWidth: true }

        // Notification Bell
        Item {
            implicitWidth: Math.round(StudioSkin.controlH * 0.96)
            implicitHeight: implicitWidth

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: MediaOptions.notificationsOpen ? StudioSkin.brand : (bellMouse.containsMouse ? StudioSkin.cardHover : StudioSkin.card)
                border.width: 1
                border.color: StudioSkin.glassBorder
                Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }
                StIcon {
                    anchors.centerIn: parent
                    glyph: NotificationStore.unreadCount > 0 ? "notifications_active" : "notifications"
                    size: Math.round(StudioSkin.fontBody * 1.35)
                    color: MediaOptions.notificationsOpen ? StudioSkin.onBrand : StudioSkin.text
                }
            }

            Rectangle {
                visible: NotificationStore.unreadCount > 0
                anchors.top: parent.top
                anchors.right: parent.right
                width: Math.round(StudioSkin.unit * 0.85)
                height: width
                radius: width / 2
                color: StudioSkin.danger
                border.width: 2
                border.color: StudioSkin.canvas
            }

            MouseArea {
                id: bellMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    SoundEffects.playSelect()
                    MediaOptions.profileDrawerOpen = false
                    MediaOptions.notificationsOpen = !MediaOptions.notificationsOpen
                }
            }
        }

        // Profile Capsule -> opens clean Slide-Over Drawer
        Rectangle {
            implicitHeight: Math.round(StudioSkin.controlH * 0.96)
            implicitWidth: profRow.implicitWidth + StudioSkin.gapMd * 1.3
            radius: StudioSkin.radiusPill
            color: MediaOptions.profileDrawerOpen ? StudioSkin.cardHover : (profMouse.containsMouse ? StudioSkin.cardHover : StudioSkin.card)
            border.width: 1
            border.color: MediaOptions.profileDrawerOpen ? StudioSkin.brand : StudioSkin.glassBorder
            Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }

            RowLayout {
                id: profRow
                anchors.centerIn: parent
                spacing: StudioSkin.gapSm

                ProfileAvatar {
                    avatarSize: Math.round(StudioSkin.unit * 2.0)
                    photoUrl: String(ProfileStore.activeProfile.photoUrl || "")
                    glyph: String(ProfileStore.activeProfile.avatarGlyph || "person")
                    colorId: String(ProfileStore.activeProfile.avatarColor || "crimson")
                }

                ColumnLayout {
                    spacing: -1
                    StText { text: String(ProfileStore.activeProfile.name || ""); role: "meta"; font.weight: Font.DemiBold }
                    StText {
                        visible: String(ProfileStore.activeProfile.handle || "").length > 0
                        text: "@" + String(ProfileStore.activeProfile.handle || "")
                        role: "micro"
                        color: StudioSkin.muted
                    }
                }

                StIcon {
                    glyph: MediaOptions.profileDrawerOpen ? "expand_less" : "expand_more"
                    size: Math.round(StudioSkin.fontBody * 1.15)
                    color: StudioSkin.muted
                }
            }

            MouseArea {
                id: profMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    SoundEffects.playSelect()
                    MediaOptions.notificationsOpen = false
                    MediaOptions.profileDrawerOpen = !MediaOptions.profileDrawerOpen
                }
            }
        }
    }
}
