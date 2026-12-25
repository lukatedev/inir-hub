import QtQuick
import "../state"

// A row of cards that slides sideways, with the wheel held by Shift, the arrow keys or the buttons at its ends.
ListView {
    id: root

    orientation: ListView.Horizontal
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationEnabled: false
    highlightFollowsCurrentItem: false
    cacheBuffer: Skin.px(400)
    clip: false
    leftMargin: Skin.margin
    rightMargin: Skin.margin

    readonly property real first: root.originX - root.leftMargin
    readonly property real last: Math.max(root.first, root.originX + root.contentWidth + root.rightMargin - root.width)
    readonly property bool canLeft: root.contentX > root.first + 1
    readonly property bool canRight: root.contentX < root.last - 1

    function glide(x: real): void {
        Corner.peek = null
        slide.stop()
        slide.from = root.contentX
        slide.to = Math.max(root.first, Math.min(root.last, x))
        slide.start()
    }
    function page(sign: int): void { root.glide(root.contentX + sign * (root.width - 2 * Skin.margin)) }
    function glideTo(item: Item): void {
        const x = item.mapToItem(root.contentItem, 0, 0).x
        if (x - Skin.margin < root.contentX) root.glide(x - Skin.margin)
        else if (x + item.width + Skin.margin > root.contentX + root.width) root.glide(x + item.width + Skin.margin - root.width)
    }

    NumberAnimation {
        id: slide
        target: root
        property: "contentX"
        duration: Skin.ms(420)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Skin.arrive
    }
    onMovementStarted: slide.stop()
}
