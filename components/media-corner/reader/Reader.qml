import QtQuick
import qs.services
import "../ui"
import "../state"

// The page in hand, and bars that leave it alone.
FocusScope {
    id: root

    readonly property bool manga: ReaderState.readerKind === "manga"
    readonly property bool paper: !root.manga && Corner.bookTheme === "paper"
    readonly property color ink: root.paper ? Skin.paperInk : Skin.screen
    readonly property int part: root.manga ? ReaderState.chapterIndex : ReaderState.bookChapterIndex
    readonly property int parts: root.manga ? ReaderState.chapters.length : ReaderState.bookChapters.length
    property bool awake: true

    function wake(): void { root.awake = true; rest.restart() }
    function turn(by: int): void {
        const to = root.part + by
        if (to < 0 || to >= root.parts) return
        if (root.manga) ReaderState.loadMangaChapter(to)
        else { ReaderState.bookChapterIndex = to; ReaderState.saveProgress() }
    }
    function name(i: int): string {
        const c = root.manga ? ReaderState.chapters[i] : ReaderState.bookChapters[i]
        if (!c) return ""
        const number = root.manga ? Translation.tr("Chapter %1").arg(c.chapter || i + 1) : ""
        return [number, c.title].filter(Boolean).join("  ")
    }

    Timer { id: rest; interval: 3500; running: true; onTriggered: { root.awake = false; root.forceActiveFocus() } }
    Timer { id: gone; interval: 0; onTriggered: ReaderState.close() }

    readonly property bool steering: root.Window.activeFocusItem !== root
    Keys.onPressed: event => {
        const k = event.key
        event.accepted = true
        const page = sheet.item
        if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace) gone.restart()
        else if (k === Qt.Key_N) root.turn(1)
        else if (k === Qt.Key_P) root.turn(-1)
        else if (root.steering) { root.wake(); event.accepted = false }
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select) { root.wake(); Nav.keys = true; Nav.focus(exit) }
        else if (!page) event.accepted = false
        else if (k === Qt.Key_Left) page.side(-1)
        else if (k === Qt.Key_Right) page.side(1)
        else if (k === Qt.Key_Up) page.scroll(-0.45)
        else if (k === Qt.Key_Down) page.scroll(0.45)
        else if (k === Qt.Key_Space || k === Qt.Key_PageDown) page.scroll(0.88)
        else if (k === Qt.Key_PageUp) page.scroll(-0.88)
        else event.accepted = false
    }

    Rectangle { anchors.fill: parent; color: root.paper ? Skin.paper : Skin.room }
    HoverHandler { onPointChanged: root.wake() }

    Loader {
        id: sheet
        anchors.fill: parent
        active: !ReaderState.loading && !ReaderState.errorMessage
        source: Qt.resolvedUrl(root.manga ? (Corner.mangaReadMode === "webtoon" ? "Webtoon.qml" : "Pages.qml") : "Book.qml")
        Connections {
            target: sheet.item
            ignoreUnknownSignals: true
            function onNext(): void { root.turn(1) }
            function onPrevious(): void { root.turn(-1) }
            function onTapped(): void { root.awake = !root.awake }
        }
    }
    Say {
        visible: ReaderState.loading || ReaderState.errorMessage.length > 0
        anchors.centerIn: parent
        width: Math.min(root.width - 2 * Skin.margin, Skin.px(460))
        busy: ReaderState.loading
        title: ReaderState.loading ? Translation.tr("Opening %1").arg(ReaderState.currentItem?.title ?? "") : Translation.tr("This one does not open")
        detail: ReaderState.errorMessage
        action: ReaderState.loading ? "" : Translation.tr("Close")
        onChosen: gone.restart()
    }

    Rectangle {
        id: head
        anchors { left: parent.left; right: parent.right }
        height: Skin.px(76)
        y: root.awake ? 0 : -height
        visible: y > -height
        color: root.paper ? Skin.paper : Skin.room
        Behavior on y { NumberAnimation { duration: Skin.ms(220); easing.type: Easing.OutCubic } }
        TapHandler { }
        // On paper the buttons keep a dark plate of their own: their ink is light.
        component Tool: IconBtn { size: 42; anchors.verticalCenter: parent.verticalCenter; filled: true; tipBelow: true
            Rectangle { z: -1; anchors.fill: parent; radius: parent.radius; color: Skin.room; visible: root.paper } }
        Tool { id: exit; x: Skin.px(22); icon: "arrow_back"; label: Translation.tr("Close"); onActivated: gone.restart() }
        Column {
            anchors { left: exit.right; leftMargin: Skin.px(16); right: tools.left; rightMargin: Skin.px(16); verticalCenter: parent.verticalCenter }
            Txt { width: parent.width; role: "heading"; size: 17; text: ReaderState.currentItem?.title ?? ""; color: root.ink }
            Txt { width: parent.width; role: "small"; text: root.name(root.part); color: root.ink }
        }
        Row {
            id: tools
            anchors { right: parent.right; rightMargin: Skin.px(22); verticalCenter: parent.verticalCenter }
            height: parent.height
            spacing: Skin.px(8)
            Txt { anchors.verticalCenter: parent.verticalCenter; visible: root.manga && ReaderState.pages.length > 0; role: "label"; text: Translation.tr("%1 of %2").arg(ReaderState.currentPage + 1).arg(ReaderState.pages.length); color: root.ink }
            Tool { visible: root.manga; icon: Corner.mangaReadMode === "webtoon" ? "auto_stories" : "swipe_down"; label: Corner.mangaReadMode === "webtoon" ? Translation.tr("Page by page") : Translation.tr("In one strip"); onActivated: mode.restart() }
            Tool { visible: !root.manga; icon: "text_decrease"; label: Translation.tr("Smaller text"); onActivated: Corner.set("bookFontScale", Math.max(70, Corner.bookFontScale - 10)) }
            Tool { visible: !root.manga; icon: "text_increase"; label: Translation.tr("Larger text"); onActivated: Corner.set("bookFontScale", Math.min(200, Corner.bookFontScale + 10)) }
            Tool { visible: !root.manga; icon: root.paper ? "dark_mode" : "light_mode"; label: root.paper ? Translation.tr("Dark page") : Translation.tr("Paper page"); onActivated: Corner.set("bookTheme", root.paper ? "dark" : "paper") }
            Tool { enabled: root.part > 0; opacity: enabled ? 1 : 0.4; icon: "skip_previous"; label: Translation.tr("Previous chapter"); onActivated: root.turn(-1) }
            Tool { enabled: root.part < root.parts - 1; opacity: enabled ? 1 : 0.4; icon: "skip_next"; label: Translation.tr("Next chapter"); onActivated: root.turn(1) }
        }
        Timer { id: mode; interval: 0; onTriggered: Corner.set("mangaReadMode", Corner.mangaReadMode === "webtoon" ? "paged" : "webtoon") }
    }
    Rectangle {
        anchors.bottom: parent.bottom
        height: Skin.px(3)
        width: parent.width * (root.manga ? (ReaderState.currentPage + 1) / Math.max(1, ReaderState.pages.length) : (root.part + 1) / Math.max(1, root.parts))
        color: root.paper ? Skin.paperInk : Skin.lamp
    }
}
