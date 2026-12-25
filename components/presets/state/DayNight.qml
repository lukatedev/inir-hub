// Day and night, built only while the person has it on: it looks at the clock once a minute and asks for the preset of
// the half of the day that began. A look put on by hand stays until the next change.
import QtQuick
import Quickshell
import "../logic/ScheduleLogic.js" as Schedule

Item {
    id: root
    signal wanted(string rel)
    readonly property string slot: Schedule.slotAt(clock.hours * 60 + clock.minutes, Schedule.parseTime(PresetOptions.dayStart), Schedule.parseTime(PresetOptions.nightStart))
    // The slot this shell last changed the look for, kept so that a restart does not put the preset on again.
    readonly property bool due: PresetIndex.ready && root.slot !== "" && root.slot !== PresetIndex.slot
    onDueChanged: settle.restart()
    Component.onCompleted: settle.restart()

    Timer {
        id: settle
        interval: 0
        onTriggered: {
            if (!root.due) return;
            const rel = root.slot === "day" ? PresetOptions.dayPreset : PresetOptions.nightPreset;
            PresetIndex.setSlot(root.slot);
            if (rel !== "") root.wanted(rel);
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
