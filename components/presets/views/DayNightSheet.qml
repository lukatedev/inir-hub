import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"
import "../logic/ScheduleLogic.js" as Schedule
import "../logic/StoreLogic.js" as Files

// Two presets that change over by themselves at the times set here. Nothing changes until it is saved.
PrSheet {
    id: root
    required property var store
    property bool on: false
    property string dayPreset: ""
    property string nightPreset: ""
    readonly property int dayAt: Schedule.parseTime(dayTime.text)
    readonly property int nightAt: Schedule.parseTime(nightTime.text)
    readonly property string problem: !root.on ? ""
        : root.dayAt < 0 || root.nightAt < 0 ? Translation.tr("Write the times as hours and minutes, like 07:30.")
        : root.dayAt === root.nightAt ? Translation.tr("Day and night cannot start at the same time.")
        : root.dayPreset === "" || root.nightPreset === "" ? Translation.tr("Choose a preset for the day and one for the night.") : ""
    readonly property var options: root.store.presets.map(p => ({ value: Files.relOf(root.store.rootDir, p.file), label: p.folder !== "" ? p.name + "  ·  " + p.folder : p.name }))

    cardWidth: PrSkin.body * 36
    title: Translation.tr("Day and night")
    onOpenChanged: {
        if (!root.open) return;
        const known = rel => root.options.some(o => o.value === rel) ? rel : "";
        root.on = PresetOptions.dayNight;
        root.dayPreset = known(PresetOptions.dayPreset);
        root.nightPreset = known(PresetOptions.nightPreset);
        dayTime.text = PresetOptions.dayStart;
        nightTime.text = PresetOptions.nightStart;
    }
    function save(): void {
        PresetOptions.set("dayPreset", root.dayPreset);
        PresetOptions.set("nightPreset", root.nightPreset);
        if (root.problem === "" && root.dayAt >= 0 && root.nightAt >= 0) {
            PresetOptions.set("dayStart", dayTime.text.trim());
            PresetOptions.set("nightStart", nightTime.text.trim());
        }
        // Forgetting the last change puts on the preset for this hour right away.
        PresetIndex.setSlot("");
        PresetOptions.set("dayNight", root.on);
        root.closed();
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: PrSkin.gap
        PrText { Layout.fillWidth: true; wrapMode: Text.Wrap; elide: Text.ElideNone; text: Translation.tr("Change the look by itself, one preset by day and another by night") }
        PrSwitch { label: Translation.tr("Change the look by itself"); checked: root.on; onToggled: value => root.on = value }
    }
    PrText {
        visible: root.store.presets.length < 2
        Layout.fillWidth: true
        wrapMode: Text.Wrap; elide: Text.ElideNone; color: PrSkin.muted
        text: Translation.tr("You need two presets for this. Save one with the look for the day and one for the night.")
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: PrSkin.gap
        rowSpacing: PrSkin.small
        enabled: root.on
        PrText { text: "" }
        PrText { text: Translation.tr("From"); role: "label" }
        PrText { Layout.fillWidth: true; text: Translation.tr("Preset"); role: "label" }
        PrText { text: Translation.tr("Day") }
        PrField { id: dayTime; implicitWidth: PrSkin.body * 6; label: Translation.tr("The day starts at"); placeholder: "07:00"; invalid: root.on && root.dayAt < 0 }
        PrSelect { Layout.fillWidth: true; title: Translation.tr("Preset for the day"); options: root.options; current: root.dayPreset; fallback: Translation.tr("Choose a preset"); onPicked: value => root.dayPreset = value }
        PrText { text: Translation.tr("Night") }
        PrField { id: nightTime; implicitWidth: PrSkin.body * 6; label: Translation.tr("The night starts at"); placeholder: "19:00"; invalid: root.on && root.nightAt < 0 }
        PrSelect { Layout.fillWidth: true; title: Translation.tr("Preset for the night"); options: root.options; current: root.nightPreset; fallback: Translation.tr("Choose a preset"); onPicked: value => root.nightPreset = value }
    }
    PrText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap; elide: Text.ElideNone
        role: "meta"; color: root.problem !== "" ? PrSkin.danger : PrSkin.muted
        text: root.problem !== "" ? root.problem
            : root.on ? Translation.tr("Saving puts on the preset for this hour. A look you choose by hand stays until the next change. Presets checks the clock once a minute.")
            : Translation.tr("While this is off, Presets does nothing in the background.")
    }
    footer: [
        Item { Layout.fillWidth: true },
        PrButton { label: Translation.tr("Cancel"); onClicked: root.closed() },
        PrButton { label: Translation.tr("Save"); primary: true; enabled: root.problem === ""; onClicked: root.save() }
    ]
}
