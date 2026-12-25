import QtQuick
import QtTest
import "../logic/PresetLogic.js" as Logic
import "../logic/StoreLogic.js" as Store
import "../logic/QuickCatalog.js" as Catalog
import "../logic/HistoryLogic.js" as History

TestCase {
    name: "PresetsLogicQml"

    function test_slug_and_expandPath() {
        compare(Logic.slug("My Cool Look!"), "my-cool-look");
        compare(Store.expandPath("~/Documents/a.look.json", "/home/user"), "/home/user/Documents/a.look.json");
        compare(Store.expandPath("../bad.json", "/home/user"), "");
    }

    // Qt's engine listed keys that were already deleted once a look had hundreds of settings.
    function test_changes_of_a_big_look() {
        const bar = {};
        for (let i = 0; i < 1500; i++) bar["setting" + i] = i;
        const now = { config: { material: { bar: bar } } };
        const same = JSON.parse(JSON.stringify(now));
        same.presetGroups = ["bar"];
        compare(Logic.changes(now, same, ["bar"], true).length, 0);
        delete same.config.material.bar.setting7;
        const rows = Logic.changes(now, same, ["bar"], true);
        compare(rows.length, 1);
        compare(rows[0].text, "material.bar.setting7");
    }

    function test_quick_catalog_builds_rows() {
        const preset = {
            version: 1,
            family: "iris",
            config: { appearance: { palette: { type: "scheme-tonal-spot" } } },
            presetGroups: ["theme"]
        };
        const flat = Logic.flatten(preset);
        const rows = Catalog.build(flat, ["theme"], "iris", [], () => "theme");
        verify(rows.curated.length + rows.more.length >= 1);
    }

    function test_history_parse_and_reason() {
        const raw = JSON.stringify([
            { n: 1, file: "snap1.json", time: "2026-12-01T10:00:00Z", reason: "import presets" }
        ]);
        const list = History.parseHistory(raw);
        compare(list.length, 1);
        compare(list[0].n, 1);
    }
}
