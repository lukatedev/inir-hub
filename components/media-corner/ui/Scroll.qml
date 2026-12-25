import QtQuick
import "../state"

// A page that scrolls, and that the arrow keys can carry along.
Flickable {
    id: root

    property real pad: Skin.px(90)
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    flickableDirection: Flickable.VerticalFlick
    clip: true

    function glide(y: real): void {
        Corner.peek = null
        slide.stop()
        slide.from = root.contentY
        slide.to = Math.max(0, Math.min(Math.max(0, root.contentHeight - root.height), y))
        slide.start()
    }
    function glideBy(sign: int): void { root.glide(root.contentY + sign * root.height * 0.6) }
    function glideTo(item: Item): void {
        const top = item.mapToItem(root.contentItem, 0, 0).y
        if (top - root.pad < root.contentY) root.glide(top - root.pad)
        else if (top + item.height + root.pad > root.contentY + root.height) root.glide(top + item.height + root.pad - root.height)
    }

    NumberAnimation {
        id: slide
        target: root
        property: "contentY"
        duration: Skin.ms(320)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Skin.arrive
    }
    onMovementStarted: slide.stop()

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse
        onWheel: event => {
            const base = slide.running ? slide.to : root.contentY
            root.glide(base - event.angleDelta.y * 1.4)
        }
    }
}
