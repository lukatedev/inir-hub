pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Dedicated "Continue" hub for resuming movies, series, anime, manga, and books in progress.
Item {
    id: root
    focus: true

    readonly property var watching: ProfileStore.continueWatching
    readonly property var reading: ProfileStore.continueReading
    readonly property bool hasAny: root.watching.length > 0 || root.reading.length > 0

    function formatPos(sec: real): string {
        const s = Math.max(0, Math.floor(sec))
        const h = Math.floor(s / 3600)
        const m = Math.floor((s % 3600) / 60)
        const r = s % 60
        const pad = n => n < 10 ? "0" + n : String(n)
        return h > 0 ? (h + ":" + pad(m) + ":" + pad(r)) : (m + ":" + pad(r))
    }

    function resumeReadingItem(it: var): void {
        if (!it) return
        SoundEffects.playSelect()
        if (it.kind === "book") ReaderState.openBook(it)
        else MediaOptions.openDetail(it)
    }

    Keys.onLeftPressed: {
        SoundEffects.playNav()
        MediaOptions.sidebarOpen = true
    }

    Component.onCompleted: root.forceActiveFocus()

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: col.implicitHeight + StudioSkin.padPage * 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: StScrollBar {}

        ColumnLayout {
            id: col
            x: StudioSkin.padPage
            y: StudioSkin.gapMd
            width: parent.width - StudioSkin.padPage * 2
            spacing: StudioSkin.gapLg

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapMd
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    StText { text: Translation.tr("Continue"); role: "display" }
                    StText {
                        text: Translation.tr("Pick up right where %1 left off").arg(ProfileStore.activeProfile.name)
                        role: "meta"
                        color: StudioSkin.muted
                    }
                }
                StButton {
                    label: Translation.tr("Back to Home")
                    glyph: "home"
                    variant: "secondary"
                    compact: true
                    onClicked: { SoundEffects.playNav(); MediaOptions.navigate("home") }
                }
            }

            // Empty state
            LiquidGlass {
                visible: !root.hasAny
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(StudioSkin.unit * 18)
                cornerRadius: StudioSkin.radiusLg
                tint: StudioSkin.glass

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: StudioSkin.gapSm
                    StIcon { Layout.alignment: Qt.AlignHCenter; glyph: "play_circle"; size: Math.round(StudioSkin.unit * 3.4); color: StudioSkin.brand }
                    StText { Layout.alignment: Qt.AlignHCenter; text: Translation.tr("Nothing in progress yet"); role: "heading" }
                    StText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("Start watching a movie, series, anime or reading a manga or book and it will appear here.")
                        role: "meta"
                        color: StudioSkin.muted
                    }
                    StButton {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: StudioSkin.gapSm
                        label: Translation.tr("Explore Home")
                        glyph: "explore"
                        variant: "brand"
                        onClicked: { SoundEffects.playSelect(); MediaOptions.navigate("home") }
                    }
                }
            }

            // Continue Watching section
            ColumnLayout {
                visible: root.watching.length > 0
                Layout.fillWidth: true
                spacing: StudioSkin.gapMd

                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StIcon { glyph: "smart_display"; color: StudioSkin.brand }
                    StText { text: Translation.tr("Continue Watching"); role: "heading"; Layout.fillWidth: true }
                    StText { text: String(root.watching.length); role: "meta"; color: StudioSkin.muted }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapMd

                    Repeater {
                        model: root.watching
                        delegate: Rectangle {
                            id: wCard
                            required property var modelData
                            readonly property real ratio: Math.max(0.03, Math.min(1.0, Number(wCard.modelData._progressRatio || 0)))
                            readonly property int pct: Math.round(wCard.ratio * 100)
                            readonly property string epLabel: {
                                const ep = wCard.modelData._episode
                                if (!ep) return String(wCard.modelData.year || "")
                                if (ep.season && ep.episode) return "S" + ep.season + " · E" + ep.episode
                                if (ep.number) return Translation.tr("Episode %1").arg(ep.number)
                                return String(ep.title || "")
                            }

                            width: Math.max(Math.round(StudioSkin.unit * 21), Math.min(Math.round(StudioSkin.unit * 26), Math.floor((col.width - StudioSkin.gapMd * 2) / 3)))
                            height: Math.round(width * 0.64) + Math.round(StudioSkin.unit * 5.2)
                            radius: StudioSkin.radiusMd
                            color: StudioSkin.surface
                            border.width: wm.containsMouse ? 2 : 1
                            border.color: wm.containsMouse ? StudioSkin.accent : StudioSkin.glassBorder

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 0

                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.round(wCard.width * 0.56)

                                    PosterArt {
                                        anchors.fill: parent
                                        source: String(wCard.modelData.banner || wCard.modelData.image || "")
                                        title: String(wCard.modelData.title || "")
                                        kind: String(wCard.modelData.kind || "movie")
                                        landscape: true
                                        cornerRadius: StudioSkin.radiusMd
                                    }

                                    // Scrim + play icon + progress bar
                                    Rectangle {
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                        height: Math.round(parent.height * 0.55)
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "transparent" }
                                            GradientStop { position: 1.0; color: StudioSkin.scrim }
                                        }
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: Math.round(StudioSkin.unit * 3.2)
                                        height: width
                                        radius: Math.round(width / 2)
                                        color: wm.containsMouse ? StudioSkin.brand : StudioSkin.heroOverlay
                                        border.width: 1
                                        border.color: StudioSkin.glassBorder
                                        Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }
                                        StIcon { anchors.centerIn: parent; glyph: "play_arrow"; size: Math.round(StudioSkin.unit * 1.9); color: StudioSkin.heroInk }
                                    }

                                    Rectangle {
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                        anchors.margins: StudioSkin.gapSm
                                        height: 4
                                        radius: 2
                                        color: StudioSkin.progressTrack
                                        Rectangle {
                                            width: Math.round(parent.width * wCard.ratio)
                                            height: parent.height
                                            radius: 2
                                            color: StudioSkin.brand
                                        }
                                    }

                                    MouseArea {
                                        id: wm
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: { SoundEffects.playSelect(); PlayerState.beginWatch(wCard.modelData, wCard.modelData._episode || null) }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.margins: StudioSkin.gapSm
                                    spacing: 4

                                    StText { Layout.fillWidth: true; text: String(wCard.modelData.title || ""); role: "subhead"; font.weight: Font.Bold; elide: Text.ElideRight }
                                    StText {
                                        Layout.fillWidth: true
                                        text: (wCard.epLabel ? (wCard.epLabel + " · ") : "") + root.formatPos(wCard.modelData._position || 0) + " (" + wCard.pct + "%)"
                                        role: "micro"
                                        color: StudioSkin.muted
                                        elide: Text.ElideRight
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: StudioSkin.gapXs
                                        StButton {
                                            label: Translation.tr("Resume")
                                            glyph: "play_arrow"
                                            variant: "brand"
                                            compact: true
                                            onClicked: { SoundEffects.playSelect(); PlayerState.beginWatch(wCard.modelData, wCard.modelData._episode || null) }
                                        }
                                        StButton {
                                            glyph: "info"
                                            variant: "secondary"
                                            compact: true
                                            onClicked: { SoundEffects.playNav(); MediaOptions.openDetail(wCard.modelData) }
                                        }
                                        Item { Layout.fillWidth: true }
                                        StButton {
                                            glyph: "close"
                                            variant: "ghost"
                                            compact: true
                                            onClicked: { SoundEffects.playNav(); ProfileStore.removeWatchProgress(String(wCard.modelData._progressKey || "")) }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Continue Reading section
            ColumnLayout {
                visible: root.reading.length > 0
                Layout.fillWidth: true
                spacing: StudioSkin.gapMd

                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StIcon { glyph: "auto_stories"; color: StudioSkin.accent }
                    StText { text: Translation.tr("Continue Reading"); role: "heading"; Layout.fillWidth: true }
                    StText { text: String(root.reading.length); role: "meta"; color: StudioSkin.muted }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapMd

                    Repeater {
                        model: root.reading
                        delegate: Rectangle {
                            id: rCard
                            required property var modelData
                            readonly property real ratio: Math.max(0.03, Math.min(1.0, Number(rCard.modelData._progressRatio || 0)))
                            readonly property int pageNow: Number(rCard.modelData._page || 0) + 1
                            readonly property int pageTot: Number(rCard.modelData._total || 0)

                            width: Math.max(Math.round(StudioSkin.unit * 21), Math.min(Math.round(StudioSkin.unit * 26), Math.floor((col.width - StudioSkin.gapMd * 2) / 3)))
                            height: Math.round(StudioSkin.unit * 10.6)
                            radius: StudioSkin.radiusMd
                            color: StudioSkin.surface
                            border.width: rm.containsMouse ? 2 : 1
                            border.color: rm.containsMouse ? StudioSkin.accent : StudioSkin.glassBorder

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: StudioSkin.gapSm
                                spacing: StudioSkin.gapMd

                                Item {
                                    Layout.preferredWidth: Math.round(StudioSkin.unit * 6.2)
                                    Layout.fillHeight: true
                                    PosterArt {
                                        anchors.fill: parent
                                        source: String(rCard.modelData.image || "")
                                        title: String(rCard.modelData.title || "")
                                        kind: String(rCard.modelData.kind || "book")
                                        cornerRadius: StudioSkin.radiusSm
                                    }
                                    MouseArea {
                                        id: rm
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.resumeReadingItem(rCard.modelData)
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 4

                                    StText { Layout.fillWidth: true; text: String(rCard.modelData.title || ""); role: "subhead"; font.weight: Font.Bold; elide: Text.ElideRight }
                                    StText {
                                        Layout.fillWidth: true
                                        text: (rCard.modelData._chapterTitle ? (String(rCard.modelData._chapterTitle) + " · ") : "")
                                            + (rCard.pageTot > 0 ? (rCard.pageNow + " / " + rCard.pageTot) : Translation.tr("In progress"))
                                        role: "micro"
                                        color: StudioSkin.muted
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 4
                                        radius: 2
                                        color: StudioSkin.progressTrack
                                        Rectangle {
                                            width: Math.round(parent.width * rCard.ratio)
                                            height: parent.height
                                            radius: 2
                                            color: StudioSkin.accent
                                        }
                                    }
                                    Item { Layout.fillHeight: true }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: StudioSkin.gapXs
                                        StButton {
                                            label: Translation.tr("Read")
                                            glyph: "auto_stories"
                                            variant: "brand"
                                            compact: true
                                            onClicked: root.resumeReadingItem(rCard.modelData)
                                        }
                                        Item { Layout.fillWidth: true }
                                        StButton {
                                            glyph: "close"
                                            variant: "ghost"
                                            compact: true
                                            onClicked: { SoundEffects.playNav(); ProfileStore.removeReadProgress(String(rCard.modelData._progressKey || "")) }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
