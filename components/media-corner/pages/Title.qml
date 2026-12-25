import QtQuick
import qs.services
import "../ui"
import "../shell"
import "../state"

// A title's page. Its picture is the card it was opened from, grown until it fills the window, and shrinks back on
// the way out.
FocusScope {
    id: root

    property var item: ({})
    property Item card: null
    property bool front: false
    property bool settled: root.p === 1 && !root.leaving
    property bool leaving: false
    property bool loading: false
    property string error: ""
    property real p: 0
    property rect from: Qt.rect(0, 0, 0, 0)
    property bool flew: false
    property string still: ""
    property real stillWidth: 400
    property var chapters: []
    readonly property bool reads: Launch.reads(root.item)
    readonly property var stopped: Launch.left(root.item)
    readonly property bool hasSide: root.item.kind === "series" || root.item.kind === "anime" || root.item.kind === "manga"

    function _cardRect(): bool {
        if (!root.card || !root.card.visible || root.card.width <= 0) return false
        root.from = root.card.mapToItem(root, 0, 0, root.card.width, root.card.height)
        return root.from.y > -root.from.height && root.from.y < root.height && root.from.x > -root.from.width && root.from.x < root.width
    }

    // start: what is on screen for this title right now, its grown card or the card itself.
    function begin(item: var, card: Item, start: Item): void {
        root.card = start
        root.flew = Corner.motion && root._cardRect()
        root.stillWidth = start?.width ?? 400
        root.still = start?.art || (item.image ?? "")
        root.card = card
        root.item = item
        fly.from = 0
        fly.to = 1
        fly.restart()
        root.load()
    }

    function load(): void {
        root.loading = true
        root.error = ""
        Launch.detail(root.item, (full, err) => {
            root.loading = false
            root.error = err ?? ""
            root.item = full
        })
        if (root.item.kind === "manga" && root.item.sourceType === "mangadex")
            CatalogService.fetchMangaDexChapters(root.item.id, Corner.options.mangaLanguage, (list, err) => { root.chapters = list; if (err) root.error = err })
    }

    Connections {
        target: Corner
        function onTitleLeavingChanged(): void {
            if (!Corner.titleLeaving || !root.front || root.leaving) return
            root.leaving = true
            scroll.contentY = 0
            root.flew = Corner.motion && root._cardRect()
            if (root.flew) root.still = root.card.art || (root.item.image ?? "")
            fly.from = 1
            fly.to = 0
            fly.restart()
        }
    }
    NumberAnimation {
        id: fly
        target: root
        property: "p"
        duration: Skin.ms(root.leaving ? 380 : 520)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root.leaving ? Skin.travel : Skin.arrive
        onFinished: if (root.leaving) Corner.dropTitle()
    }

    Rectangle { anchors.fill: parent; color: Skin.room; opacity: Math.min(1, root.p * 1.6) }

    // The picture in flight and at rest is the same one.
    Item {
        id: plate
        readonly property real q: root.flew ? root.p : 1
        x: root.from.x * (1 - q)
        y: root.from.y * (1 - q) - scroll.contentY * 0.6
        width: root.from.width + (root.width - root.from.width) * q
        height: root.from.height + (root.height - root.from.height) * q
        opacity: root.flew ? 1 : root.p
        clip: true
        // Made with its picture already set and at the card's size, so it comes from the cache in the first frame.
        Loader {
            anchors.fill: parent
            active: root.still.length > 0
            visible: !wide.ready || root.p < 1
            opacity: wide.ready ? 1 : 0.35 + 0.65 * (1 - root.p)
            sourceComponent: Art { source: root.still; decodeWidth: root.stillWidth; plate: false }
        }
        Art {
            id: wide
            readonly property bool own: Boolean(root.item.banner) && root.item.banner !== root.item.image
            anchors.fill: parent
            source: own ? root.item.banner : ""
            decodeWidth: root.width
            plate: false
            align: Image.AlignRight
            opacity: own ? Math.min(1, root.p * 2.5) : 0
        }
        Loader {
            id: trailer
            anchors.fill: parent
            active: false
            sourceComponent: Trailer { url: PreviewState.resolvedUrl; muted: false; onEnded: trailer.active = false }
        }
        Connections {
            target: PreviewState
            function onResolvedUrlChanged(): void { trailer.active = root.wantsTrailer && root.front && PreviewState.resolvedUrl.length > 0 }
        }
        Rectangle {
            anchors.fill: parent
            opacity: root.p * (trailer.active ? 0.4 : 1)
            Behavior on opacity { enabled: root.settled; NumberAnimation { duration: Skin.ms(500) } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Skin.shade(0.97) }
                GradientStop { position: 0.36; color: Skin.shade(0.78) }
                GradientStop { position: 0.62; color: Skin.shade(root.hasSide ? 0.55 : 0.05) }
                GradientStop { position: 1; color: Skin.shade(root.hasSide ? 0.9 : 0.1) }
            }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.42
            opacity: root.p
            gradient: Gradient {
                GradientStop { position: 0; color: Skin.shade(0) }
                GradientStop { position: 1; color: Skin.room }
            }
        }
    }
    // A book has no picture to fill the window with: its lettered cover flies to the right and stands there.
    Loader {
        id: cover
        readonly property real q: root.flew ? root.p : 1
        readonly property real tall: Math.min(root.height * 0.72, Skin.px(640))
        active: root.item.kind === "book" && !root.item.image
        opacity: root.flew ? 1 : root.p
        width: root.from.width + (cover.tall / 1.5 - root.from.width) * q
        height: root.from.height + (cover.tall - root.from.height) * q
        x: root.from.x + (root.width * 0.94 - cover.tall / 1.5 - root.from.x) * q
        y: root.from.y + ((root.height - cover.tall) / 2 - root.from.y) * q - scroll.contentY * 0.6
        sourceComponent: BookCover { item: root.item }
    }
    onSettledChanged: if (root.settled && Nav.keys) Nav.focus(go)
    property bool wantsTrailer: false
    onFrontChanged: if (!root.front) { trailer.active = false; root.wantsTrailer = false }

    Scroll {
        id: scroll
        anchors.fill: parent
        contentHeight: below.y + below.height + Skin.px(60)
        opacity: Math.max(0, root.p * 2.5 - 1.5)

        Column {
            id: words
            x: Skin.margin
            width: Math.min(root.width * (root.hasSide ? 0.42 : 0.5), Skin.px(600))
            y: Math.max(Skin.px(90), first.height - height - Skin.px(56)) + (1 - root.p) * Skin.px(26)
            spacing: Skin.px(16)

            TitleArt { width: parent.width; item: root.item; tall: Skin.px(170) }
            Facts { item: root.item; genres: root.hasSide ? 1 : 3 }
            Txt {
                visible: root.stopped !== null && !root.reads
                role: "label"
                text: {
                    const l = root.stopped
                    if (!l) return ""
                    const min = Math.max(1, Math.round((l._duration - l._position) / 60))
                    const where = l._episode ? (l._episode.season ? Translation.tr("S%1 E%2").arg(l._episode.season).arg(l._episode.episode) : Translation.tr("Episode %1").arg(l._episode.episode)) + ", " : ""
                    return where + (l._duration > 0 ? Translation.tr("%1 min left").arg(min) : Translation.tr("started"))
                }
            }
            Rectangle {
                visible: root.stopped !== null && root.stopped._progressRatio > 0
                width: Skin.px(260); height: Skin.px(4); color: Skin.light(0.2)
                Rectangle { height: parent.height; width: parent.width * (root.stopped?._progressRatio ?? 0); color: Skin.lamp }
            }
            Txt {
                width: parent.width
                text: root.item.description ?? ""
                visible: text.length > 0
                wrapMode: Text.Wrap
                maximumLineCount: 6
            }
            Txt { visible: root.error.length > 0; width: parent.width; text: root.error; color: Skin.exit; wrapMode: Text.Wrap }
            Row {
                spacing: Skin.px(10)
                Btn {
                    id: go
                    main: true
                    icon: root.reads ? "menu_book" : "play_arrow"
                    label: root.reads ? (root.stopped ? Translation.tr("Keep reading") : Translation.tr("Read"))
                        : root.stopped ? Translation.tr("Keep watching") : Translation.tr("Watch")
                    onActivated: Launch.start(root.item)
                }
                Btn {
                    visible: !root.reads && Boolean(SourceStore.detectedTools["yt-dlp"])
                    icon: trailer.active ? "stop" : "smart_display"
                    filled: false
                    label: trailer.active ? Translation.tr("Stop trailer") : PreviewState.resolving && root.wantsTrailer ? Translation.tr("Bringing trailer") : Translation.tr("Trailer")
                    onActivated: {
                        if (trailer.active) { trailer.active = false; root.wantsTrailer = false; return }
                        root.wantsTrailer = true
                        PreviewState.clear()
                        PreviewState.requestPreview(root.item.trailer ?? "", root.item.trailer ? "" : root.item.title + " trailer")
                    }
                }
                ListBtn { item: root.item }
                IconBtn {
                    visible: root.stopped !== null
                    icon: "playlist_remove"
                    label: root.reads ? Translation.tr("Remove from Keep reading") : Translation.tr("Remove from Keep watching")
                    onActivated: root.reads ? ProfileStore.removeReadProgress(root.stopped._progressKey) : ProfileStore.removeWatchProgress(root.stopped._progressKey)
                }
                IconBtn {
                    readonly property bool on: ProfileStore.activeProfile !== null && ProfileStore.likeValue(root.item) > 0
                    icon: "thumb_up"; filled: on
                    label: on ? Translation.tr("Take back the like") : Translation.tr("I like it")
                    onActivated: ProfileStore.setLike(root.item, 1)
                }
                IconBtn {
                    readonly property bool on: ProfileStore.activeProfile !== null && ProfileStore.likeValue(root.item) < 0
                    icon: "thumb_down"; filled: on
                    label: on ? Translation.tr("Take back") : Translation.tr("Not for me")
                    onActivated: ProfileStore.setLike(root.item, -1)
                }
            }
        }

        Item { id: first; width: parent.width; height: root.height }

        Loader {
            active: root.hasSide && root.p > 0.7
            anchors { right: first.right; rightMargin: Skin.margin }
            y: Skin.px(72)
            width: Math.min(root.width * 0.4, Skin.px(520))
            height: first.height - Skin.px(120)
            sourceComponent: Episodes { item: root.item; chapters: root.chapters; loading: root.loading; stopped: root.stopped }
        }

        Column {
            id: below
            y: first.height + Skin.px(6)
            width: parent.width
            spacing: Skin.px(38)

            Shelf {
                title: Translation.tr("In the same vein")
                items: root.p === 1 ? ProfileStore.similarItems(root.item, CatalogService.combinedPool, 16) : []
            }
            Grid {
                x: Skin.margin
                width: parent.width - 2 * Skin.margin
                columns: 3
                columnSpacing: Skin.px(40)
                rowSpacing: Skin.px(20)
                component Credit: Column {
                    property string name: ""
                    property string value: ""
                    visible: value.length > 0
                    width: (below.width - 2 * Skin.margin - Skin.px(80)) / 3
                    spacing: Skin.px(4)
                    Txt { role: "label"; text: parent.name; color: Skin.aisle }
                    Txt { width: parent.width; text: parent.value; wrapMode: Text.Wrap; maximumLineCount: 6 }
                }
                Credit { name: Translation.tr("Cast"); value: (root.item.cast ?? []).join(", ") }
                Credit { name: Translation.tr("Directed by"); value: (root.item.director ?? []).join(", ") }
                Credit { name: Translation.tr("Studio"); value: (root.item.studios ?? []).join(", ") }
                Credit { name: Translation.tr("Written by"); value: (root.item.authors ?? []).join(", ") }
                Credit { name: Translation.tr("Genres"); value: (root.item.genres ?? []).map(g => Genres.say(g)).join(", ") }
            }
            Column {
                x: Skin.margin
                visible: (root.item.streaming?.length ?? 0) > 0
                spacing: Skin.px(12)
                Txt { role: "heading"; text: Translation.tr("Where it streams officially") }
                Row {
                    spacing: Skin.px(10)
                    Repeater {
                        model: root.item.streaming ?? []
                        Btn { required property var modelData; label: modelData.site; icon: "open_in_new"; onActivated: Qt.openUrlExternally(modelData.url) }
                    }
                }
            }
        }
    }

    IconBtn {
        anchors { left: parent.left; top: parent.top; margins: Skin.px(18) }
        opacity: root.p
        icon: "arrow_back"
        tipBelow: true
        label: Translation.tr("Back")
        onActivated: Corner.titleLeaving = true
    }
}
