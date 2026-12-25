pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"

// What was moved to the trash: put any of it back, or empty the trash for good.
PrSheet {
    id: root
    required property var trash
    required property var store
    property bool confirming: false
    cardWidth: PrSkin.body * 36
    title: Translation.tr("Trash")

    onOpenChanged: if (root.open) { root.confirming = false; root.trash.refresh(); }
    // Close, which had the keyboard, is gone while it asks.
    onConfirmingChanged: if (root.confirming) keep.forceActiveFocus()

    function label(entry: var): string {
        if (entry.files.length === 1)
            return entry.folder !== "" ? Translation.tr("%1, from %2").arg(entry.name).arg(entry.folder) : entry.name;
        if (entry.folder !== "")
            return Translation.tr("Folder %1 · %2 presets").arg(entry.folder).arg(entry.files.length);
        return Translation.tr("%1 presets").arg(entry.files.length);
    }

    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: PrSkin.body * 20
        clip: true
        spacing: 2
        model: root.trash.reading ? [] : root.trash.entries
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: PrScrollBar {}
        delegate: RowLayout {
            id: row
            required property var modelData
            width: ListView.view.width - PrSkin.gap
            spacing: PrSkin.gap
            PrGlyph { name: row.modelData.files.length === 1 ? "palette" : "folder"; color: PrSkin.muted }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PrText { Layout.fillWidth: true; text: root.label(row.modelData) }
                PrText { Layout.fillWidth: true; role: "meta"; color: PrSkin.muted; text: Translation.tr("Moved %1").arg(new Date(row.modelData.ms).toLocaleString(Qt.locale(), Locale.ShortFormat)) }
            }
            PrButton { label: Translation.tr("Restore"); symbol: "restore_from_trash"; enabled: !root.store.busy; onClicked: root.trash.restore(row.modelData.stamp) }
        }
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - PrSkin.pad * 2
            visible: root.trash.reading || root.trash.failed || root.trash.entries.length === 0
            PrText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: root.trash.failed ? PrSkin.danger : PrSkin.muted
                text: root.trash.reading ? Translation.tr("Reading the trash…") : root.trash.failed ? Translation.tr("Could not read the trash.") : Translation.tr("The trash is empty.")
            }
            PrButton { visible: root.trash.failed; Layout.alignment: Qt.AlignHCenter; label: Translation.tr("Try again"); symbol: "refresh"; onClicked: root.trash.refresh() }
        }
    }
    footer: [
        PrText { visible: root.confirming; Layout.fillWidth: true; wrapMode: Text.Wrap; color: PrSkin.danger; text: Translation.tr("Delete everything in the trash for good?") },
        Item { visible: !root.confirming; Layout.fillWidth: true },
        PrButton { id: keep; visible: root.confirming; label: Translation.tr("Cancel"); onClicked: root.confirming = false },
        PrButton {
            label: Translation.tr("Empty trash"); symbol: "delete_forever"; danger: true
            enabled: !root.store.busy && root.trash.entries.length > 0
            onClicked: { if (!root.confirming) { root.confirming = true; return; } root.confirming = false; root.trash.empty(); }
        },
        PrButton { visible: !root.confirming; label: Translation.tr("Close"); primary: true; onClicked: root.closed() }
    ]
}
