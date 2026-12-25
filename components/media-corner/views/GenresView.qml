pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Dedicated Genres & Similar Titles explorer with colorful genre tiles and live cross-catalog discovery.
Item {
    id: root

    property string selectedGenre: ""
    property string mediaKind: "movie" // movie | series | anime
    property var items: []
    property bool loading: false
    property bool revealReady: true
    property string errorText: ""

    readonly property var genresList: [
        { id: "Action",      label: Translation.tr("Action"),      glyph: "local_fire_department" },
        { id: "Sci-Fi",      label: Translation.tr("Sci-Fi"),      glyph: "rocket_launch" },
        { id: "Drama",       label: Translation.tr("Drama"),       glyph: "theater_comedy" },
        { id: "Comedy",      label: Translation.tr("Comedy"),      glyph: "sentiment_very_satisfied" },
        { id: "Fantasy",     label: Translation.tr("Fantasy"),     glyph: "auto_awesome" },
        { id: "Adventure",   label: Translation.tr("Adventure"),   glyph: "explore" },
        { id: "Mystery",     label: Translation.tr("Mystery"),     glyph: "search" },
        { id: "Thriller",    label: Translation.tr("Thriller"),    glyph: "bolt" },
        { id: "Animation",   label: Translation.tr("Animation"),   glyph: "animation" },
        { id: "Romance",     label: Translation.tr("Romance"),     glyph: "favorite" },
        { id: "Crime",       label: Translation.tr("Crime"),       glyph: "gavel" },
        { id: "Horror",      label: Translation.tr("Horror"),      glyph: "dark_mode" },
        { id: "Documentary", label: Translation.tr("Documentary"), glyph: "videocam" },
        { id: "Family",      label: Translation.tr("Family"),      glyph: "family_restroom" }
    ]

    readonly property var visibleGenres: ProfileStore.activeProfile && ProfileStore.activeProfile.isKids
        ? root.genresList.filter(g => g.id !== "Horror" && g.id !== "Crime" && g.id !== "Thriller")
        : root.genresList

    readonly property var similarPicks: {
        if (root.items.length === 0) return []
        return ProfileStore.similarItems(root.items[0], CatalogService.combinedPool, 14)
    }

    Timer {
        id: revealTimer
        interval: Math.max(0, MediaOptions.perfSkeletonDelayMs)
        repeat: false
        onTriggered: root.revealReady = true
    }

    function openGenre(genreId: string): void {
        root.selectedGenre = genreId
        root.items = []
        root.errorText = ""
        root.loading = true
        if (MediaOptions.perfSkeletonDelayMs > 0) { root.revealReady = false; revealTimer.restart() }
        else root.revealReady = true

        const targetGenre = genreId
        const done = (res, err) => {
            if (!root || root.selectedGenre !== targetGenre) return
            root.loading = false
            if (err) { root.errorText = err; return }
            root.items = ProfileStore.filterItems((res && res.items) ? res.items : [])
        }

        if (root.mediaKind === "anime") {
            const g = genreId === "Animation" ? "Fantasy" : genreId
            CatalogService.fetchAniList("ANIME", { genre: g, sort: "POPULARITY_DESC" }, 1, done)
        } else {
            CatalogService.fetchCinemeta({ kind: root.mediaKind, genre: genreId }, 1, done)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: StudioSkin.padPage
        anchors.rightMargin: StudioSkin.padPage
        anchors.topMargin: StudioSkin.gapMd
        spacing: StudioSkin.gapMd

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapMd

            StButton {
                visible: root.selectedGenre.length > 0
                glyph: "arrow_back"
                variant: "secondary"
                compact: true
                onClicked: root.selectedGenre = ""
            }

            StText {
                text: root.selectedGenre.length > 0 ? root.selectedGenre : Translation.tr("Explore Genres")
                role: "display"
            }

            Item { Layout.fillWidth: true }

            StPill { label: Translation.tr("Movies"); selected: root.mediaKind === "movie"; onClicked: { root.mediaKind = "movie"; if (root.selectedGenre) root.openGenre(root.selectedGenre) } }
            StPill { label: Translation.tr("Series"); selected: root.mediaKind === "series"; onClicked: { root.mediaKind = "series"; if (root.selectedGenre) root.openGenre(root.selectedGenre) } }
            StPill { label: Translation.tr("Anime"); selected: root.mediaKind === "anime"; onClicked: { root.mediaKind = "anime"; if (root.selectedGenre) root.openGenre(root.selectedGenre) } }
        }

        // Genre tiles grid (when no genre chosen yet)
        GridView {
            id: genreGrid
            visible: root.selectedGenre.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            readonly property int tileW: Math.round(StudioSkin.unit * 14.5) + StudioSkin.gapMd
            cellWidth: Math.max(tileW, Math.floor(width / Math.max(1, Math.floor(width / tileW))))
            cellHeight: Math.round(StudioSkin.unit * 8.6)
            model: root.visibleGenres
            ScrollBar.vertical: StScrollBar {}

            delegate: Item {
                id: gCell
                required property var modelData
                readonly property var pal: StudioSkin.posterPalette(gCell.modelData.id + ":genre")
                width: genreGrid.cellWidth
                height: genreGrid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: Math.round(StudioSkin.gapSm * 0.6)
                    radius: StudioSkin.radiusMd
                    border.width: gm.containsMouse ? 2 : 1
                    border.color: gm.containsMouse ? gCell.pal.accent : StudioSkin.glassBorder
                    scale: (!StudioSkin.reduceMotion && gm.containsMouse) ? 1.03 : 1.0
                    Behavior on scale { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutCubic } }
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: gCell.pal.top }
                        GradientStop { position: 1.0; color: gCell.pal.bottom }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapMd
                        spacing: StudioSkin.gapSm
                        StIcon { glyph: gCell.modelData.glyph; size: Math.round(StudioSkin.unit * 2.2); color: gCell.pal.accent }
                        StText { Layout.fillWidth: true; text: gCell.modelData.label; role: "heading"; color: StudioSkin.heroInk; elide: Text.ElideRight }
                        StIcon { glyph: "chevron_right"; color: StudioSkin.heroMuted }
                    }

                    MouseArea {
                        id: gm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openGenre(gCell.modelData.id)
                    }
                }
            }
        }

        // Selected genre results + similar discovery
        Item {
            visible: root.selectedGenre.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true

            // 1s Skeleton state
            Grid {
                visible: !root.revealReady || root.loading
                anchors.fill: parent
                columns: Math.max(2, Math.floor(width / (StudioSkin.posterWidth + StudioSkin.gapMd)))
                spacing: StudioSkin.gapMd
                Repeater {
                    model: 12
                    StSkeleton { width: StudioSkin.posterWidth; height: StudioSkin.posterHeight; radius: StudioSkin.radiusMd }
                }
            }

            Flickable {
                visible: root.revealReady && !root.loading
                anchors.fill: parent
                contentWidth: width
                contentHeight: resCol.implicitHeight + StudioSkin.padPage
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: StScrollBar {}

                ColumnLayout {
                    id: resCol
                    width: parent.width
                    spacing: StudioSkin.gapLg

                    StText { visible: root.errorText.length > 0; text: root.errorText; color: StudioSkin.danger }

                    MediaCarousel {
                        Layout.fillWidth: true
                        title: Translation.tr("Similar Picks You Might Love")
                        items: root.similarPicks
                        onItemActivated: it => MediaOptions.openDetail(it)
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: StudioSkin.gapMd
                        Repeater {
                            model: root.items
                            MediaCard {
                                required property var modelData
                                item: modelData
                                onActivated: it => MediaOptions.openDetail(it)
                            }
                        }
                    }
                }
            }
        }
    }
}
