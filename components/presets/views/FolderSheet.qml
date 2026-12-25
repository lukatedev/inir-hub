import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import "../skin"
import "../state"
import "../logic/StoreLogic.js" as Files

// Where the presets live. A folder is checked (absolute, can be made, can be written) before it is used; a folder that
// fails says why and nothing changes.
PrSheet {
    id: root
    required property var store
    property string error: ""
    property bool checking: false
    readonly property bool typing: path.focused

    cardWidth: PrSkin.body * 34
    title: Translation.tr("Presets folder")
    onOpenChanged: if (root.open) { path.text = PresetOptions.root !== "" ? PresetOptions.root : PresetOptions.rootDir; root.error = ""; root.checking = false; }

    function check(): void {
        const full = Files.expandPath(path.text, Quickshell.env("HOME"));
        if (!Files.validRoot(full)) { root.error = Translation.tr("Use a full path that starts with / or ~, without .. or .trash."); return; }
        root.error = "";
        root.checking = true;
        root.store.run(["mkdir", "-p", "--", full], () => root.store.run(["test", "-d", full], isDir => root.store.run(["test", "-w", full], writable => {
            root.checking = false;
            if (isDir !== 0) { root.error = Translation.tr("That folder cannot be made."); return; }
            if (writable !== 0) { root.error = Translation.tr("Presets cannot write in that folder."); return; }
            PresetOptions.set("root", full === PresetOptions.defaultRoot ? "" : full);
            root.closed();
        })));
    }

    PrText {
        visible: PresetOptions.rootInvalid
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: PrSkin.danger
        text: Translation.tr("The folder in the settings file (%1) cannot be used, so the default folder is shown.").arg(PresetOptions.root)
    }
    PrText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: PrSkin.muted
        text: Translation.tr("Presets are files in this folder. Choosing another one does not move them.")
    }
    PrField {
        id: path
        Layout.fillWidth: true
        icon: "folder"
        placeholder: PresetOptions.defaultRoot
        onAccepted: if (!root.checking) root.check()
    }
    PrText { visible: root.error !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; color: PrSkin.danger; text: root.error }
    RowLayout {
        Layout.fillWidth: true
        PrButton { label: Translation.tr("Use the default"); enabled: !root.checking; onClicked: path.text = PresetOptions.defaultRoot }
        Item { Layout.fillWidth: true }
        PrButton { label: Translation.tr("Cancel"); onClicked: root.closed() }
        PrButton { label: Translation.tr("Save"); primary: true; enabled: !root.checking && path.text.trim() !== ""; onClicked: root.check() }
    }
}
