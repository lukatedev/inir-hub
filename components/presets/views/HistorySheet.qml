pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../logic/HistoryLogic.js" as History
import "../logic/StoreLogic.js" as Files

// The looks inir saved before each apply, import or restore: when and why, and going back to any one.
PrSheet {
    id: root
    required property var history
    required property var store
    // The snapshot file waiting for a second click to restore.
    property string asking: ""
    cardWidth: PrSkin.body * 40
    title: Translation.tr("Undo history")

    onOpenChanged: if (root.open) { root.asking = ""; root.history.refresh(); }

    function when(made: string): string {
        const ms = Files.madeMs(made);
        return isNaN(ms) ? Translation.tr("Unknown date") : Qt.formatDateTime(new Date(ms), Locale.ShortFormat);
    }
    function why(text: string): string {
        const r = History.reason(text);
        if (r.kind === "apply") return Translation.tr("Before a preset was applied");
        if (r.kind === "import") return Translation.tr("Before %1 was imported").arg(r.detail);
        if (r.kind === "restore") return Translation.tr("Before going back to an earlier look");
        return r.detail;
    }

    PrText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: PrSkin.muted
        text: Translation.tr("iNiR saves your look before each change. Going back saves the look you have now first, so it can be undone too.")
    }
    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: PrSkin.body * 22
        clip: true
        spacing: 2
        model: root.history.reading ? [] : root.history.entries
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: PrScrollBar {}
        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool confirming: root.asking === row.modelData.file
            width: ListView.view.width - PrSkin.gap
            height: line.implicitHeight + PrSkin.gap * 2
            radius: PrSkin.radius
            color: row.confirming ? PrSkin.rowOn : "transparent"
            RowLayout {
                id: line
                anchors.fill: parent
                anchors.leftMargin: PrSkin.gap
                anchors.rightMargin: PrSkin.small
                spacing: PrSkin.gap
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PrText { Layout.fillWidth: true; text: row.confirming ? Translation.tr("Go back to this look?") : root.why(row.modelData.why) }
                    PrText {
                        Layout.fillWidth: true
                        role: "meta"; color: PrSkin.muted
                        text: root.when(row.modelData.made) + (row.modelData.family !== "" ? "  ·  " + Files.familyLabel(row.modelData.family) : "")
                            + (row.modelData.wallpaper !== "" ? "  ·  " + Files.baseName(row.modelData.wallpaper) : "")
                    }
                }
                PrButton { visible: row.confirming; label: Translation.tr("Cancel"); onClicked: root.asking = "" }
                PrButton {
                    label: Translation.tr("Go back"); symbol: "history"; primary: row.confirming
                    enabled: !root.store.busy
                    onClicked: {
                        if (!row.confirming) { root.asking = row.modelData.file; return; }
                        root.asking = "";
                        root.history.restore(row.modelData.file);
                    }
                }
            }
        }
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - PrSkin.pad * 2
            visible: root.history.reading || root.history.failed || root.history.entries.length === 0
            spacing: PrSkin.gap
            PrText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: root.history.failed ? PrSkin.danger : PrSkin.muted
                text: root.history.reading ? Translation.tr("Reading the history…")
                    : root.history.failed ? Translation.tr("Could not read the history.")
                    : Translation.tr("No saved looks yet. iNiR saves one before each apply.")
            }
            PrButton {
                visible: root.history.failed && !root.history.reading
                Layout.alignment: Qt.AlignHCenter
                label: Translation.tr("Try again"); symbol: "refresh"
                onClicked: root.history.refresh()
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        PrText { Layout.fillWidth: true; visible: root.store.busy; text: Translation.tr("Working on it…"); role: "meta"; color: PrSkin.muted }
        Item { Layout.fillWidth: true; visible: !root.store.busy }
        PrButton { label: Translation.tr("Close"); primary: true; onClicked: root.closed() }
    }
}
