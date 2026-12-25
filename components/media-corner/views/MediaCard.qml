pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Clean, non-clipping MediaCard with unified GPU rounded-corner mask (artwork + scrim + progress bar match border 1:1),
// crisp keyboard focus ring, gentle shelf-pull hover, and configurable dwell into the global z:48 3D CardShowcaseOverlay.
Item {
    id: root
    required property var item
    property bool landscape: {
        if (StudioSkin.cardAspect === "landscape") return true
        if (StudioSkin.cardAspect === "poster") return false
        return item && (item.kind === "video" || Boolean(item._progressRatio > 0))
    }
    property bool focused: false

    readonly property bool engaged: root.focused || hoverArea.containsMouse
    readonly property string motionStyle: StudioSkin.reduceMotion ? "none" : MediaOptions.cardMotion
    readonly property int artWidth: root.landscape ? StudioSkin.landscapeWidth : StudioSkin.posterWidth
    readonly property int artHeight: root.landscape ? StudioSkin.landscapeHeight : StudioSkin.posterHeight

    implicitWidth: root.artWidth
    implicitHeight: root.landscape ? root.artHeight + Math.round(StudioSkin.unit * 0.6) : root.artHeight + Math.round(StudioSkin.unit * 3.1)
    z: root.engaged ? 15 : 1

    signal activated(var mediaItem)
    signal hovered(var mediaItem)

    onEngagedChanged: {
        if (root.engaged) {
            if (MediaOptions.showcaseItem !== null && MediaOptions.showcaseItem !== root.item) {
                MediaOptions.closeShowcase()
            }
            if (MediaOptions.cardHoverDelayMs > 0) dwellTimer.restart()
        } else {
            dwellTimer.stop()
            if (MediaOptions.showcaseItem === root.item && !MediaOptions.showcaseHovered) {
                MediaOptions.closeShowcase()
            }
        }
    }
    Component.onDestruction: dwellTimer.stop()

    Timer {
        id: dwellTimer
        interval: Math.max(150, MediaOptions.cardHoverDelayMs)
        repeat: false
        onTriggered: {
            if (!root.engaged || !root.item || !MediaOptions.open) return
            if (MediaOptions.sidebarOpen || MediaOptions.profileDrawerOpen || MediaOptions.notificationsOpen) return
            const pt = stage.mapToItem(null, 0, 0)
            SoundEffects.playNav()
            MediaOptions.openShowcase(root.item, pt.x, pt.y, stage.width, stage.height, root.landscape)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: StudioSkin.gapXs

        Item {
            id: stage
            Layout.fillWidth: true
            Layout.preferredHeight: root.artHeight

            Item {
                id: cardBody
                anchors.fill: parent
                transformOrigin: Item.Center

                scale: {
                    if (StudioSkin.reduceMotion || root.motionStyle === "none" || !root.engaged) return 1.0
                    if (root.motionStyle === "carousel-pop") return 1.06
                    if (root.motionStyle === "flip-step" || root.motionStyle === "float-zoom") return 1.045
                    return 1.02
                }
                Behavior on scale { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutCubic } }

                transform: [
                    Translate {
                        y: (!StudioSkin.reduceMotion && root.engaged && (root.motionStyle === "flip-step" || root.motionStyle === "float-zoom")) ? -4 : 0
                        Behavior on y { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutCubic } }
                    },
                    Rotation {
                        origin.x: cardBody.width / 2
                        origin.y: cardBody.height / 2
                        axis { x: 0.04; y: 1; z: 0 }
                        angle: (!StudioSkin.reduceMotion && root.engaged && root.motionStyle === "flip-step")
                            ? ((root.item && root.item.kind === "manga") ? 12 : -12) : 0
                        Behavior on angle { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }
                    }
                ]

                Rectangle {
                    id: cardMask
                    width: cardBody.width
                    height: cardBody.height
                    radius: StudioSkin.radiusMd
                    color: "white"
                    visible: false
                    layer.enabled: true
                    layer.smooth: true
                }

                // Single unified GPU rounded layer (PosterArt + Landscape Scrim + Progress bar)
                Item {
                    anchors.fill: parent
                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: cardMask
                        autoPaddingEnabled: false
                    }

                    PosterArt {
                        anchors.fill: parent
                        source: root.item ? String((root.landscape ? (root.item.banner || root.item.image) : (root.item.image || root.item.banner)) || "") : ""
                        title: root.item ? String(root.item.title || "") : ""
                        kind: root.item ? String(root.item.kind || "movie") : "movie"
                        badgeText: root.item ? String(root.item.type || "") : ""
                        landscape: root.landscape
                        cornerRadius: 0
                    }

                    // Landscape bottom caption (clipped cleanly by cardMask!)
                    Rectangle {
                        visible: root.landscape
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                        height: Math.round(parent.height * 0.56)
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: StudioSkin.scrim }
                        }
                        RowLayout {
                            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                            anchors.margins: StudioSkin.gapSm
                            spacing: StudioSkin.gapXs
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                StText { Layout.fillWidth: true; text: root.item ? String(root.item.title || "") : ""; role: "body"; font.weight: Font.Bold; color: StudioSkin.heroInk; elide: Text.ElideRight; renderType: Text.QtRendering }
                                StText { Layout.fillWidth: true; text: root.item ? [root.item.year, root.item.type].filter(Boolean).join(" · ") : ""; role: "micro"; color: StudioSkin.heroMuted; elide: Text.ElideRight; renderType: Text.QtRendering }
                            }
                            Rectangle {
                                width: Math.round(StudioSkin.unit * 2.1); height: width; radius: width / 2
                                color: root.engaged ? StudioSkin.brand : StudioSkin.heroInk
                                StIcon { anchors.centerIn: parent; glyph: (root.item && (root.item.kind === "book" || root.item.kind === "manga")) ? "auto_stories" : "play_arrow"; size: Math.round(StudioSkin.unit * 1.2); color: root.engaged ? StudioSkin.onBrand : StudioSkin.playerBg }
                            }
                        }
                    }

                    // Progress bar (clipped cleanly by cardMask!)
                    Rectangle {
                        visible: Boolean(root.item && Number(root.item._progressRatio || 0) > 0)
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 4
                        color: StudioSkin.progressTrack
                        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: Math.round(parent.width * Math.max(0.05, Math.min(1, Number((root.item && root.item._progressRatio) || 0)))); color: StudioSkin.brand }
                    }
                }

                // Top-left Live / Match pill
                Row {
                    anchors.top: parent.top; anchors.left: parent.left; anchors.margins: StudioSkin.gapXs
                    z: 10
                    spacing: StudioSkin.gapXs
                    StBadge { visible: Boolean(root.item && root.item.isLive); text: Translation.tr("LIVE"); tone: "live" }
                    StBadge { visible: MediaOptions.showMatchPercent && root.item && !root.item.isLive && root.item.kind !== "video"; text: root.item ? ProfileStore.matchFor(root.item) + "%" : ""; tone: "match" }
                }

                // Crisp aligned rounded border + keyboard focus highlight ON TOP
                Rectangle {
                    anchors.fill: parent
                    z: 20
                    radius: StudioSkin.radiusMd
                    color: "transparent"
                    border.width: root.focused ? 3 : (root.engaged ? 2 : 1)
                    border.color: root.focused ? StudioSkin.brand : (root.engaged ? StudioSkin.accent : StudioSkin.glassBorder)
                }
            }

            MouseArea {
                id: hoverArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: {
                    if (MediaOptions.showcaseItem !== null && MediaOptions.showcaseItem !== root.item) {
                        MediaOptions.closeShowcase()
                    }
                    SoundEffects.playNav()
                    root.hovered(root.item)
                }
                onClicked: {
                    dwellTimer.stop()
                    MediaOptions.closeShowcase()
                    SoundEffects.playSelect()
                    root.activated(root.item)
                }
            }
        }

        ColumnLayout {
            visible: !root.landscape
            Layout.fillWidth: true
            spacing: 1
            StText {
                Layout.fillWidth: true
                text: root.item ? String(root.item.title || "") : ""
                role: "body"
                font.weight: root.engaged ? Font.Bold : Font.Medium
                color: root.focused ? StudioSkin.brand : (root.engaged ? StudioSkin.text : StudioSkin.muted)
                elide: Text.ElideRight
            }
            StText {
                Layout.fillWidth: true
                text: root.item ? [root.item.type, root.item.year, Number(root.item.score) > 0 ? "★ " + Number(root.item.score).toFixed(1) : ""].filter(Boolean).join(" · ") : ""
                role: "micro"
                color: StudioSkin.subtle
                elide: Text.ElideRight
            }
        }
    }
}
