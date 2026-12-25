pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: Math.round(StudioSkin.unit * 2.8)
    implicitHeight: Math.round(StudioSkin.unit * 1.55)
    radius: height / 2
    color: root.checked ? StudioSkin.brand : StudioSkin.cardHover
    border.width: root.checked ? 0 : 1
    border.color: StudioSkin.edgeStrong

    Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }

    Rectangle {
        width: root.height - 4
        height: width
        radius: width / 2
        y: 2
        x: root.checked ? root.width - width - 2 : 2
        color: StudioSkin.heroInk
        Behavior on x { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
