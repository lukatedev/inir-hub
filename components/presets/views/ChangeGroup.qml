pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../logic/QuickCatalog.js" as Catalog
import "../logic/StoreLogic.js" as Files

// One group of the preset: whether to apply it, how much it changes, and each change as before and after.
ColumnLayout {
    id: root
    property string label: ""
    property bool checked: true
    // Rows of PresetLogic.changes for this group, or null while the current look is not known.
    property var rows: null
    property bool open: false
    readonly property int most: 30
    signal toggled(bool checked)
    signal openToggled()
    spacing: 0

    function shown(row: var, value: var): string {
        if (value === undefined || value === null || value === "") return Translation.tr("Default");
        if (row.text === "family") return Files.familyLabel(value);
        if (row.text === "wallpaper") return Files.baseName(value);
        if (typeof value === "boolean") return value ? Translation.tr("On") : Translation.tr("Off");
        if (Array.isArray(value)) return value.length === 1 ? Translation.tr("1 item") : Translation.tr("%1 items").arg(value.length);
        if (typeof value === "object") return Translation.tr("%1 items").arg(Object.keys(value).length);
        const entry = Catalog.entryFor(row.text);
        const option = entry && entry.options ? entry.options.find(o => o.value === value) : undefined;
        if (option) return Translation.tr(option.label);
        return typeof value === "number" ? String(Math.round(value * 100) / 100) : String(value);
    }
    function title(row: var): string {
        if (row.text === "family") return Translation.tr("Shell family");
        if (row.text === "wallpaper") return Translation.tr("Wallpaper");
        const entry = Catalog.entryFor(row.text);
        return entry ? Translation.tr(entry.label) : Catalog.labelFor(row.text);
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0
        GroupCheck {
            Layout.fillWidth: true
            label: root.label
            checked: root.checked
            note: root.rows === null ? "" : root.rows.length === 0 ? Translation.tr("Same as now") : root.rows.length === 1 ? Translation.tr("1 change") : Translation.tr("%1 changes").arg(root.rows.length)
            onToggled: on => root.toggled(on)
        }
        PrButton {
            opacity: enabled ? 1 : 0
            enabled: root.rows !== null && root.rows.length > 0
            symbol: root.open ? "expand_less" : "expand_more"
            quiet: true
            hint: root.open ? Translation.tr("Hide the changes") : Translation.tr("Show the changes")
            name: hint + ", " + root.label
            onClicked: root.openToggled()
        }
    }
    Repeater {
        model: root.open && root.rows !== null ? root.rows.slice(0, root.most) : []
        RowLayout {
            id: change
            required property var modelData
            readonly property string before: root.shown(change.modelData, change.modelData.from)
            readonly property string after: root.shown(change.modelData, change.modelData.to)
            Layout.fillWidth: true
            Layout.leftMargin: PrSkin.small * 2 + PrSkin.body * 1.25
            Layout.rightMargin: PrSkin.small
            Layout.bottomMargin: PrSkin.small
            spacing: PrSkin.small
            Accessible.role: Accessible.StaticText
            Accessible.name: Translation.tr("%1: from %2 to %3").arg(root.title(change.modelData)).arg(change.before).arg(change.after)
            PrText { Layout.fillWidth: true; Layout.preferredWidth: 4; role: "meta"; color: PrSkin.muted; wrapMode: Text.Wrap; elide: Text.ElideNone; text: root.title(change.modelData); Accessible.ignored: true }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 5
                spacing: PrSkin.small / 2
                Dab { value: change.modelData.from }
                PrText { Layout.maximumWidth: PrSkin.body * 7; role: "meta"; color: PrSkin.muted; text: change.before; Accessible.ignored: true }
                PrGlyph { name: "arrow_forward"; iconSize: PrSkin.meta; color: PrSkin.muted }
                Dab { value: change.modelData.to }
                PrText { Layout.fillWidth: true; role: "meta"; text: change.after; Accessible.ignored: true }
            }
        }
    }
    PrText {
        visible: root.open && root.rows !== null && root.rows.length > root.most
        Layout.leftMargin: PrSkin.small * 2 + PrSkin.body * 1.25
        role: "meta"; color: PrSkin.muted
        text: root.rows === null ? "" : Translation.tr("And %1 more").arg(root.rows.length - root.most)
    }

    // The colour itself beside its code.
    component Dab: Rectangle {
        property var value
        visible: Catalog.isColour(value)
        implicitWidth: PrSkin.meta
        implicitHeight: PrSkin.meta
        radius: 3
        color: visible ? value : "transparent"
        border.width: 1
        border.color: PrSkin.line
    }
}
