pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls

// A list of actions under an item, worked with the arrows, Enter and Escape. model: [{ text, iconName, action, danger }].
// Set model, then open(anchor, at).
Item {
    id: root
    property var model: []
    function open(anchor: Item, at: point): void {
        menu.parent = anchor;
        menu.x = at.x;
        menu.y = at.y;
        menu.open();
        menu.currentIndex = 0;
    }
    function close(): void { menu.close() }

    Menu {
        id: menu
        margins: PrSkin.small
        padding: PrSkin.small / 2
        implicitWidth: PrSkin.body * 16
        onAboutToShow: PrSkin.menu = root
        onClosed: if (PrSkin.menu === root) PrSkin.menu = null
        background: Rectangle { color: PrSkin.sheet; radius: PrSkin.radius; border.width: 1; border.color: PrSkin.line }
        Instantiator {
            model: root.model
            delegate: MenuItem {
                id: entry
                required property var modelData
                readonly property color ink: entry.modelData.danger ? PrSkin.danger : PrSkin.text
                text: entry.modelData.text
                implicitHeight: PrSkin.control
                onTriggered: entry.modelData.action()
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                background: Rectangle {
                    radius: PrSkin.smallRadius
                    color: entry.highlighted ? PrSkin.hover : "transparent"
                    border.width: entry.highlighted ? 1 : 0
                    border.color: PrSkin.mark
                }
                contentItem: Row {
                    spacing: PrSkin.gap
                    PrGlyph { anchors.verticalCenter: parent.verticalCenter; width: PrSkin.body * 1.4; name: entry.modelData.iconName ?? ""; color: entry.ink }
                    PrText { anchors.verticalCenter: parent.verticalCenter; width: parent.width - PrSkin.body * 1.4 - PrSkin.gap; text: entry.text; color: entry.ink; Accessible.ignored: true }
                }
            }
            onObjectAdded: (index, object) => menu.insertItem(index, object)
            onObjectRemoved: (index, object) => menu.removeItem(object)
        }
    }
}
