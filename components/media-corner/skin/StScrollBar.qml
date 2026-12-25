pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls

ScrollBar {
    id: root
    policy: ScrollBar.AsNeeded
    contentItem: Rectangle {
        implicitWidth: 6
        implicitHeight: 6
        radius: 3
        color: root.pressed ? StudioSkin.muted : StudioSkin.edgeStrong
        opacity: root.active ? 0.9 : 0.0
        Behavior on opacity { NumberAnimation { duration: StudioSkin.animFast } }
    }
}
