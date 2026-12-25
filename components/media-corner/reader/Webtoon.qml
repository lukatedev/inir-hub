import QtQuick
import qs.services
import "../ui"
import "../state"

// A chapter as one long strip.
ListView {
    id: root

    signal next()
    signal previous()
    signal tapped()
    property bool _placed: false
    readonly property real sheetWidth: Math.min(root.width, Skin.px(860))

    function side(by: int): void { if (by > 0) root.next(); else root.previous() }
    function scroll(part: real): void {
        if (part > 0 && root.atYEnd) { root.next(); return }
        slide.stop()
        slide.from = root.contentY
        slide.to = Math.max(root.originY, Math.min(root.originY + root.contentHeight - root.height, root.contentY + part * root.height))
        slide.start()
    }

    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: height * 2
    model: ReaderState.pages
    NumberAnimation { id: slide; target: root; property: "contentY"; duration: Skin.ms(260); easing.type: Easing.OutCubic }
    TapHandler { onTapped: root.tapped() }

    onContentYChanged: {
        if (!root._placed) return
        const i = root.indexAt(root.width / 2, root.contentY + root.height / 2)
        if (i >= 0 && i !== ReaderState.currentPage) { ReaderState.currentPage = i; keep.restart() }
    }
    Timer { id: keep; interval: 1200; onTriggered: ReaderState.saveProgress() }
    Component.onCompleted: put.restart()
    Timer { id: put; interval: 0; onTriggered: { root.positionViewAtIndex(ReaderState.currentPage, ListView.Beginning); root._placed = true } }

    delegate: Item {
        id: leaf
        required property string modelData
        width: root.width
        height: picture.status === Image.Ready ? root.sheetWidth * picture.implicitHeight / picture.implicitWidth : root.sheetWidth * 1.42
        Image {
            id: picture
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.sheetWidth; height: parent.height
            source: leaf.modelData
            sourceSize.width: 1200
            asynchronous: true
        }
        Txt { visible: picture.status === Image.Error; anchors.centerIn: parent; text: Translation.tr("This page did not load"); color: Skin.aisle }
    }
    footer: Item {
        width: root.width; height: Skin.px(150)
        Btn { anchors.centerIn: parent; label: ReaderState.chapterIndex < ReaderState.chapters.length - 1 ? Translation.tr("Next chapter") : Translation.tr("Close"); onActivated: turn.restart() }
        Timer { id: turn; interval: 0; onTriggered: if (ReaderState.chapterIndex < ReaderState.chapters.length - 1) root.next(); else ReaderState.close() }
    }
}
