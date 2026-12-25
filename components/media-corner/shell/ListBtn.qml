import QtQuick
import qs.services
import "../ui"
import "../state"

// Puts a title in My list, or takes it out.
IconBtn {
    id: root

    property var item: null
    readonly property bool saved: root.item !== null && ProfileStore.activeProfile !== null && ProfileStore.isInWatchlist(root.item)
    icon: root.saved ? "check" : "add"
    label: root.saved ? Translation.tr("Take out of my list") : Translation.tr("Add to my list")
    onActivated: ProfileStore.toggleWatchlist(root.item)
}
