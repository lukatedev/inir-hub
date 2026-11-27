import QtQuick
import QtQuick.Layouts
import "../skin"

// One row of the folders pane.
Rectangle {
    id: root
    property string label: ""
    property string symbol: ""
    property string badge: ""
    property bool selected: false
    signal clicked()
    signal menu(point at)
    implicitHeight: Math.round(InkSkin.rowHeight * 0.8)
    radius: InkSkin.rowRadius
    color: root.selected ? InkSkin.navOn : area.containsMouse ? InkSkin.hover : "transparent"
    Behavior on color { InkFade {} }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: InkSkin.gap
        anchors.rightMargin: InkSkin.gap
        spacing: InkSkin.gap
        InkGlyph { name: root.symbol; color: root.selected ? InkSkin.navOnInk : InkSkin.muted; Behavior on color { InkFade {} } }
        InkText { Layout.fillWidth: true; text: root.label; color: root.selected ? InkSkin.navOnInk : InkSkin.text; Behavior on color { InkFade {} } }
        InkText { visible: root.badge !== ""; text: root.badge; role: "meta"; color: root.selected ? InkSkin.navOnInk : InkSkin.muted }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? root.menu(Qt.point(mouse.x, mouse.y)) : root.clicked()
    }
}
