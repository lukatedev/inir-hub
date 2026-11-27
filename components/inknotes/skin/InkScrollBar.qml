import QtQuick
import QtQuick.Controls

// A scroll thumb in the family's muted ink. iRiS keeps it out of sight until the pointer reaches for it; the others
// show it while the view scrolls.
ScrollBar {
    id: root
    readonly property bool shows: root.size < 1 && (InkSkin.iris ? root.hovered || root.pressed : root.active)
    policy: ScrollBar.AsNeeded
    contentItem: Rectangle {
        implicitWidth: Math.round(InkSkin.small * 0.75)
        radius: width / 2
        color: InkSkin.muted
        opacity: root.shows ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: InkSkin.feedbackMs; easing.type: InkSkin.feedbackEasing; easing.bezierCurve: InkSkin.feedbackCurve } }
    }
}
