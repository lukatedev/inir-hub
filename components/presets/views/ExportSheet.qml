import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services
import "../skin"
import "../logic/PresetLogic.js" as Logic

// A copy of a preset as a look file: where it goes, and whether what only means something on this computer goes along.
PrSheet {
    id: root
    property var preset: null
    property bool forOthers: true
    readonly property var dropped: root.preset ? Logic.shareable(root.preset.look, Directories.homePath).left : []
    signal submitted(string dir, bool forOthers)

    cardWidth: PrSkin.body * 34
    title: root.preset ? Translation.tr("Export %1").arg(root.preset.name) : ""
    firstField: where
    onOpenChanged: if (root.open) { root.forOthers = true; if (where.text === "") where.text = Directories.documentsPath; }

    PrText { Layout.fillWidth: true; text: Translation.tr("Folder to save it in"); role: "label" }
    RowLayout {
        Layout.fillWidth: true
        spacing: PrSkin.small
        PrField { id: where; Layout.fillWidth: true; label: Translation.tr("Folder to save it in"); onAccepted: if (send.enabled) send.clicked() }
        PrButton { label: Translation.tr("Choose"); symbol: "folder_open"; onClicked: { picker.currentFolder = FileUtils.fileUrl(where.text); picker.open(); } }
    }
    GroupCheck {
        Layout.fillWidth: true
        label: Translation.tr("It is for someone else")
        checked: root.forOthers
        onToggled: on => root.forOthers = on
    }
    PrText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap; elide: Text.ElideNone
        role: "meta"; color: PrSkin.muted
        text: !root.forOthers ? Translation.tr("Everything goes along, also the paths of files in your home folder.")
            : root.dropped.length === 0 ? Translation.tr("Nothing in it names a file in your home folder, so everything goes along.")
            : root.dropped.indexOf("wallpaper") >= 0 ? Translation.tr("The wallpaper and other settings that name files in your home folder stay out: %1 in all. A look file never holds the picture itself.").arg(root.dropped.length)
            : Translation.tr("Settings that name files in your home folder stay out: %1 in all.").arg(root.dropped.length)
    }
    footer: [
        Item { Layout.fillWidth: true },
        PrButton { label: Translation.tr("Cancel"); onClicked: root.closed() },
        PrButton { id: send; label: Translation.tr("Export"); primary: true; enabled: where.text.trim() !== ""; onClicked: root.submitted(where.text, root.forOthers) }
    ]
    FilePickerDialog {
        id: picker
        selectFolder: true
        title: Translation.tr("Folder to save it in")
        onAccepted: where.text = FileUtils.trimFileProtocol(String(picker.selectedFolder))
    }
}
