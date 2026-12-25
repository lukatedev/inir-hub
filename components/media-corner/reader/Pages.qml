import QtQuick
import qs.services
import "../ui"
import "../state"

// A chapter a page at a time. The next page is fetched while this one is read.
Item {
    id: root

    signal next()
    signal previous()
    signal tapped()
    readonly property int at: ReaderState.currentPage

    function side(by: int): void {
        const to = root.at + by
        if (to < 0) root.previous()
        else if (to >= ReaderState.pages.length) root.next()
        else { ReaderState.currentPage = to; keep.restart() }
    }
    function scroll(part: real): void { root.side(part > 0 ? 1 : -1) }
    Timer { id: keep; interval: 800; onTriggered: ReaderState.saveProgress() }

    Image {
        id: page
        anchors.fill: parent
        source: ReaderState.pages[root.at] ?? ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        retainWhileLoading: true
        sourceSize.height: 2000
    }
    Image { visible: false; source: ReaderState.pages[root.at + 1] ?? ""; asynchronous: true; sourceSize.height: 2000 }
    Beam { visible: page.status === Image.Loading; running: visible; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Skin.px(24) } width: Skin.px(180) }
    Txt { visible: page.status === Image.Error; anchors.centerIn: parent; text: Translation.tr("This page did not load"); color: Skin.aisle }
    TapHandler {
        onTapped: point => {
            if (point.position.x < root.width * 0.3) root.side(-1)
            else if (point.position.x > root.width * 0.7) root.side(1)
            else root.tapped()
        }
    }
    WheelHandler { onWheel: event => { if (!pause.running) { pause.restart(); root.side(event.angleDelta.y < 0 ? 1 : -1) } } }
    Timer { id: pause; interval: 220 }
}
