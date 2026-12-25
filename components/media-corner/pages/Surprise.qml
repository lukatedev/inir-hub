import QtQuick
import qs.services
import "../ui"
import "../shell"
import "../state"

// For the person who cannot decide: posters run past the corner of the mark, one stops in it and fills the room.
FocusScope {
    id: root

    property string kind: "movie"
    property int mood: 0
    readonly property var moods: [
        { name: Translation.tr("Anything"), screen: "", anime: "" },
        { name: Translation.tr("Make me laugh"), screen: "Comedy", anime: "Comedy" },
        { name: Translation.tr("Keep me tense"), screen: "Thriller", anime: "Thriller" },
        { name: Translation.tr("Make me cry"), screen: "Drama", anime: "Drama" },
        { name: Translation.tr("Scare me"), screen: "Horror", anime: "Horror" },
        { name: Translation.tr("Take me far away"), screen: "Fantasy", anime: "Fantasy" },
        { name: Translation.tr("Blow things up"), screen: "Action", anime: "Action" }
    ]
    property var shown: ({})        // picks already offered this time
    property var pick: null
    property var reel: []
    property bool rolling: false
    property bool loading: false
    property string error: ""
    property real p: 0              // 0 the reel, 1 the pick over the whole room
    readonly property int stop: 21

    function roll(): void {
        if (root.loading || root.rolling) return
        root.loading = true
        root.error = ""
        root.p = 0
        const m = root.moods[root.mood]
        const page = 1 + Math.floor(Math.random() * 3)
        const done = (res, err) => {
            root.loading = false
            if (err) { root.error = err; return }
            const good = ProfileStore.rankForProfile(ProfileStore.filterItems(res.items).filter(i => i.image && i.banner), 40, true)
            const fresh = good.filter(i => !root.shown[i.id])
            const list = fresh.length ? fresh : good
            if (list.length === 0) { root.error = Translation.tr("You have seen everything there. Try another mood."); return }
            const pick = list[Math.floor(Math.random() * Math.min(14, list.length))]
            const others = good.filter(i => i.id !== pick.id)
            const reel = []
            for (let i = 0; i < 27; i++) reel.push(i === root.stop || others.length === 0 ? pick : others[(i * 7) % others.length])
            root.shown = Object.assign({ [pick.id]: true }, root.shown)
            root.reel = reel
            root.pick = pick
            root.rolling = true
            run.restart()
        }
        if (root.kind === "anime") CatalogService.fetchAniList("ANIME", { sort: "POPULARITY_DESC", genre: m.anime }, page, done)
        else CatalogService.fetchCinemeta({ kind: root.kind, catalog: "top", genre: m.screen }, page, done)
    }
    function reveal(): void {
        root.p = 1
        root.rolling = false
        const asked = root.pick.id
        Launch.detail(root.pick, full => { if (root.pick?.id === asked) root.pick = full })
        ready.restart()
    }
    Timer { id: ready; interval: Skin.ms(700) + 30; onTriggered: if (Nav.keys && watch.visible) Nav.focus(watch) }

    Component.onCompleted: CatalogService.loadHome()
    Behavior on p { NumberAnimation { duration: Skin.ms(700); easing.type: Easing.BezierSpline; easing.bezierCurve: Skin.arrive } }

    readonly property real posterH: root.height * 0.5
    readonly property real posterW: posterH * 2 / 3
    readonly property real step: posterW + Skin.px(14)
    readonly property rect slot: Qt.rect((root.width - posterW) / 2, Skin.px(214), posterW, posterH)
    readonly property var idle: CatalogService.combinedPool.filter(i => i.kind === root.kind && i.image).slice(0, 12)

    Item {
        id: film
        anchors.fill: parent
        opacity: 1 - root.p

        Row {
            id: strip
            property real at: 0
            y: root.slot.y
            x: root.slot.x - (root.reel.length ? at : 4) * root.step
            spacing: Skin.px(14)
            Repeater {
                model: root.reel.length ? root.reel : root.idle
                Art {
                    required property var modelData
                    required property int index
                    width: root.posterW; height: root.posterH
                    source: modelData.image
                    opacity: root.reel.length === 0 ? (index === 4 ? 0.8 : 0.35) : Math.max(0.3, 1 - Math.abs(index - strip.at) * 0.45)
                }
            }
            NumberAnimation {
                id: run
                target: strip; property: "at"
                from: 1; to: root.stop
                duration: Skin.ms(3200)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.35, 0, 0.08, 1, 1, 1]
                onFinished: land.restart()
            }
            Timer { id: land; interval: Skin.ms(380); onTriggered: root.reveal() }
        }
        // The corner of the mark is the window the pick stops in.
        Item {
            x: root.slot.x - Skin.px(14); y: root.slot.y - Skin.px(14)
            Rectangle { width: root.posterW * 0.55; height: Skin.px(7); color: Skin.screen }
            Rectangle { width: Skin.px(7); height: root.posterH * 0.42; color: Skin.screen }
        }
    }

    Column {
        x: Skin.margin; y: Skin.px(44)
        width: parent.width - 2 * Skin.margin
        spacing: Skin.px(16)
        opacity: 1 - root.p
        visible: opacity > 0
        enabled: !root.rolling
        Item {
            width: parent.width; height: head.height
            Txt { id: head; role: "display"; text: Translation.tr("Surprise me") }
            Row {
                anchors { right: parent.right; bottom: parent.bottom; bottomMargin: Skin.px(8) }
                spacing: Skin.px(6)
                Repeater {
                    model: [{ id: "movie", name: Translation.tr("A film") }, { id: "series", name: Translation.tr("A series") }, { id: "anime", name: Translation.tr("An anime") }]
                    Choice { required property var modelData; label: modelData.name; on: root.kind === modelData.id; onActivated: { root.kind = modelData.id; root.reel = [] } }
                }
            }
        }
        Flow {
            width: parent.width
            spacing: Skin.px(6)
            Repeater {
                model: root.moods
                Choice { required property var modelData; required property int index; label: modelData.name; on: root.mood === index; onActivated: root.mood = index }
            }
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.slot.y + root.slot.height + Skin.px(24)
        spacing: Skin.px(12)
        visible: root.p === 0 && !root.rolling
        Btn {
            anchors.horizontalCenter: parent.horizontalCenter
            main: true; icon: "casino"
            enabled: !root.loading
            label: root.loading ? Translation.tr("Shuffling") : Translation.tr("Choose for me")
            onActivated: root.roll()
        }
        Txt { visible: root.error.length > 0; anchors.horizontalCenter: parent.horizontalCenter; text: root.error; color: Skin.exit }
    }

    // The pick grows out of the window it stopped in.
    Item {
        id: plate
        readonly property real fullX: -Skin.rail
        visible: root.pick !== null && root.p > 0
        x: root.slot.x + (fullX - root.slot.x) * root.p
        y: root.slot.y * (1 - root.p)
        width: root.slot.width + (root.width + Skin.rail - root.slot.width) * root.p
        height: root.slot.height + (root.height - root.slot.height) * root.p
        clip: true
        Art { anchors.fill: parent; source: root.pick?.image ?? ""; plate: false }
        Art { anchors.fill: parent; source: root.pick?.banner ?? ""; decodeWidth: root.width; plate: false; opacity: Math.min(1, root.p * 1.6) }
        Rectangle {
            anchors.fill: parent
            opacity: root.p
            gradient: Gradient {
                GradientStop { position: 0.15; color: Skin.shade(0.15) }
                GradientStop { position: 0.6; color: Skin.shade(0.72) }
                GradientStop { position: 1; color: Skin.shade(0.98) }
            }
        }
        TapHandler { }
    }
    Column {
        visible: plate.visible
        opacity: Math.max(0, root.p * 3 - 2)
        x: Skin.margin
        width: Math.min(parent.width - 2 * Skin.margin, Skin.px(860))
        anchors { bottom: parent.bottom; bottomMargin: Skin.px(56) - Skin.px(30) * (1 - root.p) }
        spacing: Skin.px(16)
        TitleArt { width: parent.width; item: root.pick ?? ({}); tall: Skin.px(190) }
        Facts { item: root.pick ?? ({}); genres: 3 }
        Txt { width: Math.min(parent.width, Skin.px(640)); text: root.pick?.description ?? ""; wrapMode: Text.Wrap; maximumLineCount: 4 }
        Row {
            spacing: Skin.px(10)
            Btn { id: watch; main: true; icon: "play_arrow"; label: Translation.tr("Watch this"); onActivated: Launch.start(root.pick) }
            Btn { icon: "casino"; label: Translation.tr("Another one"); onActivated: { root.p = 0; root.roll() } }
            Btn { icon: "info"; label: Translation.tr("About it"); onActivated: Corner.openTitle(root.pick, null) }
            ListBtn { item: root.pick }
        }
    }
}
