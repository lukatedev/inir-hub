pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Netflix-style Step 2 onboarding with expressive configurable card animations, sound FX,
// keyboard navigation, and live dynamic expansion (selecting a title fetches more similar titles!).
Rectangle {
    id: root
    color: StudioSkin.canvas
    focus: true

    property string profileName: ""
    property bool isKids: false
    property string activeCategory: "all" // all | movie | series | anime | manga | book
    property var pickedKeys: ({})
    property var pickedItems: []
    property var expandedItems: []
    property var _fetchedGenres: ({})
    property string expansionNote: ""
    property int focusedIdx: 0
    property bool _alive: true

    signal backRequested()
    signal finished(var picks)

    Component.onDestruction: root._alive = false

    readonly property string motionStyle: StudioSkin.reduceMotion ? "none" : MediaOptions.cardMotion

    readonly property var fallbackSeeds: [
        { id: "tt0816692", kind: "movie", title: "Interstellar", genres: ["Sci-Fi", "Drama", "Adventure"], score: 8.7, year: "2014", type: "Movie" },
        { id: "tt1375666", kind: "movie", title: "Inception", genres: ["Sci-Fi", "Action", "Thriller"], score: 8.8, year: "2010", type: "Movie" },
        { id: "tt4633694", kind: "movie", title: "Spider-Man: Into the Spider-Verse", genres: ["Animation", "Action", "Adventure"], score: 8.4, year: "2018", type: "Movie" },
        { id: "tt0903747", kind: "series", title: "Breaking Bad", genres: ["Crime", "Drama", "Thriller"], score: 9.5, year: "2008", type: "Series" },
        { id: "tt4574334", kind: "series", title: "Stranger Things", genres: ["Sci-Fi", "Mystery", "Drama"], score: 8.7, year: "2016", type: "Series" },
        { id: "tt2442560", kind: "series", title: "Peaky Blinders", genres: ["Crime", "Drama"], score: 8.8, year: "2013", type: "Series" },
        { id: 16498, kind: "anime", title: "Attack on Titan", genres: ["Action", "Drama", "Fantasy"], score: 8.5, year: "2013", type: "Anime", sourceType: "anilist" },
        { id: 154587, kind: "anime", title: "Frieren: Beyond Journey's End", genres: ["Adventure", "Drama", "Fantasy"], score: 9.1, year: "2023", type: "Anime", sourceType: "anilist" },
        { id: 21, kind: "anime", title: "One Piece", genres: ["Action", "Adventure", "Fantasy"], score: 8.8, year: "1999", type: "Anime", sourceType: "anilist" },
        { id: "seed-manga-1", kind: "manga", title: "Vagabond", genres: ["Action", "Adventure", "Drama"], score: 9.2, year: "1998", type: "Manga" },
        { id: "seed-manga-2", kind: "manga", title: "Solo Leveling", genres: ["Action", "Fantasy"], score: 8.6, year: "2018", type: "Webtoon" },
        { id: "gutenberg:84", kind: "book", title: "Frankenstein", genres: ["Sci-Fi", "Classic", "Gothic"], score: 8.2, year: "1818", type: "Book" },
        { id: "gutenberg:1342", kind: "book", title: "Pride and Prejudice", genres: ["Romance", "Classic", "Drama"], score: 8.5, year: "1813", type: "Book" },
        { id: "gutenberg:11", kind: "book", title: "Alice's Adventures in Wonderland", genres: ["Fantasy", "Family", "Adventure"], score: 8.1, year: "1865", type: "Book" }
    ]

    readonly property var sourcePool: {
        const live = CatalogService.trendingMovies.slice(0, 12)
            .concat(CatalogService.trendingSeries.slice(0, 12))
            .concat(CatalogService.trendingAnime.slice(0, 12))
            .concat(CatalogService.popularManga.slice(0, 10))
            .concat(CatalogService.popularBooks.slice(0, 10))
        const combined = (live.length >= 12 ? live : live.concat(root.fallbackSeeds)).concat(root.expandedItems)
        const seen = {}
        const out = []
        for (let i = 0; i < combined.length; i++) {
            const it = combined[i]
            if (!it) continue
            const k = root.keyOf(it)
            if (seen[k]) continue
            seen[k] = true
            if (root.isKids && Array.isArray(it.genres) && it.genres.some(g => /horror|crime|thriller|gore/i.test(String(g)))) continue
            if (root.activeCategory !== "all" && it.kind !== root.activeCategory) continue
            out.push(it)
        }
        return out
    }

    function keyOf(it: var): string { return String(it.kind || "m") + ":" + String(it.id || it.title) }

    function expandSimilarFor(it: var): void {
        if (!it) return
        const genres = Array.isArray(it.genres) ? it.genres : []
        const primaryGenre = genres.length > 0 ? String(genres[0]) : ""
        const kind = String(it.kind || "movie")
        const fetchKey = kind + ":" + primaryGenre.toLowerCase()
        if (root._fetchedGenres[fetchKey]) return
        root._fetchedGenres[fetchKey] = true

        const inject = (res, err) => {
            if (!root || !root._alive || err || !res || !Array.isArray(res.items)) return
            const fresh = res.items.slice(0, 8).map(item => Object.assign({}, item, { _similarSeed: String(it.title || "") }))
            if (fresh.length > 0) {
                root.expandedItems = root.expandedItems.concat(fresh)
                root.expansionNote = Translation.tr("Added more titles like %1").arg(String(it.title || ""))
            }
        }

        if ((kind === "movie" || kind === "series") && primaryGenre) {
            CatalogService.fetchCinemeta({ kind: kind, genre: primaryGenre }, 1, inject)
        } else if (kind === "anime" && primaryGenre) {
            CatalogService.fetchAniList("ANIME", { genre: primaryGenre, sort: "POPULARITY_DESC" }, 1, inject)
        } else if (kind === "manga") {
            if (primaryGenre) CatalogService.fetchAniList("MANGA", { genre: primaryGenre, sort: "POPULARITY_DESC" }, 1, inject)
            else CatalogService.fetchMangaDex(String(it.title || "").split(" ")[0], 1, inject)
        } else if (kind === "book") {
            const topic = primaryGenre || String(it.title || "").split(" ")[0]
            CatalogService.fetchBooks(topic, 1, inject)
        }
    }

    function togglePick(it: var): void {
        const k = root.keyOf(it)
        const nextMap = Object.assign({}, root.pickedKeys)
        if (nextMap[k]) {
            delete nextMap[k]
            root.pickedItems = root.pickedItems.filter(p => root.keyOf(p) !== k)
            SoundEffects.playBack()
        } else {
            nextMap[k] = true
            root.pickedItems = root.pickedItems.concat([it])
            SoundEffects.playSelect()
            root.expandSimilarFor(it)
        }
        root.pickedKeys = nextMap
    }

    Keys.onLeftPressed: {
        if (root.sourcePool.length === 0) return
        root.focusedIdx = Math.max(0, root.focusedIdx - 1)
        pickGrid.positionViewAtIndex(root.focusedIdx, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onRightPressed: {
        if (root.sourcePool.length === 0) return
        root.focusedIdx = Math.min(root.sourcePool.length - 1, root.focusedIdx + 1)
        pickGrid.positionViewAtIndex(root.focusedIdx, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onUpPressed: {
        const cols = Math.max(1, Math.floor(pickGrid.width / Math.max(1, pickGrid.cellWidth)))
        root.focusedIdx = Math.max(0, root.focusedIdx - cols)
        pickGrid.positionViewAtIndex(root.focusedIdx, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onDownPressed: {
        const cols = Math.max(1, Math.floor(pickGrid.width / Math.max(1, pickGrid.cellWidth)))
        root.focusedIdx = Math.min(Math.max(0, root.sourcePool.length - 1), root.focusedIdx + cols)
        pickGrid.positionViewAtIndex(root.focusedIdx, GridView.Contain)
        SoundEffects.playNav()
    }
    Keys.onReturnPressed: {
        if (root.sourcePool.length > 0) root.togglePick(root.sourcePool[Math.min(root.focusedIdx, root.sourcePool.length - 1)])
    }
    Keys.onSpacePressed: {
        if (root.sourcePool.length > 0) root.togglePick(root.sourcePool[Math.min(root.focusedIdx, root.sourcePool.length - 1)])
    }

    Component.onCompleted: {
        root.forceActiveFocus()
        CatalogService.ensureOnboardingLoaded()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: StudioSkin.padPage
        spacing: StudioSkin.gapMd

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapMd
            StButton { label: Translation.tr("Back"); glyph: "arrow_back"; variant: "ghost"; compact: true; onClicked: { SoundEffects.playBack(); root.backRequested() } }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StText { text: Translation.tr("Personalize %1").arg(root.profileName || Translation.tr("New Profile")); role: "display" }
                StText {
                    text: root.expansionNote.length > 0
                        ? root.expansionNote
                        : Translation.tr("Choose 3 or more titles you enjoy — picking titles unlocks more similar recommendations.")
                    role: "meta"
                    color: root.expansionNote.length > 0 ? StudioSkin.brand : StudioSkin.muted
                }
            }
            StBadge {
                text: Translation.tr("%1 selected").arg(root.pickedItems.length)
                tone: root.pickedItems.length >= 3 ? "match" : "neutral"
            }
            StButton {
                label: root.pickedItems.length >= 3 ? Translation.tr("Start Watching") : Translation.tr("Skip for now")
                glyph: "arrow_forward"
                variant: root.pickedItems.length >= 3 ? "brand" : "secondary"
                onClicked: { SoundEffects.playSelect(); root.finished(root.pickedItems) }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            StPill { label: Translation.tr("All"); selected: root.activeCategory === "all"; onClicked: { SoundEffects.playNav(); root.activeCategory = "all" } }
            StPill { label: Translation.tr("Movies"); selected: root.activeCategory === "movie"; onClicked: { SoundEffects.playNav(); root.activeCategory = "movie" } }
            StPill { label: Translation.tr("Series"); selected: root.activeCategory === "series"; onClicked: { SoundEffects.playNav(); root.activeCategory = "series" } }
            StPill { label: Translation.tr("Anime"); selected: root.activeCategory === "anime"; onClicked: { SoundEffects.playNav(); root.activeCategory = "anime" } }
            StPill { label: Translation.tr("Manga"); selected: root.activeCategory === "manga"; onClicked: { SoundEffects.playNav(); root.activeCategory = "manga" } }
            StPill { label: Translation.tr("Books"); selected: root.activeCategory === "book"; onClicked: { SoundEffects.playNav(); root.activeCategory = "book" } }
        }

        GridView {
            id: pickGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            readonly property int cw: Math.round(StudioSkin.unit * 10.8) + StudioSkin.gapMd
            cellWidth: Math.max(cw, Math.floor(width / Math.max(1, Math.floor(width / cw))))
            cellHeight: Math.round(StudioSkin.unit * 17.2)
            model: root.sourcePool
            ScrollBar.vertical: StScrollBar {}

            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool chosen: Boolean(root.pickedKeys[root.keyOf(cell.modelData)])
                readonly property bool engaged: pm.containsMouse || root.focusedIdx === cell.index
                width: pickGrid.cellWidth
                height: pickGrid.cellHeight
                z: cell.engaged ? 10 : 1

                // Expressive entrance animation when new similar titles arrive
                property real enterOpacity: StudioSkin.reduceMotion ? 1.0 : 0.0
                property real enterScale: StudioSkin.reduceMotion ? 1.0 : 0.88
                opacity: enterOpacity
                scale: enterScale
                Component.onCompleted: { enterOpacity = 1.0; enterScale = 1.0 }
                Behavior on enterOpacity { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }
                Behavior on enterScale { NumberAnimation { duration: StudioSkin.animSlow; easing.type: Easing.OutBack } }

                ColumnLayout {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: StudioSkin.gapXs
                    width: Math.round(StudioSkin.unit * 10.2)
                    spacing: StudioSkin.gapXs

                    Rectangle {
                        id: cardBox
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(StudioSkin.unit * 13.8)
                        radius: StudioSkin.radiusMd
                        color: StudioSkin.card
                        border.width: cell.chosen ? 3 : (cell.engaged ? 2 : 1)
                        border.color: cell.chosen ? StudioSkin.brand : (cell.engaged ? StudioSkin.accent : StudioSkin.glassBorder)
                        clip: true

                        scale: {
                            if (StudioSkin.reduceMotion || root.motionStyle === "none") return 1.0
                            if (cell.chosen) return 0.96
                            if (!cell.engaged) return 1.0
                            return root.motionStyle === "carousel-pop" ? 1.07 : 1.045
                        }
                        transform: [
                            Translate {
                                y: (!StudioSkin.reduceMotion && cell.engaged && !cell.chosen && (root.motionStyle === "float-zoom" || root.motionStyle === "flip-step")) ? -5 : 0
                                Behavior on y { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutBack } }
                            },
                            Rotation {
                                origin.x: cardBox.width / 2
                                origin.y: cardBox.height / 2
                                axis { x: 0.15; y: 1; z: 0 }
                                angle: (!StudioSkin.reduceMotion && cell.engaged && !cell.chosen && root.motionStyle === "flip-step") ? -6 : 0
                                Behavior on angle { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }
                            }
                        ]
                        Behavior on scale { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutBack } }

                        PosterArt {
                            anchors.fill: parent
                            source: String(cell.modelData.image || "")
                            title: String(cell.modelData.title || "")
                            kind: String(cell.modelData.kind || "movie")
                            badgeText: String(cell.modelData.type || "")
                            cornerRadius: StudioSkin.radiusMd
                        }

                        // "Similar" badge for dynamically expanded picks
                        StBadge {
                            visible: Boolean(cell.modelData._similarSeed) && !cell.chosen
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: StudioSkin.gapXs
                            text: Translation.tr("Similar")
                            tone: "brand"
                        }

                        // Animated selection badge
                        Rectangle {
                            visible: cell.chosen
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: StudioSkin.gapXs
                            width: Math.round(StudioSkin.unit * 2.2)
                            height: width
                            radius: width / 2
                            color: StudioSkin.brand
                            scale: cell.chosen ? 1.0 : 0.4
                            Behavior on scale { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutBack } }
                            StIcon { anchors.centerIn: parent; glyph: "check"; size: Math.round(StudioSkin.unit * 1.3); color: StudioSkin.onBrand }
                        }

                        MouseArea {
                            id: pm
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: { root.focusedIdx = cell.index; SoundEffects.playNav() }
                            onClicked: root.togglePick(cell.modelData)
                        }
                    }

                    StText {
                        Layout.fillWidth: true
                        text: String(cell.modelData.title || "")
                        role: "meta"
                        font.weight: (cell.chosen || cell.engaged) ? Font.Bold : Font.Medium
                        color: (cell.chosen || cell.engaged) ? StudioSkin.text : StudioSkin.muted
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
