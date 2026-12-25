import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../logic/PresetLogic.js" as Logic

// Three questions about groups of settings. save: name, folder and the groups to keep from the current look.
// update: the groups to read again from the current look. edit: the groups the preset keeps.
PrSheet {
    id: root
    property string mode: "save"
    property var available: []
    property var selected: []
    property var folders: []
    property string folder: ""
    property string presetName: ""
    property bool reading: false
    // The current look is NiHiL's, whose own settings iNiR keeps in no look.
    property bool nihil: false
    readonly property bool named: root.mode !== "save" || root.presetName.trim() !== ""
    signal submitted(string name, string folder, var groups)

    cardWidth: PrSkin.body * 30
    title: root.mode === "save" ? Translation.tr("Save current look") : root.mode === "update" ? Translation.tr("Update from current look") : Translation.tr("Edit saved groups")

    firstField: root.mode === "save" ? nameField : null
    onOpenChanged: if (root.open && root.mode === "save") nameField.text = root.presetName

    function toggle(id: string, on: bool): void {
        root.selected = on ? root.selected.concat([id]) : root.selected.filter(x => x !== id);
    }

    PrText { visible: root.mode === "save"; Layout.fillWidth: true; text: Translation.tr("Name"); role: "label" }
    PrField {
        id: nameField
        visible: root.mode === "save"
        Layout.fillWidth: true
        label: Translation.tr("Name")
        onTextChanged: root.presetName = text
        onAccepted: if (root.selected.length > 0 && root.named) root.submitted(root.presetName.trim(), root.folder, root.selected)
    }
    PrText { visible: root.mode === "save"; Layout.fillWidth: true; text: Translation.tr("Folder"); role: "label" }
    PrSelect {
        visible: root.mode === "save"
        title: Translation.tr("Folder")
        current: root.folder
        fallback: Translation.tr("No folder")
        options: [{ value: "", label: Translation.tr("No folder") }].concat(root.folders.map(f => ({ value: f, label: f })))
        onPicked: value => root.folder = value
    }
    PrText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap; elide: Text.ElideNone
        color: PrSkin.muted
        text: root.reading ? Translation.tr("Reading the current look…")
            : root.mode === "save" ? Translation.tr("Groups to keep. A group the current look does not have cannot be chosen.")
            : root.mode === "update" ? Translation.tr("Groups to read again from the current look. The others stay as saved.")
            : Translation.tr("Groups the preset keeps. A group you leave out is removed from it.")
    }
    GridLayout {
        Layout.fillWidth: true
        columns: width > PrSkin.body * 24 ? 2 : 1
        columnSpacing: PrSkin.small
        rowSpacing: 0
        Repeater {
            model: Logic.GROUPS
            GroupCheck {
                id: check
                required property var modelData
                Layout.fillWidth: true
                label: Translation.tr(check.modelData.label)
                enabled: root.available.indexOf(check.modelData.id) >= 0
                checked: root.selected.indexOf(check.modelData.id) >= 0
                onToggled: value => root.toggle(check.modelData.id, value)
            }
        }
    }
    PrText {
        visible: root.nihil && root.mode !== "edit"
        Layout.fillWidth: true
        wrapMode: Text.Wrap; elide: Text.ElideNone; role: "meta"; color: PrSkin.muted
        text: Translation.tr("You are on NiHiL. iNiR does not keep its own settings in a look, so the preset saves the family, theme, wallpaper and the rest, but not those.")
    }
    PrText {
        visible: !root.reading && root.available.length === 0
        Layout.fillWidth: true
        wrapMode: Text.Wrap; elide: Text.ElideNone
        color: PrSkin.danger
        text: Translation.tr("No settings could be read from the current look.")
    }
    footer: [
        Item { Layout.fillWidth: true },
        PrButton { label: Translation.tr("Cancel"); onClicked: root.closed() },
        PrButton {
            label: root.mode === "update" ? Translation.tr("Update") : Translation.tr("Save")
            primary: true
            enabled: !root.reading && root.selected.length > 0 && root.named
            onClicked: root.submitted(root.presetName.trim(), root.folder, root.selected)
        }
    ]
}
