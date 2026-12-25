pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Keyboard-navigable horizontal Netflix / Apple TV shelf (Left/Right step with smooth scroll & Netflix sound tick).
ColumnLayout {
    id: root
    property string title: ""
    property string subtitle: ""
    property var items: []
    property bool landscape: false
    property string seeAllPlace: ""
    property bool rowFocused: false
    property int selectedIndex: 0

    signal itemActivated(var mediaItem)
    signal itemHighlighted(var mediaItem)
    signal leftEdgePressed()

    readonly property int rowHeight: (root.landscape ? StudioSkin.landscapeHeight : StudioSkin.posterHeight) + Math.round(StudioSkin.unit * 4.4)

    visible: Array.isArray(root.items) && root.items.length > 0
    z: root.rowFocused ? 20 : 1
    spacing: StudioSkin.gapSm
    Layout.preferredHeight: visible ? (headerRow.implicitHeight + root.spacing + root.rowHeight) : 0

    function moveSelection(delta: int): void {
        if (!Array.isArray(root.items) || root.items.length === 0) return
        MediaOptions.closeShowcase()
        if (delta < 0 && root.selectedIndex <= 0) {
            root.leftEdgePressed()
            return
        }
        const next = Math.max(0, Math.min(root.items.length - 1, root.selectedIndex + delta))
        if (next === root.selectedIndex) return
        root.selectedIndex = next
        shelf.positionViewAtIndex(next, ListView.Contain)
        SoundEffects.playNav()
        root.itemHighlighted(root.items[next])
    }

    function activateSelected(): void {
        if (!Array.isArray(root.items) || root.items.length === 0) return
        MediaOptions.closeShowcase()
        const idx = Math.max(0, Math.min(root.items.length - 1, root.selectedIndex))
        SoundEffects.playSelect()
        root.itemActivated(root.items[idx])
    }

    RowLayout {
        id: headerRow
        Layout.fillWidth: true
        spacing: StudioSkin.gapSm

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapSm
            Rectangle {
                visible: root.rowFocused
                width: 4
                height: Math.round(StudioSkin.fontHeading * 0.95)
                radius: 2
                color: StudioSkin.brand
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StText {
                    text: root.title
                    role: "heading"
                    color: root.rowFocused ? StudioSkin.text : StudioSkin.muted
                }
                StText { visible: root.subtitle.length > 0; text: root.subtitle; role: "meta"; color: StudioSkin.muted }
            }
        }

        StButton {
            visible: root.seeAllPlace.length > 0
            label: Translation.tr("See all")
            glyph: "chevron_right"
            variant: "ghost"
            compact: true
            onClicked: { SoundEffects.playSelect(); MediaOptions.navigate(root.seeAllPlace) }
        }

        StButton {
            visible: shelf.contentWidth > shelf.width
            glyph: "chevron_left"
            variant: "secondary"
            compact: true
            onClicked: { SoundEffects.playNav(); shelf.contentX = Math.max(0, shelf.contentX - Math.round(shelf.width * 0.72)) }
        }

        StButton {
            visible: shelf.contentWidth > shelf.width
            glyph: "chevron_right"
            variant: "secondary"
            compact: true
            onClicked: { SoundEffects.playNav(); shelf.contentX = Math.min(Math.max(0, shelf.contentWidth - shelf.width), shelf.contentX + Math.round(shelf.width * 0.72)) }
        }
    }

    ListView {
        id: shelf
        Layout.fillWidth: true
        Layout.preferredHeight: root.rowHeight
        implicitHeight: root.rowHeight
        orientation: ListView.Horizontal
        spacing: StudioSkin.gapMd
        clip: true
        topMargin: StudioSkin.gapSm
        leftMargin: StudioSkin.gapSm
        rightMargin: StudioSkin.gapLg
        model: root.items
        boundsBehavior: Flickable.StopAtBounds

        Behavior on contentX { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }

        delegate: MediaCard {
            required property var modelData
            required property int index
            item: modelData
            landscape: root.landscape
            focused: root.rowFocused && root.selectedIndex === index
            onActivated: mediaItem => root.itemActivated(mediaItem)
            onHovered: mediaItem => {
                root.selectedIndex = index
                root.itemHighlighted(mediaItem)
            }
        }
    }
}
