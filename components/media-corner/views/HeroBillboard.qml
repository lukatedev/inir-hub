pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../player"

// VisionOS / Apple TV+ / Netflix Hero Billboard with unified GPU rounded-corner mask
// (exact 1:1 fit between 16:9 artwork, video preview, scrims, and rounded container border).
Item {
    id: root
    property var items: []
    property var overrideItem: null
    property int currentIndex: 0
    readonly property var featured: root.overrideItem
        ? root.overrideItem
        : ((Array.isArray(root.items) && root.items.length > 0) ? root.items[root.currentIndex % root.items.length] : null)
    readonly property var glowPalette: root.featured ? StudioSkin.posterPalette(root.featured.title + ":" + root.featured.kind) : null

    implicitHeight: StudioSkin.heroHeight
    Layout.preferredHeight: StudioSkin.heroHeight
    visible: StudioSkin.heroSize !== "hidden" && root.featured !== null

    Timer {
        interval: 10000
        repeat: true
        running: MediaOptions.open && MediaOptions.perfHeroAutoplay && !StudioSkin.reduceMotion
            && root.visible && root.overrideItem === null && root.items.length > 1
            && MediaOptions.place === "home" && !PlayerState.builtinOpen
        onTriggered: root.currentIndex = (root.currentIndex + 1) % root.items.length
    }

    // Pixel-exact rounded mask applied to the ENTIRE Hero media + video + scrims stack
    Rectangle {
        id: heroMask
        width: heroFrame.width
        height: heroFrame.height
        radius: StudioSkin.radiusLg
        color: "white"
        visible: false
        layer.enabled: true
        layer.smooth: true
    }

    Item {
        id: heroFrame
        anchors.fill: parent

        // Masked visual stack: PosterArt + Live Preview Video + Cinema Scrims + Top Specular Rim
        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: heroMask
                autoPaddingEnabled: false
            }

            Rectangle {
                anchors.fill: parent
                color: StudioSkin.card
            }

            PosterArt {
                anchors.fill: parent
                source: root.featured ? String(root.featured.banner || root.featured.image || "") : ""
                title: root.featured ? String(root.featured.title || "") : ""
                kind: root.featured ? String(root.featured.kind || "movie") : "movie"
                landscape: true
                highRes: true
                cornerRadius: 0
            }

            // Live Video Preview after dwelling on the selected title
            PreviewBackdrop {
                anchors.fill: parent
                trailerId: root.featured ? String(root.featured.trailer || "") : ""
                previewTitle: (root.featured && root.featured.kind !== "book" && root.featured.kind !== "manga")
                    ? (String(root.featured.title || "") + " " + String(root.featured.year || "")).trim() : ""
                active: MediaOptions.place === "home" && !PlayerState.builtinOpen && !MediaOptions.profileDrawerOpen && !MediaOptions.notificationsOpen
                dwellMs: 2800
            }

            // Cinema bottom & left scrims (also smoothly clipped by heroMask!)
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.45; color: StudioSkin.scrimSoft }
                    GradientStop { position: 1.0; color: StudioSkin.scrim }
                }
            }
            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: Math.round(parent.width * 0.62)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: StudioSkin.scrim }
                    GradientStop { position: 0.6; color: StudioSkin.scrimSoft }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // Subtle interior ambient tint along top edge when enabled (never sticks out past border)
            Rectangle {
                visible: MediaOptions.ambientGlow && MediaOptions.perfGlassEffects && root.glowPalette !== null
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.round(parent.height * 0.22)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(root.glowPalette ? root.glowPalette.accent : StudioSkin.brand, StudioSkin.dark ? 0.16 : 0.10) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // Top Liquid Glass specular edge
            Rectangle {
                visible: StudioSkin.liquidGlass
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: StudioSkin.heroInk
                opacity: 0.24
            }
        }

        // Foreground editorial copy & controls
        StBadge {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: StudioSkin.padPage
            z: 10
            text: root.overrideItem ? Translation.tr("Selected") : Translation.tr("Featured")
            tone: "brand"
        }

        ColumnLayout {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: StudioSkin.padPage
            z: 10
            width: Math.min(parent.width - StudioSkin.padPage * 2, Math.round(StudioSkin.unit * 38))
            spacing: StudioSkin.gapSm

            RowLayout {
                spacing: StudioSkin.gapXs
                StBadge { visible: MediaOptions.showMatchPercent && root.featured !== null; text: Translation.tr("%1% Match").arg(ProfileStore.matchFor(root.featured)); tone: "match" }
                StText { visible: Boolean(root.featured && root.featured.year); text: root.featured ? String(root.featured.year || "") : ""; role: "meta"; color: StudioSkin.heroMuted }
                StText { visible: Boolean(root.featured && root.featured.genres && root.featured.genres.length > 0); text: root.featured && root.featured.genres ? root.featured.genres.slice(0, 2).join(" · ") : ""; role: "meta"; color: StudioSkin.heroMuted }
                StText { visible: Boolean(root.featured && Number(root.featured.score) > 0); text: root.featured ? "★ " + Number(root.featured.score).toFixed(1) : ""; role: "meta"; color: StudioSkin.warning; font.weight: Font.Bold }
            }

            StText {
                Layout.fillWidth: true
                text: root.featured ? String(root.featured.title || "") : ""
                role: "hero"
                color: StudioSkin.heroInk
                maximumLineCount: 2
                elide: Text.ElideRight
                wrapMode: Text.WordWrap
            }

            StText {
                Layout.fillWidth: true
                visible: StudioSkin.heroSize !== "compact" && text.length > 0
                text: root.featured ? String(root.featured.description || "") : ""
                role: "body"
                color: StudioSkin.heroMuted
                maximumLineCount: 2
                elide: Text.ElideRight
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.topMargin: StudioSkin.gapXs
                spacing: StudioSkin.gapSm

                StButton {
                    label: (root.featured && (root.featured.kind === "manga" || root.featured.kind === "book"))
                        ? Translation.tr("Read") : Translation.tr("Watch")
                    glyph: (root.featured && (root.featured.kind === "manga" || root.featured.kind === "book"))
                        ? "auto_stories" : "play_arrow"
                    variant: StudioSkin.layoutMode === "netflix" ? "brand" : "primary"
                    onClicked: {
                        if (!root.featured) return
                        SoundEffects.playSelect()
                        if (root.featured.kind === "book") ReaderState.openBook(root.featured)
                        else if (root.featured.kind === "manga") MediaOptions.openDetail(root.featured)
                        else PlayerState.beginWatch(root.featured, null)
                    }
                }

                StButton {
                    glyph: ProfileStore.isInWatchlist(root.featured) ? "check" : "add"
                    variant: "hero"
                    onClicked: { SoundEffects.playSelect(); if (root.featured) ProfileStore.toggleWatchlist(root.featured) }
                }

                StButton {
                    label: Translation.tr("Details")
                    glyph: "info"
                    variant: "hero"
                    onClicked: { SoundEffects.playSelect(); if (root.featured) MediaOptions.openDetail(root.featured) }
                }
            }
        }

        // Clickable mini-thumbnail selector in bottom-right corner
        Row {
            visible: root.items.length > 1 && root.width > Math.round(StudioSkin.unit * 52)
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: StudioSkin.padPage
            z: 10
            spacing: StudioSkin.gapXs

            Repeater {
                model: root.items.slice(0, 5)
                Item {
                    id: mini
                    required property var modelData
                    required property int index
                    readonly property bool selected: root.overrideItem === null && (root.currentIndex % Math.min(5, root.items.length)) === mini.index
                    width: Math.round(StudioSkin.unit * 5.4)
                    height: Math.round(StudioSkin.unit * 3.1)
                    opacity: mini.selected ? 1.0 : 0.72
                    scale: mini.selected ? 1.05 : 1.0
                    Behavior on scale { NumberAnimation { duration: StudioSkin.animFast } }

                    PosterArt {
                        anchors.fill: parent
                        source: String(mini.modelData.banner || mini.modelData.image || "")
                        title: String(mini.modelData.title || "")
                        kind: String(mini.modelData.kind || "movie")
                        landscape: true
                        cornerRadius: StudioSkin.radiusSm
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: StudioSkin.radiusSm
                        color: "transparent"
                        border.width: mini.selected ? 2 : 1
                        border.color: mini.selected ? StudioSkin.brand : StudioSkin.glassBorder
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { SoundEffects.playNav(); root.overrideItem = null; root.currentIndex = mini.index }
                    }
                }
            }
        }

        // Crisp rounded glass rim painted ON TOP of the masked visual stack (1:1 exact fit!)
        Rectangle {
            anchors.fill: parent
            z: 20
            radius: StudioSkin.radiusLg
            color: "transparent"
            border.width: StudioSkin.liquidGlass ? 1 : 0
            border.color: StudioSkin.glassBorder
        }
    }
}
