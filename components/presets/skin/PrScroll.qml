import QtQuick
import QtQuick.Controls

// A column that scrolls when it is taller than its place, and follows the keyboard to a control out of sight.
Flickable {
    id: root
    default property alias content: holder.data
    readonly property Item focusNow: Window.activeFocusItem
    clip: true
    contentWidth: width
    contentHeight: holder.childrenRect.height + PrSkin.small
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: PrScrollBar {}
    onFocusNowChanged: {
        let up = root.focusNow;
        while (up && up !== holder) up = up.parent;
        if (!up) return;
        const y = root.focusNow.mapToItem(holder, 0, 0).y;
        const end = y + root.focusNow.height + PrSkin.gap;
        if (y - PrSkin.gap < root.contentY) root.contentY = Math.max(0, y - PrSkin.gap);
        else if (end > root.contentY + root.height) root.contentY = Math.max(0, Math.min(root.contentHeight, end) - root.height);
    }
    // The room at the sides is for the ring round a control at the edge.
    Item { id: holder; x: PrSkin.small / 2; width: root.width - PrSkin.gap - PrSkin.small / 2; height: childrenRect.height }
}
