pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Auto-hidden Liquid Glass Sidebar Overlay (z: 62):
// Opens ONLY when clicking the Media Corner logo or pressing Left from the left edge / Tab.
// Everything behind it blurs via MultiEffect in StudioBody. Fully keyboard-navigable (Up/Down/Enter/Right/Esc).
Item {
    id: root
    property bool open: MediaOptions.sidebarOpen
    anchors.fill: parent
    visible: root.open || slideX > -drawerW + 2
    z: 62
    focus: root.open

    readonly property int drawerW: Math.round(StudioSkin.unit * 17.5)
    property real slideX: root.open ? StudioSkin.gapSm : -root.drawerW
    property int focusedIdx: 0
    Behavior on slideX { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }

    readonly property var navItems: [
        { id: "home",     label: Translation.tr("Home"),         glyph: "home" },
        { id: "continue", label: Translation.tr("Continue"),     glyph: "history" },
        { id: "genres",   label: Translation.tr("Genres"),       glyph: "category" },
        { id: "movies",   label: Translation.tr("Movies & TV"),  glyph: "movie" },
        { id: "anime",    label: Translation.tr("Anime"),        glyph: "animation" },
        { id: "live",     label: Translation.tr("Live & Video"), glyph: "live_tv" },
        { id: "manga",    label: Translation.tr("Manga"),        glyph: "menu_book" },
        { id: "books",    label: Translation.tr("Books"),        glyph: "auto_stories" },
        { id: "mylist",   label: Translation.tr("My List"),      glyph: "bookmark" }
    ]

    onOpenChanged: {
        if (root.open) {
            for (let i = 0; i < root.navItems.length; i++) {
                if (root.navItems[i].id === MediaOptions.place) { root.focusedIdx = i; break }
            }
            root.forceActiveFocus()
        }
    }

    Keys.onUpPressed: {
        root.focusedIdx = (root.focusedIdx - 1 + root.navItems.length) % root.navItems.length
        SoundEffects.playNav()
    }
    Keys.onDownPressed: {
        root.focusedIdx = (root.focusedIdx + 1) % root.navItems.length
        SoundEffects.playNav()
    }
    Keys.onRightPressed: {
        SoundEffects.playBack()
        MediaOptions.sidebarOpen = false
    }
    Keys.onReturnPressed: {
        SoundEffects.playSelect()
        MediaOptions.navigate(root.navItems[root.focusedIdx].id)
    }
    Keys.onEnterPressed: {
        SoundEffects.playSelect()
        MediaOptions.navigate(root.navItems[root.focusedIdx].id)
    }

    // Translucent click-to-dismiss veil over the blurred app content
    Rectangle {
        anchors.fill: parent
        color: StudioSkin.scrimSoft
        opacity: root.open ? 0.55 : 0.0
        Behavior on opacity { NumberAnimation { duration: StudioSkin.animMedium } }
        MouseArea { anchors.fill: parent; onClicked: { SoundEffects.playBack(); MediaOptions.sidebarOpen = false } }
    }

    LiquidGlass {
        x: root.slideX
        y: StudioSkin.gapSm
        width: root.drawerW
        height: root.height - StudioSkin.gapSm * 2
        cornerRadius: StudioSkin.radiusLg
        tint: StudioSkin.glass

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: StudioSkin.gapMd
            spacing: StudioSkin.gapXs

            // Brand header inside sidebar
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: StudioSkin.gapSm
                spacing: StudioSkin.gapSm
                Rectangle {
                    width: Math.round(StudioSkin.unit * 2.3)
                    height: width
                    radius: StudioSkin.radiusSm
                    color: StudioSkin.brand
                    StIcon { anchors.centerIn: parent; glyph: "play_arrow"; size: Math.round(StudioSkin.unit * 1.45); color: StudioSkin.onBrand }
                }
                StText { text: Translation.tr("Media Corner"); role: "heading"; Layout.fillWidth: true }
                StButton { glyph: "close"; variant: "ghost"; compact: true; onClicked: { SoundEffects.playBack(); MediaOptions.sidebarOpen = false } }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: StudioSkin.edge; Layout.bottomMargin: StudioSkin.gapXs }

            Repeater {
                model: root.navItems
                Rectangle {
                    id: rowBtn
                    required property var modelData
                    required property int index
                    readonly property bool active: MediaOptions.place === rowBtn.modelData.id
                    readonly property bool highlighted: mArea.containsMouse || (root.open && root.focusedIdx === rowBtn.index)
                    Layout.fillWidth: true
                    implicitHeight: Math.round(StudioSkin.controlH * 1.02)
                    radius: StudioSkin.radiusMd
                    color: rowBtn.active ? StudioSkin.brand : (rowBtn.highlighted ? StudioSkin.cardHover : "transparent")
                    border.width: (!rowBtn.active && rowBtn.highlighted) ? 1 : 0
                    border.color: StudioSkin.glassBorder
                    scale: (!StudioSkin.reduceMotion && rowBtn.highlighted) ? 1.02 : 1.0
                    Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }
                    Behavior on scale { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutCubic } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: StudioSkin.gapSm
                        anchors.rightMargin: StudioSkin.gapSm
                        spacing: StudioSkin.gapSm
                        StIcon {
                            glyph: rowBtn.modelData.glyph
                            size: Math.round(StudioSkin.fontBody * 1.4)
                            color: rowBtn.active ? StudioSkin.onBrand : (rowBtn.highlighted ? StudioSkin.text : StudioSkin.muted)
                        }
                        StText {
                            Layout.fillWidth: true
                            text: rowBtn.modelData.label
                            font.weight: (rowBtn.active || rowBtn.highlighted) ? Font.DemiBold : Font.Medium
                            color: rowBtn.active ? StudioSkin.onBrand : StudioSkin.text
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: mArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: { root.focusedIdx = rowBtn.index; SoundEffects.playNav() }
                        onClicked: { SoundEffects.playSelect(); MediaOptions.navigate(rowBtn.modelData.id) }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            StText {
                Layout.fillWidth: true
                text: Translation.tr("↑↓ Navigate · Enter Open · → Close")
                role: "micro"
                color: StudioSkin.subtle
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
