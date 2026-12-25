pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../logic/PresetLogic.js" as Logic
import "../logic/StoreLogic.js" as Files

// The chosen preset: what it looks like, whether it is on, what applying it would change, and everything done with it.
Rectangle {
    id: root
    required property var store
    property var preset: null
    property bool withWallpaper: true
    property bool narrow: false
    readonly property bool idle: root.preset !== null && !root.store.busy
    // The preset's groups to apply: all of them each time another preset is chosen.
    property var chosen: []
    // The group whose changes are shown.
    property string openGroup: ""
    property bool wallpaperGone: false
    readonly property string file: root.preset ? root.preset.file : ""
    readonly property int differs: root.store.differs[root.file] ?? -1
    // What the chosen groups would change, by group; null while the current look is not known.
    readonly property var changes: {
        if (root.preset === null || root.store.currentLook === null) return null;
        const out = {};
        Logic.changes(root.store.currentLook, root.preset.look, root.preset.groups, root.withWallpaper).forEach(row => {
            if (out[row.group] === undefined) out[row.group] = [];
            out[row.group].push(row);
        });
        return out;
    }
    readonly property var notices: root.preset ? root.warn(root.preset) : []
    signal applyRequested(var groups)
    signal undoRequested()
    signal updateRequested()
    signal groupsRequested()
    signal quickEditRequested()
    signal renameRequested()
    signal duplicateRequested()
    signal exportRequested()
    signal moveTo(string folder)
    signal deleteRequested()
    signal wallpaperToggled(bool enabled)
    signal backRequested()
    color: PrSkin.side
    radius: PrSkin.cardRadius

    onFileChanged: {
        root.openGroup = "";
        root.wallpaperGone = false;
        root.chosen = root.preset ? root.preset.groups.slice() : [];
        const path = root.preset ? root.preset.wallpaper : "";
        const file = root.file;
        if (path !== "" && !root.preset.look.wallpaper.url)
            root.store.run(["test", "-r", path], code => { if (root.file === file) root.wallpaperGone = code !== 0; });
    }
    // The groups may change under the same file (Edit saved groups, Update).
    onPresetChanged: if (root.preset) root.chosen = root.preset.groups.filter(g => root.chosen.indexOf(g) >= 0)

    function warn(preset: var): var {
        const out = [];
        if (preset.family !== "" && Plugins.ready && !Plugins.has(preset.family))
            out.push(Translation.tr("%1 is not installed here, so its bar and panels cannot be shown.").arg(Files.familyLabel(preset.family)));
        if (root.wallpaperGone)
            out.push(Translation.tr("Its wallpaper is gone from %1. Applying keeps the one you have.").arg(Files.folderOf(preset.wallpaper)));
        const have = Qt.fontFamilies();
        const missing = Logic.fontsOf(preset.look).filter(name => have.indexOf(name) < 0);
        if (missing.length > 0)
            out.push(Translation.tr("Fonts not installed here: %1. Another one takes their place.").arg(missing.join(", ")));
        if (preset.family === "nihil")
            out.push(Translation.tr("iNiR does not keep NiHiL's own settings in a look, so a preset brings the family back without them."));
        return out;
    }
    function groupLabel(id: string): string {
        const group = Logic.GROUPS.find(g => g.id === id);
        return group ? Translation.tr(group.label) : id;
    }
    function when(made: string): string {
        const ms = Files.madeMs(made);
        return isNaN(ms) ? "" : Translation.tr("Saved %1").arg(new Date(ms).toLocaleDateString(Qt.locale(), Locale.ShortFormat));
    }

    PrText {
        visible: root.preset === null
        anchors.centerIn: parent
        width: parent.width - PrSkin.pad * 2
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        elide: Text.ElideNone
        color: PrSkin.muted
        text: Translation.tr("Choose a preset to see what it would change.")
    }
    ColumnLayout {
        visible: root.preset !== null || root.narrow
        anchors.fill: parent
        anchors.margins: PrSkin.gap
        spacing: PrSkin.gap
        PrButton { visible: root.narrow; symbol: "arrow_back"; quiet: true; label: Translation.tr("Presets"); onClicked: root.backRequested() }
        PrScroll {
            visible: root.preset !== null
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                width: parent.width
                spacing: PrSkin.gap
                // One per preset, so a picture never changes in place.
                Repeater {
                    model: root.preset ? [root.preset] : []
                    LookArt { required property var modelData; preset: modelData; Layout.fillWidth: true; Layout.preferredHeight: width * 10 / 16 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: PrSkin.small / 2
                    PrText { Layout.fillWidth: true; text: root.preset ? root.preset.name : ""; role: "title"; wrapMode: Text.Wrap; elide: Text.ElideNone; Accessible.role: Accessible.Heading }
                    PrText {
                        Layout.fillWidth: true
                        role: "meta"; color: PrSkin.muted; wrapMode: Text.Wrap; elide: Text.ElideNone
                        text: root.preset ? [Files.familyLabel(root.preset.family), root.preset.folder, root.when(root.preset.made)].filter(t => t !== "").join("  ·  ") : ""
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: PrSkin.small
                    PrGlyph { name: root.differs === 0 ? "check_circle" : root.differs > 0 ? "difference" : root.store.lookFailed ? "error" : "hourglass_empty"; color: root.differs === 0 ? PrSkin.mark : PrSkin.muted }
                    PrText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap; elide: Text.ElideNone
                        text: root.store.busy ? Translation.tr("Working on it…")
                            : root.differs === 0 ? Translation.tr("This is how your desktop looks now.")
                            : root.differs === 1 ? Translation.tr("1 setting differs from your desktop now.")
                            : root.differs > 1 ? Translation.tr("%1 settings differ from your desktop now.").arg(root.differs)
                            : root.store.lookFailed ? Translation.tr("Could not read the current look.") : Translation.tr("Reading the current look…")
                    }
                    PrButton { visible: root.store.lookFailed && !root.store.readingLook; label: Translation.tr("Try again"); onClicked: root.store.readCurrent() }
                }
                Repeater {
                    model: root.notices
                    RowLayout {
                        id: notice
                        required property string modelData
                        Layout.fillWidth: true
                        spacing: PrSkin.small
                        PrGlyph { Layout.alignment: Qt.AlignTop; name: "info"; color: PrSkin.muted }
                        PrText { Layout.fillWidth: true; role: "meta"; color: PrSkin.muted; wrapMode: Text.Wrap; elide: Text.ElideNone; text: notice.modelData }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: PrSkin.small
                    spacing: 0
                    PrText { Layout.fillWidth: true; Layout.bottomMargin: PrSkin.small; text: Translation.tr("What to apply"); role: "label" }
                    Repeater {
                        model: root.preset ? root.preset.groups : []
                        ChangeGroup {
                            id: group
                            required property string modelData
                            Layout.fillWidth: true
                            label: root.groupLabel(group.modelData)
                            checked: root.chosen.indexOf(group.modelData) >= 0
                            rows: root.changes === null ? null : root.changes[group.modelData] ?? []
                            open: root.openGroup === group.modelData
                            onToggled: on => root.chosen = on ? root.chosen.concat([group.modelData]) : root.chosen.filter(g => g !== group.modelData)
                            onOpenToggled: root.openGroup = group.open ? "" : group.modelData
                        }
                    }
                    GroupCheck {
                        visible: root.preset !== null && root.preset.hasWallpaper && root.chosen.indexOf("wallpaper") >= 0
                        Layout.fillWidth: true
                        label: Translation.tr("Change the wallpaper picture too")
                        checked: root.withWallpaper
                        onToggled: value => root.wallpaperToggled(value)
                    }
                }
            }
        }
        Flow {
            visible: root.preset !== null
            Layout.fillWidth: true
            spacing: PrSkin.small
            PrButton { label: Translation.tr("Apply"); symbol: "check"; primary: true; enabled: root.idle && root.chosen.length > 0; onClicked: root.applyRequested(root.chosen) }
            PrButton { visible: root.store.canUndo; label: Translation.tr("Undo last apply"); symbol: "undo"; enabled: !root.store.busy; onClicked: root.undoRequested() }
            PrButton { label: Translation.tr("Quick edit"); symbol: "tune"; enabled: root.idle; onClicked: root.quickEditRequested() }
            PrButton {
                symbol: "keep"; toggled: root.preset !== null && root.preset.pinned; enabled: root.idle
                hint: toggled ? Translation.tr("Unpin") : Translation.tr("Pin first in the list")
                onClicked: root.store.setPinned(root.file, !root.preset.pinned)
            }
            PrButton { id: more; symbol: "more_vert"; hint: Translation.tr("More for this preset"); enabled: root.idle; onClicked: root.openMore() }
        }
    }

    function openMore(): void {
        const act = (text, iconName, action, danger) => ({ text: text, iconName: iconName, action: action, danger: danger === true });
        moreMenu.model = [
            act(Translation.tr("Update from current look"), "sync", root.updateRequested),
            act(Translation.tr("Edit saved groups"), "checklist", root.groupsRequested),
            act(Translation.tr("Rename"), "edit", root.renameRequested),
            act(Translation.tr("Duplicate"), "content_copy", root.duplicateRequested)
        ].concat(root.store.folders.length > 0 ? [act(Translation.tr("Move to a folder"), "drive_file_move", () => moveLater.restart())] : [], [
            act(Translation.tr("Export"), "download", root.exportRequested),
            act(Translation.tr("Move to trash"), "delete", root.deleteRequested, true)
        ]);
        moreMenu.open(more, Qt.point(0, more.height));
    }
    // The second menu opens once the first is gone.
    Timer { id: moveLater; interval: 0; onTriggered: root.openMove() }
    function openMove(): void {
        if (!root.preset) return;
        moveMenu.model = [""].concat(root.store.folders).filter(f => f !== root.preset.folder).map(f => ({
            text: f === "" ? Translation.tr("No folder") : f,
            iconName: f === "" ? "folder_off" : "folder",
            action: () => root.moveTo(f)
        }));
        moveMenu.open(more, Qt.point(0, more.height));
    }
    PrMenu { id: moreMenu }
    PrMenu { id: moveMenu }
}
