import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"

// A look file from anywhere (a .look.json someone shared, an inir look export) kept as a preset in a folder.
PrSheet {
    id: root
    property var folders: []
    property string folder: ""
    readonly property bool typing: path.focused
    signal submitted(string path, string folder)

    cardWidth: PrSkin.body * 32
    title: Translation.tr("Import a look file")
    onOpenChanged: if (root.open) { path.text = ""; focusLater.restart() }
    Timer { id: focusLater; interval: 0; onTriggered: path.focusField() }

    PrText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: PrSkin.muted
        text: Translation.tr("The full path of a .look.json file. Presets keeps the groups it holds; your desktop does not change until you apply it.")
    }
    PrField {
        id: path
        Layout.fillWidth: true
        icon: "description"
        placeholder: "~/Downloads/sunset.look.json"
        onAccepted: if (path.text.trim() !== "") root.submitted(path.text, root.folder)
    }
    PrText { Layout.fillWidth: true; text: Translation.tr("Folder"); role: "label" }
    PrSelect {
        current: root.folder
        fallback: Translation.tr("No folder")
        options: [{ value: "", label: Translation.tr("No folder") }].concat(root.folders.map(f => ({ value: f, label: f })))
        onPicked: value => root.folder = value
    }
    RowLayout {
        Layout.fillWidth: true
        Item { Layout.fillWidth: true }
        PrButton { label: Translation.tr("Cancel"); onClicked: root.closed() }
        PrButton { label: Translation.tr("Import"); primary: true; enabled: path.text.trim() !== ""; onClicked: root.submitted(path.text, root.folder) }
    }
}
