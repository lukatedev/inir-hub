pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../player"

// Full-screen in-place Netflix / La Casa de Papel Cinema Detail View:
// - Live video preview backdrop (auto-plays trailer on dwell when enabled)
// - Vertical Season selector on the right edge (Season 04 —, Season 03...)
// - Netflix-style 16:9 Episode Cards carousel with centered glass play button, EP badge, and keyboard nav
// - Configurable entry animation (Cinema Zoom / Slide / Fade / Instant)
Item {
    id: root
    focus: true
    property var baseItem: MediaOptions.activeDetail
    property var detail: null
    property var mangaChapters: []
    property int selectedSeason: 1
    property int selectedEpIndex: 0
    property bool loading: false
    property string errorText: ""

    readonly property var shown: root.detail || root.baseItem
    readonly property bool isReadable: root.shown && (root.shown.kind === "manga" || root.shown.kind === "book")
    readonly property bool tracked: NotificationStore.isTracked(root.shown)
    readonly property string trailerId: root.shown ? String(root.shown.trailer || "") : ""
    readonly property var seasonEpisodes: {
        const all = (root.shown && Array.isArray(root.shown.episodesList)) ? root.shown.episodesList : []
        if (root.shown && root.shown.kind === "series") return all.filter(ep => Number(ep.season) === root.selectedSeason)
        return all
    }
    readonly property var similar: root.shown ? ProfileStore.similarItems(root.shown, CatalogService.combinedPool, 14) : []

    // Configurable entry transition from Settings -> Appearance
    property real animOpacity: 1.0
    property real animScale: 1.0
    property real animOffsetX: 0.0
    opacity: animOpacity
    scale: animScale
    transform: Translate { x: root.animOffsetX }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: root; property: "animOpacity"; from: 0.0; to: 1.0; duration: StudioSkin.animMedium; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "animScale"; from: MediaOptions.detailTransition === "cinema" ? 0.95 : 1.0; to: 1.0; duration: StudioSkin.animSlow; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "animOffsetX"; from: MediaOptions.detailTransition === "slide" ? 56 : 0; to: 0; duration: StudioSkin.animMedium; easing.type: Easing.OutCubic }
    }

    Keys.onLeftPressed: {
        if (root.seasonEpisodes.length > 0) {
            root.selectedEpIndex = Math.max(0, root.selectedEpIndex - 1)
            epCarousel.positionViewAtIndex(root.selectedEpIndex, ListView.Contain)
            SoundEffects.playNav()
        }
    }
    Keys.onRightPressed: {
        if (root.seasonEpisodes.length > 0) {
            root.selectedEpIndex = Math.min(root.seasonEpisodes.length - 1, root.selectedEpIndex + 1)
            epCarousel.positionViewAtIndex(root.selectedEpIndex, ListView.Contain)
            SoundEffects.playNav()
        }
    }
    Keys.onReturnPressed: root.triggerPrimaryAction()
    Keys.onEnterPressed: root.triggerPrimaryAction()

    function triggerPrimaryAction(): void {
        if (!root.shown) return
        SoundEffects.playSelect()
        if (root.shown.kind === "book") ReaderState.openBook(root.shown)
        else if (root.shown.kind === "manga") ReaderState.openManga(root.shown, root.mangaChapters, 0)
        else {
            const ep = root.seasonEpisodes.length > 0 ? root.seasonEpisodes[Math.min(root.selectedEpIndex, root.seasonEpisodes.length - 1)] : null
            PlayerState.beginWatch(root.shown, ep)
        }
    }

    function playEnterAnimation(): void {
        if (StudioSkin.reduceMotion || MediaOptions.detailTransition === "none") {
            root.animOpacity = 1.0; root.animScale = 1.0; root.animOffsetX = 0.0
            return
        }
        enterAnim.restart()
    }

    function loadDetails(): void {
        root.detail = null
        root.mangaChapters = []
        root.errorText = ""
        root.selectedSeason = 1
        root.selectedEpIndex = 0
        flick.contentY = 0
        root.playEnterAnimation()
        const item = root.baseItem
        if (!item) return

        const itemId = String(item.id)
        if (item.kind === "movie" || item.kind === "series") {
            if (/^tt\d+$/.test(itemId)) {
                root.loading = true
                CatalogService.fetchCinemetaDetail(item.kind, itemId, (res, err) => {
                    if (!root || !root.baseItem || String(root.baseItem.id) !== itemId) return
                    root.loading = false
                    if (err) root.errorText = err
                    else if (res) {
                        root.detail = res
                        if (Array.isArray(res.seasons) && res.seasons.length > 0) root.selectedSeason = res.seasons[res.seasons.length - 1]
                    }
                })
            }
        } else if (item.kind === "anime" && item.sourceType === "anilist") {
            root.loading = true
            CatalogService.fetchAniListDetail(Number(item.id), "ANIME", (res, err) => {
                if (!root || !root.baseItem || String(root.baseItem.id) !== itemId) return
                root.loading = false
                if (err) root.errorText = err
                else if (res) root.detail = res
            })
        } else if (item.kind === "manga" && item.sourceType === "mangadex") {
            root.loading = true
            const lang = (ProfileStore.activeProfile && ProfileStore.activeProfile.preferredLang) || "en"
            CatalogService.fetchMangaDexChapters(itemId, lang, (chs, err) => {
                if (!root || !root.baseItem || String(root.baseItem.id) !== itemId) return
                root.loading = false
                if (err) root.errorText = err
                else root.mangaChapters = chs
            })
        }
    }

    onBaseItemChanged: root.loadDetails()
    Component.onCompleted: { root.forceActiveFocus(); root.loadDetails() }

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentCol.implicitHeight + StudioSkin.padPage * 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: StScrollBar {}

        ColumnLayout {
            id: contentCol
            width: flick.width
            spacing: StudioSkin.gapLg

            // ── CINEMA STAGE (La Casa de Papel / Netflix TV full-bleed stage) ──
            Item {
                Layout.fillWidth: true
                implicitHeight: Math.max(Math.round(StudioSkin.unit * 34), Math.round(root.height * 0.78))

                // Poster / Backdrop art
                PosterArt {
                    anchors.fill: parent
                    source: root.shown ? String(root.shown.banner || root.shown.image || "") : ""
                    title: root.shown ? String(root.shown.title || "") : ""
                    kind: root.shown ? String(root.shown.kind || "movie") : "movie"
                    landscape: true
                    cornerRadius: 0
                }

                // Live Video Preview layer (auto-plays trailer after dwell if available & enabled)
                PreviewBackdrop {
                    anchors.fill: parent
                    trailerId: root.trailerId
                    previewTitle: (root.shown && !root.isReadable)
                        ? (String(root.shown.title || "") + " " + String(root.shown.year || "")).trim() : ""
                    active: MediaOptions.place === "detail" && !PlayerState.builtinOpen && !MediaOptions.watchSheetOpen
                    dwellMs: 2400
                }

                // Theatrical Left & Bottom Gradients
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: StudioSkin.scrimSoft }
                        GradientStop { position: 0.55; color: StudioSkin.scrim }
                        GradientStop { position: 1.0; color: StudioSkin.canvas }
                    }
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: Math.round(parent.width * 0.58)
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: StudioSkin.scrim }
                        GradientStop { position: 0.65; color: StudioSkin.scrimSoft }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // Left Info Block (Title, Metadata, Synopsis, Action Pills)
                ColumnLayout {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.leftMargin: StudioSkin.padPage
                    anchors.topMargin: Math.round(StudioSkin.padPage * 1.4)
                    width: Math.min(Math.round(parent.width * 0.56), Math.round(StudioSkin.unit * 38))
                    spacing: StudioSkin.gapSm

                    RowLayout {
                        spacing: StudioSkin.gapXs
                        StBadge { visible: MediaOptions.showMatchPercent && root.shown !== null; text: Translation.tr("%1% Match").arg(ProfileStore.matchFor(root.shown)); tone: "match" }
                        StBadge { visible: Boolean(root.shown && root.shown.type); text: root.shown ? String(root.shown.type || "") : ""; tone: "brand" }
                        StText { visible: Boolean(root.shown && root.shown.year); text: root.shown ? String(root.shown.year || "") : ""; role: "meta"; color: StudioSkin.heroMuted }
                        StText { visible: Boolean(root.shown && root.shown.runtime); text: root.shown ? String(root.shown.runtime || "") : ""; role: "meta"; color: StudioSkin.heroMuted }
                        StText { visible: Boolean(root.shown && Number(root.shown.score) > 0); text: root.shown ? "★ " + Number(root.shown.score).toFixed(1) : ""; role: "meta"; color: StudioSkin.warning; font.weight: Font.Bold }
                    }

                    StText {
                        Layout.fillWidth: true
                        text: root.shown ? String(root.shown.title || "") : ""
                        role: "hero"
                        color: StudioSkin.heroInk
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        wrapMode: Text.WordWrap
                    }

                    StText {
                        visible: root.shown && String(root.shown.description || "").length > 0
                        Layout.fillWidth: true
                        text: root.shown ? String(root.shown.description || "") : ""
                        role: "body"
                        color: StudioSkin.heroMuted
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        wrapMode: Text.WordWrap
                        lineHeight: 1.38
                    }

                    Flow {
                        visible: root.shown && Array.isArray(root.shown.genres) && root.shown.genres.length > 0
                        Layout.fillWidth: true
                        spacing: StudioSkin.gapXs
                        Repeater {
                            model: (root.shown && Array.isArray(root.shown.genres)) ? root.shown.genres.slice(0, 5) : []
                            StBadge { required property string modelData; text: modelData }
                        }
                    }

                    RowLayout {
                        Layout.topMargin: StudioSkin.gapXs
                        spacing: StudioSkin.gapSm

                        StButton {
                            label: root.isReadable ? Translation.tr("Read Now") : Translation.tr("Watch")
                            glyph: root.isReadable ? "auto_stories" : "play_arrow"
                            variant: "brand"
                            onClicked: root.triggerPrimaryAction()
                        }
                        StButton {
                            visible: !root.isReadable && Boolean(SourceStore.detectedTools["yt-dlp"])
                            label: Translation.tr("Preview")
                            glyph: "movie_filter"
                            variant: "hero"
                            onClicked: {
                                PreviewState.muted = false
                                PreviewState.requestPreview(root.trailerId, root.shown ? (String(root.shown.title || "") + " " + String(root.shown.year || "")).trim() : "")
                            }
                        }
                        StButton {
                            glyph: ProfileStore.isInWatchlist(root.shown) ? "check" : "add"
                            label: ProfileStore.isInWatchlist(root.shown) ? Translation.tr("In My List") : Translation.tr("My List")
                            variant: "hero"
                            onClicked: { SoundEffects.playSelect(); if (root.shown) ProfileStore.toggleWatchlist(root.shown) }
                        }
                        StButton {
                            glyph: root.tracked ? "notifications_active" : "notification_add"
                            variant: root.tracked ? "brand" : "hero"
                            compact: true
                            onClicked: { SoundEffects.playSelect(); if (root.shown) NotificationStore.toggleTrack(root.shown) }
                        }
                        StButton { glyph: "thumb_up"; variant: ProfileStore.likeValue(root.shown) > 0 ? "brand" : "hero"; compact: true; onClicked: { SoundEffects.playNav(); if (root.shown) ProfileStore.setLike(root.shown, 1) } }
                        StButton { glyph: "thumb_down"; variant: ProfileStore.likeValue(root.shown) < 0 ? "danger" : "hero"; compact: true; onClicked: { SoundEffects.playNav(); if (root.shown) ProfileStore.setLike(root.shown, -1) } }
                    }
                }

                // Right-side Vertical Season Selector (La Casa de Papel reference style!)
                ColumnLayout {
                    visible: root.shown && Array.isArray(root.shown.seasons) && root.shown.seasons.length > 0
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -Math.round(StudioSkin.unit * 3)
                    anchors.rightMargin: StudioSkin.padPage
                    spacing: StudioSkin.gapSm

                    Repeater {
                        model: (root.shown && Array.isArray(root.shown.seasons)) ? root.shown.seasons.slice().reverse().slice(0, 8) : []
                        Item {
                            id: seasonWrap
                            required property int modelData
                            readonly property bool chosen: root.selectedSeason === seasonWrap.modelData
                            Layout.alignment: Qt.AlignRight
                            implicitWidth: seasonRow.implicitWidth
                            implicitHeight: seasonRow.implicitHeight + 6

                            RowLayout {
                                id: seasonRow
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.right: parent.right
                                spacing: StudioSkin.gapSm

                                StText {
                                    text: Translation.tr("Season %1").arg(seasonWrap.modelData < 10 ? "0" + seasonWrap.modelData : String(seasonWrap.modelData))
                                    role: seasonWrap.chosen ? "subhead" : "meta"
                                    font.weight: seasonWrap.chosen ? Font.Bold : Font.Medium
                                    color: seasonWrap.chosen ? StudioSkin.heroInk : StudioSkin.heroMuted
                                    opacity: seasonWrap.chosen ? 1.0 : 0.62
                                }
                                Rectangle {
                                    width: seasonWrap.chosen ? Math.round(StudioSkin.unit * 1.6) : 0
                                    height: 2
                                    radius: 1
                                    color: StudioSkin.brand
                                    Behavior on width { NumberAnimation { duration: StudioSkin.animFast } }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    SoundEffects.playNav()
                                    root.selectedSeason = seasonWrap.modelData
                                    root.selectedEpIndex = 0
                                }
                            }
                        }
                    }
                }

                // Bottom Netflix-Style 16:9 Episode Cards Carousel (directly integrated into the hero stage!)
                ColumnLayout {
                    visible: root.seasonEpisodes.length > 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: StudioSkin.padPage
                    anchors.rightMargin: StudioSkin.padPage
                    anchors.bottomMargin: StudioSkin.gapSm
                    spacing: StudioSkin.gapSm

                    RowLayout {
                        Layout.fillWidth: true
                        StText {
                            text: Translation.tr("Episodes (%1)").arg(root.seasonEpisodes.length)
                            role: "subhead"
                            font.weight: Font.Bold
                            color: StudioSkin.heroInk
                        }
                        Item { Layout.fillWidth: true }
                        StButton { glyph: "chevron_left"; variant: "hero"; compact: true; onClicked: { SoundEffects.playNav(); epCarousel.contentX = Math.max(0, epCarousel.contentX - Math.round(epCarousel.width * 0.7)) } }
                        StButton { glyph: "chevron_right"; variant: "hero"; compact: true; onClicked: { SoundEffects.playNav(); epCarousel.contentX = Math.min(Math.max(0, epCarousel.contentWidth - epCarousel.width), epCarousel.contentX + Math.round(epCarousel.width * 0.7)) } }
                    }

                    ListView {
                        id: epCarousel
                        Layout.fillWidth: true
                        implicitHeight: Math.round(StudioSkin.unit * 11.2)
                        orientation: ListView.Horizontal
                        spacing: StudioSkin.gapMd
                        clip: true
                        model: root.seasonEpisodes
                        boundsBehavior: Flickable.StopAtBounds
                        Behavior on contentX { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }

                        delegate: Rectangle {
                            id: epCard
                            required property var modelData
                            required property int index
                            readonly property bool activeEp: epMouse.containsMouse || root.selectedEpIndex === epCard.index
                            width: Math.round(StudioSkin.unit * 16.5)
                            height: Math.round(StudioSkin.unit * 10.2)
                            y: Math.round(StudioSkin.unit * 0.4)
                            radius: StudioSkin.radiusMd
                            color: StudioSkin.card
                            border.width: epCard.activeEp ? 3 : 1
                            border.color: epCard.activeEp ? StudioSkin.brand : StudioSkin.glassBorder
                            clip: true
                            scale: (!StudioSkin.reduceMotion && epCard.activeEp) ? 1.04 : 1.0
                            Behavior on scale { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutBack } }

                            PosterArt {
                                anchors.fill: parent
                                source: String(epCard.modelData.image || (root.shown && (root.shown.banner || root.shown.image)) || "")
                                title: String(epCard.modelData.title || Translation.tr("Episode %1").arg(epCard.modelData.episode))
                                kind: root.shown ? String(root.shown.kind || "series") : "series"
                                landscape: true
                                cornerRadius: StudioSkin.radiusMd
                            }

                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 0.5; color: StudioSkin.scrimSoft }
                                    GradientStop { position: 1.0; color: StudioSkin.scrim }
                                }
                            }

                            // Centered Liquid Glass Play circle on hover/focus (La Casa de Papel reference!)
                            Rectangle {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: -Math.round(StudioSkin.unit * 0.6)
                                width: Math.round(StudioSkin.unit * 3.1)
                                height: width
                                radius: width / 2
                                color: epCard.activeEp ? StudioSkin.brand : StudioSkin.heroOverlay
                                border.width: 1
                                border.color: StudioSkin.heroInk
                                opacity: epCard.activeEp ? 1.0 : 0.72
                                Behavior on opacity { NumberAnimation { duration: StudioSkin.animFast } }
                                StIcon { anchors.centerIn: parent; glyph: "play_arrow"; size: Math.round(StudioSkin.unit * 1.7); color: StudioSkin.heroInk }
                            }

                            // Bottom caption: Episode title + crisp "EP X" badge
                            RowLayout {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: StudioSkin.gapSm
                                spacing: StudioSkin.gapXs
                                StText {
                                    Layout.fillWidth: true
                                    text: String(epCard.modelData.title || Translation.tr("Episode %1").arg(epCard.modelData.episode))
                                    role: "micro"
                                    font.weight: Font.DemiBold
                                    color: StudioSkin.heroInk
                                    elide: Text.ElideRight
                                }
                                StBadge { text: "EP " + epCard.modelData.episode; tone: epCard.activeEp ? "brand" : "neutral" }
                            }

                            MouseArea {
                                id: epMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: { root.selectedEpIndex = epCard.index; SoundEffects.playNav() }
                                onClicked: { SoundEffects.playSelect(); PlayerState.beginWatch(root.shown, epCard.modelData) }
                            }
                        }
                    }
                }
            }

            // Below-the-fold details: Cast, Studios, Manga Chapters, and Similar Titles
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: StudioSkin.padPage
                Layout.rightMargin: StudioSkin.padPage
                spacing: StudioSkin.gapLg

                StText { visible: root.loading; text: Translation.tr("Loading episodes and details…"); role: "meta"; color: StudioSkin.muted }
                StText { visible: root.errorText.length > 0; text: root.errorText; role: "meta"; color: StudioSkin.danger; wrapMode: Text.WordWrap; Layout.fillWidth: true }

                // Cast & Studios strip
                RowLayout {
                    visible: root.shown && ((Array.isArray(root.shown.cast) && root.shown.cast.length > 0) || (Array.isArray(root.shown.studios) && root.shown.studios.length > 0))
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapLg
                    ColumnLayout {
                        visible: root.shown && Array.isArray(root.shown.studios) && root.shown.studios.length > 0
                        spacing: 2
                        StText { text: Translation.tr("Studio"); role: "micro"; color: StudioSkin.subtle }
                        StText { text: (root.shown && root.shown.studios) ? root.shown.studios.join(", ") : ""; role: "meta" }
                    }
                    ColumnLayout {
                        visible: root.shown && Array.isArray(root.shown.cast) && root.shown.cast.length > 0
                        Layout.fillWidth: true
                        spacing: 2
                        StText { text: Translation.tr("Cast"); role: "micro"; color: StudioSkin.subtle }
                        StText { Layout.fillWidth: true; text: (root.shown && root.shown.cast) ? root.shown.cast.slice(0, 8).join(" · ") : ""; role: "meta"; wrapMode: Text.WordWrap }
                    }
                }

                // Manga Chapters as visual cards
                ColumnLayout {
                    visible: root.mangaChapters.length > 0
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    StText { text: Translation.tr("Chapters (%1)").arg(root.mangaChapters.length); role: "heading" }
                    Flow {
                        Layout.fillWidth: true
                        spacing: StudioSkin.gapSm
                        Repeater {
                            model: root.mangaChapters.slice(0, 36)
                            Rectangle {
                                id: chCard
                                required property var modelData
                                required property int index
                                width: Math.round(StudioSkin.unit * 14.5)
                                height: Math.round(StudioSkin.unit * 4.2)
                                radius: StudioSkin.radiusMd
                                color: cm.containsMouse ? StudioSkin.cardHover : StudioSkin.card
                                border.width: 1
                                border.color: cm.containsMouse ? StudioSkin.brand : StudioSkin.edge
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: StudioSkin.gapSm
                                    spacing: StudioSkin.gapSm
                                    StBadge { text: Translation.tr("Ch. %1").arg(chCard.modelData.chapter); tone: "brand" }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        StText { Layout.fillWidth: true; text: String(chCard.modelData.title || Translation.tr("Chapter %1").arg(chCard.modelData.chapter)); role: "meta"; font.weight: Font.Medium; elide: Text.ElideRight }
                                        StText { text: Translation.tr("%1 pp").arg(chCard.modelData.pages); role: "micro"; color: StudioSkin.muted }
                                    }
                                }
                                MouseArea {
                                    id: cm
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: SoundEffects.playNav()
                                    onClicked: { SoundEffects.playSelect(); ReaderState.openManga(root.shown, root.mangaChapters, chCard.index) }
                                }
                            }
                        }
                    }
                }

                // Similar Titles (navigates seamlessly in-place)
                MediaCarousel {
                    Layout.fillWidth: true
                    title: Translation.tr("More Like This")
                    items: root.similar
                    onItemActivated: item => MediaOptions.openDetail(item)
                }
            }
        }
    }
}
