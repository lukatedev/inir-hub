import QtQuick
import qs.services
import "../ui"
import "../state"

// A chapter of a book, set in one measured column.
ListView {
    id: root

    signal next()
    signal previous()
    signal tapped()
    readonly property var chapter: ReaderState.bookChapters[ReaderState.bookChapterIndex] ?? null
    readonly property color ink: Corner.bookTheme === "paper" ? Skin.paperInk : Skin.screen
    readonly property real points: 19 * Corner.bookFontScale / 100
    readonly property real measure: Math.min(root.width - Skin.px(80), Skin.px(root.points * 34))

    function side(by: int): void { if (by > 0) root.next(); else root.previous() }
    function scroll(part: real): void {
        if (part > 0 && root.atYEnd) { root.next(); return }
        slide.stop()
        slide.from = root.contentY
        slide.to = Math.max(root.originY, Math.min(root.originY + root.contentHeight - root.height, root.contentY + part * root.height))
        slide.start()
    }
    NumberAnimation { id: slide; target: root; property: "contentY"; duration: Skin.ms(260); easing.type: Easing.OutCubic }
    TapHandler { onTapped: root.tapped() }

    boundsBehavior: Flickable.StopAtBounds
    spacing: Skin.px(root.points * 0.9)
    model: String(root.chapter?.text ?? "").split(/\n\s*\n/).map(t => t.replace(/\s+/g, " ").trim()).filter(Boolean)
    onModelChanged: root.positionViewAtBeginning()

    header: Item {
        width: root.width; height: name.height + Skin.px(190)
        Txt { id: name; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Skin.px(44) } width: root.measure; role: "title"; text: root.chapter?.title ?? ""; color: root.ink; wrapMode: Text.Wrap }
    }
    delegate: Item {
        required property string modelData
        width: root.width
        height: words.height
        Text {
            id: words
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.measure
            text: parent.modelData
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: root.ink
            lineHeight: 1.55
            font.family: "serif"
            font.pixelSize: Skin.px(root.points)
        }
    }
    footer: Item {
        width: root.width; height: Skin.px(200)
        Txt { visible: ReaderState.bookChapterIndex >= ReaderState.bookChapters.length - 1; anchors.centerIn: parent; role: "heading"; text: Translation.tr("The end"); color: root.ink }
        TapHandler { enabled: more.visible; onTapped: turn.restart() }
        Txt { id: more; visible: ReaderState.bookChapterIndex < ReaderState.bookChapters.length - 1; anchors.centerIn: parent; role: "heading"; text: Translation.tr("Next chapter"); color: root.ink
            HoverHandler { cursorShape: Qt.PointingHandCursor } }
        Timer { id: turn; interval: 0; onTriggered: root.next() }
    }
}
