pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../logic/PresetLogic.js" as Logic
import "../logic/QuickCatalog.js" as Catalog

// The settings inside a preset as a Settings page: named rows by section, every other setting under More settings,
// and the settings the preset keeps as they are. Changes are saved together; the whole look is not saved again.
PrSheet {
    id: root
    property var preset: null
    // QuickCatalog.build, with the words translated.
    property var built: ({ curated: [], more: [], kept: [] })
    // Changed settings by dotted path: { path, value, valid, raw, removed, back }.
    property var edits: ({})
    property string query: ""
    property string sectionFilter: "all"
    property bool moreOpen: false
    readonly property var sectionLabels: {
        const out = {};
        Catalog.SECTIONS.forEach(s => out[s.id] = Translation.tr(s.label));
        return out;
    }
    readonly property var presentSections: {
        const seen = {};
        const out = [];
        (root.built.curated || []).forEach(r => {
            if (!seen[r.section]) { seen[r.section] = true; out.push({ id: r.section, label: root.sectionLabels[r.section] || r.section }); }
        });
        return out;
    }
    readonly property var items: {
        const all = Catalog.arrange(root.built, root.query, root.moreOpen, root.sectionLabels);
        if (root.sectionFilter === "all") return all;
        if (root.sectionFilter === "changed") return all.filter(it => it.row && root.edits[it.row.text] !== undefined);
        return all.filter(it => it.row && it.row.section === root.sectionFilter);
    }
    readonly property int changedCount: Object.keys(root.edits).length
    readonly property bool valid: Object.keys(root.edits).every(key => root.edits[key].valid !== false)
    readonly property bool typing: search.focused
    signal submitted(var edits)

    cardWidth: PrSkin.body * 50
    title: Translation.tr("Quick edit")

    function focusSearch(): void { search.focusField() }
    onOpenChanged: {
        if (!root.open) return;
        root.edits = ({});
        root.sectionFilter = "all";
        root.moreOpen = false;
        search.text = "";
        root.built = root.preset ? root.translated(root.preset) : ({ curated: [], more: [], kept: [] });
        search.focusField();
    }
    function translated(preset: var): var {
        const saved = Array.isArray(preset.presetGroups) ? preset.presetGroups : Logic.groupsPresent(preset);
        const out = Catalog.build(Logic.flatten(preset), saved, typeof preset.family === "string" ? preset.family : "", Logic.keptPaths(preset), Logic.groupOf);
        out.curated.forEach(r => { r.label = Translation.tr(r.label); r.hint = r.hint !== "" ? Translation.tr(r.hint) : ""; r.sectionLabel = root.sectionLabels[r.section]; });
        out.kept.forEach(r => { if (r.curated) r.label = Translation.tr(r.label); });
        return out;
    }
    function put(text: string, change: var): void {
        const next = Object.assign({}, root.edits);
        if (change === null) delete next[text]; else next[text] = change;
        root.edits = next;
    }
    function setEdit(row: var, value: var, valid: bool, raw: string): void {
        const same = valid && JSON.stringify(value) === JSON.stringify(row.value);
        root.put(row.text, same ? null : { path: row.path, value: value, valid: valid, raw: raw, removed: false, back: false });
    }

    PrText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: PrSkin.muted
        text: Translation.tr("Change what this preset sets. Remove a setting to leave it as you have it when the preset is applied.")
    }
    PrField {
        id: search
        Layout.fillWidth: true
        icon: "search"
        placeholder: Translation.tr("Search settings")
        onTextChanged: root.query = text
    }
    Flow {
        Layout.fillWidth: true
        spacing: PrSkin.small
        visible: root.presentSections.length > 1 || root.changedCount > 0
        PrButton {
            label: Translation.tr("All")
            quiet: true
            toggled: root.sectionFilter === "all"
            onClicked: root.sectionFilter = "all"
        }
        Repeater {
            model: root.presentSections
            delegate: PrButton {
                required property var modelData
                label: modelData.label
                quiet: true
                toggled: root.sectionFilter === modelData.id
                onClicked: root.sectionFilter = modelData.id
            }
        }
        PrButton {
            visible: root.changedCount > 0
            label: Translation.tr("Changed (%1)").arg(root.changedCount)
            quiet: true
            toggled: root.sectionFilter === "changed"
            onClicked: root.sectionFilter = "changed"
        }
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: PrSkin.body * 28
        clip: true
        spacing: 2
        model: root.items
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: PrScrollBar {}
        delegate: Loader {
            id: item
            required property var modelData
            width: ListView.view.width - PrSkin.gap * 1.5
            sourceComponent: ({ header: header, more: moreToggle, keptHeader: keptHeader, kept: keptRow })[item.modelData.type] ?? settingRow
            Component {
                id: header
                PrText { topPadding: PrSkin.gap; text: item.modelData.title; role: "label" }
            }
            Component {
                id: settingRow
                QuickEditRow {
                    row: item.modelData.row
                    edit: root.edits[item.modelData.row.text]
                    onEdited: (value, valid, raw) => root.setEdit(item.modelData.row, value, valid, raw)
                    onRemoveRequested: root.put(item.modelData.row.text, { path: item.modelData.row.path, removed: true, valid: true })
                    onRevertRequested: root.put(item.modelData.row.text, null)
                }
            }
            Component {
                id: moreToggle
                PaneRow {
                    label: Translation.tr("More settings") + "  ·  " + item.modelData.count
                    symbol: item.modelData.open ? "expand_less" : "expand_more"
                    onClicked: root.moreOpen = !root.moreOpen
                }
            }
            Component {
                id: keptHeader
                ColumnLayout {
                    spacing: 0
                    PrText { topPadding: PrSkin.gap; text: Translation.tr("Kept as you have it"); role: "label" }
                    PrText { Layout.fillWidth: true; Layout.preferredWidth: list.width - PrSkin.gap; text: Translation.tr("Applying the preset leaves these as they are on your desktop."); role: "meta"; color: PrSkin.muted; wrapMode: Text.Wrap }
                }
            }
            Component {
                id: keptRow
                RowLayout {
                    id: keptLine
                    readonly property bool back: root.edits[item.modelData.row.text] !== undefined
                    spacing: PrSkin.gap
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        RowLayout {
                            spacing: PrSkin.small
                            PrText { Layout.fillWidth: true; text: item.modelData.row.label }
                            Chip { visible: item.modelData.row.family !== ""; text: item.modelData.row.family }
                        }
                        PrText { visible: keptLine.back; text: Translation.tr("Comes back from your current look when you save."); role: "meta"; color: PrSkin.muted }
                    }
                    PrButton {
                        visible: !keptLine.back
                        label: Translation.tr("Bring back"); symbol: "settings_backup_restore"
                        onClicked: root.put(item.modelData.row.text, { path: item.modelData.row.path, back: true, valid: true })
                    }
                    PrButton { visible: keptLine.back; symbol: "undo"; quiet: true; hint: Translation.tr("Revert"); onClicked: root.put(item.modelData.row.text, null) }
                }
            }
        }
        PrText {
            visible: root.items.length === 0
            anchors.centerIn: parent
            width: parent.width - PrSkin.pad * 2
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: PrSkin.muted
            text: root.query === "" ? Translation.tr("This preset has no settings.") : Translation.tr("No setting matches the search.")
        }
    }
    RowLayout {
        Layout.fillWidth: true
        PrText { Layout.fillWidth: true; role: "meta"; color: PrSkin.muted; text: root.changedCount > 0 ? Translation.tr("%1 changed").arg(root.changedCount) : "" }
        PrButton { visible: root.changedCount > 0; label: Translation.tr("Reset all"); quiet: true; onClicked: { root.edits = ({}); if (root.sectionFilter === "changed") root.sectionFilter = "all"; } }
        PrButton { label: Translation.tr("Cancel"); onClicked: root.closed() }
        PrButton {
            label: Translation.tr("Save")
            primary: true
            enabled: root.changedCount > 0 && root.valid
            onClicked: root.submitted(root.edits)
        }
    }
}
