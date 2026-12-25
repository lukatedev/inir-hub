const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const logicPath = path.join(__dirname, "../logic/PresetLogic.js");
const source = fs.readFileSync(logicPath, "utf8");
const logicModule = { exports: {} };
// Strip the QML directive and run the same library code in Node.
vm.compileFunction(source.replace(/^\.pragma library\r?\n/, ""), ["module"], { filename: logicPath })(logicModule);
const { GROUPS, filterLook, groupsPresent, summarize, mergeUpdate, overlay, flatten, setValue, removeValue, slug, uniqueName, parsePreset } = logicModule.exports;
const { keptPaths, bringBack, applyEdits, importLook } = logicModule.exports;

function makeLook(config, extra = {}) {
    return { inirLook: 1, made: "2099-01-01T00:00:00Z", config, ...extra };
}

const tests = {
    "filters only the requested config paths and copies nested values"() {
        const look = makeLook({
            appearance: { theme: "synthetic", typography: { mainFont: "Test Sans" }, ungrouped: true },
            material: { bar: { modulesLayout: ["test-clock"] }, dock: { height: 40 } },
            iris: { bar: { design: "test-island" }, pieces: { icons: { accent: false }, ungrouped: true } },
            waffles: { bar: { activationWatermark: false } },
            ungrouped: { setting: true }
        }, { family: "waffle", wallpaper: { path: "/test/wallpaper.png" } });
        const selected = ["icons", "bar", "typography"];
        const preset = filterLook(look, selected);

        assert.deepEqual(preset, makeLook({
            appearance: { typography: { mainFont: "Test Sans" } },
            material: { bar: { modulesLayout: ["test-clock"] } },
            iris: { bar: { design: "test-island" }, pieces: { icons: { accent: false } } },
            waffles: { bar: { activationWatermark: false } }
        }, { presetGroups: selected }));
        preset.config.material.bar.modulesLayout.push("test-tray");
        preset.presetGroups.push("theme");
        assert.deepEqual(look.config.material.bar.modulesLayout, ["test-clock"]);
        assert.deepEqual(selected, ["icons", "bar", "typography"]);
    },

    "finds groups with settings in their configured order"() {
        const look = makeLook({
            material: { bar: { workspaces: [] }, dock: {} },
            waffles: { notifications: { scaleOnHover: false } },
            appearance: { theme: null, typography: { fonts: {} } },
            iris: Object.create({ dock: { iconSize: 50 } })
        }, { presetGroups: ["typography", "dock"] });

        assert.deepEqual(GROUPS.map(group => group.id), [
            "family", "bar", "theme", "typography", "icons", "wallpaper", "dock", "surfaces", "panels"
        ]);
        assert.deepEqual(groupsPresent(look), ["bar", "theme", "panels"]);
        assert.deepEqual(groupsPresent(makeLook({})), []);
        assert.deepEqual(filterLook(look, ["icons"]), makeLook({}, { presetGroups: ["icons"] }));
        assert.deepEqual(filterLook(look, []), makeLook({}, { presetGroups: [] }));
    },

    "captures family and wallpaper independently"() {
        const look = makeLook({ background: { fillMode: "test-fill" } }, {
            family: "iris", wallpaper: { path: "/test/another-wallpaper.png" }
        });

        assert.deepEqual(filterLook(look, ["family"]), makeLook({}, { family: "iris", presetGroups: ["family"] }));
        assert.deepEqual(filterLook(look, ["wallpaper"]), makeLook({ background: { fillMode: "test-fill" } }, {
            wallpaper: { path: "/test/another-wallpaper.png" }, presetGroups: ["wallpaper"]
        }));
        assert.deepEqual(groupsPresent(makeLook({}, { wallpaper: { path: "/test/image.png" } })), ["wallpaper"]);
        assert.deepEqual(groupsPresent(makeLook({ background: { fillMode: "test-fill" } })), ["wallpaper"]);
        assert.deepEqual(groupsPresent(makeLook({}, { wallpaper: { path: "" } })), []);
    },

    "summarizes config leaves, family and wallpaper"() {
        const look = makeLook({
            lock: { loginScreen: false, loginStyle: null },
            material: { bar: { modulesLayout: ["one", "two"], workspaces: {} } }
        }, { family: "ii", wallpaper: { path: "/test/image.png" }, presetGroups: ["theme"] });

        assert.deepEqual(summarize(look), {
            family: "ii", groups: ["family", "bar", "wallpaper", "panels"], settings: 3, hasWallpaper: true
        });
        assert.deepEqual(summarize(makeLook({ background: { fillMode: "test-fill" } })), {
            family: null, groups: ["wallpaper"], settings: 1, hasWallpaper: false
        });
    },

    "recaptures whole groups and keeps settings from the other groups"() {
        const old = makeLook({
            appearance: { theme: "before", palette: { harmony: "before" }, typography: { mainFont: "Keep Sans" } },
            background: { fillMode: "before" },
            material: { dock: { height: 36 } }
        }, { family: "ii", wallpaper: { path: "/test/old.png" } });
        const current = makeLook({
            appearance: { theme: "after", typography: { mainFont: "Ignore Sans" } },
            material: { bar: { modulesLayout: ["test-clock"] }, dock: { height: 48 } }
        }, { made: "2099-01-02T00:00:00Z", family: "waffle" });
        const updated = mergeUpdate(old, current, ["bar", "theme", "wallpaper"]);

        assert.deepEqual(updated, makeLook({
            appearance: { theme: "after", typography: { mainFont: "Keep Sans" } },
            material: { bar: { modulesLayout: ["test-clock"] }, dock: { height: 36 } }
        }, {
            made: current.made, family: "ii", presetGroups: ["family", "bar", "theme", "typography", "wallpaper", "dock"]
        }));
        updated.config.material.bar.modulesLayout.pop();
        updated.config.material.dock.height = 99;
        assert.deepEqual(current.config.material.bar.modulesLayout, ["test-clock"]);
        assert.equal(old.config.material.dock.height, 36);
        assert.equal(old.wallpaper.path, "/test/old.png");
    },

    "preserves saved selections and updates special fields"() {
        const old = makeLook({}, {
            family: "ii", wallpaper: { path: "/test/keep.png" }, presetGroups: ["icons", "wallpaper"]
        });
        const current = makeLook({}, { family: "iris", wallpaper: { path: "/test/replace.png" } });

        assert.deepEqual(mergeUpdate(old, current, ["family"]), makeLook({}, {
            family: "iris", wallpaper: { path: "/test/keep.png" }, presetGroups: ["family", "icons", "wallpaper"]
        }));
        assert.deepEqual(mergeUpdate(old, current, ["wallpaper"]), makeLook({}, {
            family: "ii", wallpaper: { path: "/test/replace.png" }, presetGroups: ["family", "icons", "wallpaper"]
        }));
    },

    "parses look files and rejects invalid envelopes"() {
        const preset = makeLook({}, { presetGroups: ["bar"] });
        assert.deepEqual(parsePreset(JSON.stringify(preset)), preset);
        assert.deepEqual(parsePreset('{"inirLook":2,"config":{}}'), { inirLook: 2, config: {} });

        for (const invalid of [
            undefined, null, "", "{bad JSON", "null", "[]", "{}", '{"config":{}}', '{"inirLook":1}',
            '{"inirLook":"1","config":{}}', '{"inirLook":0,"config":{}}', '{"inirLook":1.5,"config":{}}',
            '{"inirLook":1,"config":null}', '{"inirLook":1,"config":[]}', '{"inirLook":1,"config":"test"}'
        ]) {
            assert.equal(parsePreset(invalid), null, String(invalid));
        }
    },

    "overlays only the preset groups onto the current look"() {
        const current = makeLook({
            appearance: { theme: "now", typography: { mainFont: "Now Sans" } },
            material: { bar: { height: 1 }, dock: { height: 40 } },
            iris: { bar: { design: "now-island" }, pieces: { icons: { accent: true } } },
            other: { keep: true }
        }, { family: "material", wallpaper: { path: "/now.png" }, presetName: "Old" });
        const preset = makeLook({
            appearance: { typography: { mainFont: "Preset Sans" } },
            material: { bar: { height: 9, list: ["a"] } }
        }, { presetGroups: ["bar", "typography", "icons", "family"], family: "waffle", wallpaper: { path: "/preset.png" } });
        const before = JSON.stringify([current, preset]);
        const result = overlay(current, preset);

        assert.equal(JSON.stringify([current, preset]), before);
        assert.equal("presetName" in result, false);
        assert.equal(result.made, current.made);
        assert.equal(result.family, "waffle");
        assert.deepEqual(result.wallpaper, { path: "/now.png" });
        assert.deepEqual(result.config.material, { bar: { height: 9, list: ["a"] }, dock: { height: 40 } });
        assert.deepEqual(result.config.appearance, { theme: "now", typography: { mainFont: "Preset Sans" } });
        assert.equal("bar" in result.config.iris, false);
        assert.deepEqual(result.config.iris.pieces, {});
        assert.deepEqual(result.config.other, { keep: true });
        result.config.material.bar.list.push("b");
        assert.deepEqual(preset.config.material.bar.list, ["a"]);

        const withWallpaper = overlay(current, { ...preset, presetGroups: ["wallpaper"], config: { background: { x: 1 } }, wallpaper: { path: "/preset.png" } });
        assert.deepEqual(withWallpaper.wallpaper, { path: "/preset.png" });
        assert.deepEqual(withWallpaper.config.background, { x: 1 });
        assert.equal(overlay(current, makeLook({})).family, "material");
    },

    "a sparse preset applies its groups whole: a setting it lacks goes back to the default"() {
        // inir look export writes only settings that differ from the defaults.
        const current = makeLook({ iris: { dock: { autoHide: false, iconSize: 34, position: "left" } } });
        const preset = makeLook({ iris: { dock: { iconSize: 40 } } }, { presetGroups: ["dock"] });
        assert.deepEqual(overlay(current, preset).config.iris.dock, { iconSize: 40 });
    },

    "a setting in presetKeep keeps the current value, or stays absent"() {
        const current = makeLook({ iris: { dock: { autoHide: false, iconSize: 34, position: "left" } }, material: { dock: { height: 40 } } });
        const preset = makeLook({ iris: { dock: { iconSize: 40, reorder: true } }, material: { dock: { height: 50 } } }, {
            presetGroups: ["dock"], presetKeep: ["iris.dock.position", "iris.dock.reorder", "material.dock.missing.deep"]
        });
        const before = JSON.stringify([current, preset]);
        const result = overlay(current, preset);
        assert.equal(JSON.stringify([current, preset]), before);
        assert.deepEqual(result.config.iris.dock, { iconSize: 40, position: "left" });
        assert.deepEqual(result.config.material.dock, { height: 50 });
        assert.equal("presetKeep" in result, false);
        assert.deepEqual(keptPaths(makeLook({}, { presetKeep: "iris" })), []);
        assert.deepEqual(keptPaths(makeLook({}, { presetKeep: ["a.b", 3, "", "a.b"] })), ["a.b"]);
    },

    "quick edit remove records the path and a set value takes it back"() {
        const preset = makeLook({ iris: { dock: { iconSize: 40, position: "left" } } }, { presetGroups: ["dock"], presetName: "Test" });
        const removed = removeValue(preset, ["iris", "dock", "position"]);
        assert.deepEqual(removed.config.iris.dock, { iconSize: 40 });
        assert.deepEqual(removed.presetKeep, ["iris.dock.position"]);
        assert.equal("presetKeep" in preset, false);
        assert.deepEqual(removeValue(removed, ["iris", "dock", "position"]), removed);
        assert.deepEqual(setValue(removed, ["iris", "dock", "position"], "left"), preset);
        const current = makeLook({ iris: { dock: { position: "bottom", iconSize: 20 } } });
        assert.deepEqual(overlay(current, removed).config.iris.dock, { iconSize: 40, position: "bottom" });

        // Edit saved groups and Update from current look keep the list for the groups that stay.
        const two = removeValue(makeLook({ iris: { dock: { a: 1, b: 2 } }, appearance: { typography: { mainFont: "X", size: 3 } } },
            { presetGroups: ["dock", "typography"] }), ["appearance", "typography", "size"]);
        assert.deepEqual(filterLook(two, ["typography"]).presetKeep, ["appearance.typography.size"]);
        assert.equal("presetKeep" in filterLook(two, ["dock"]), false);
        const recaptured = mergeUpdate(two, makeLook({ appearance: { typography: { mainFont: "Y", size: 9 } } }), ["typography"]);
        assert.deepEqual(recaptured.config.appearance.typography, { mainFont: "Y" });
        assert.deepEqual(recaptured.presetKeep, ["appearance.typography.size"]);
    },

    "flattens settings by group order and edits copies"() {
        const preset = makeLook({
            zeta: { flag: true },
            material: { dock: { height: 40, label: "x" }, bar: { modulesLayout: ["a"], extra: null } },
            appearance: { typography: { mainFont: "Test Sans" } },
            empty: {}
        }, { presetGroups: ["bar"], presetName: "Test" });
        const rows = flatten(preset);

        assert.deepEqual(rows.map(r => [r.text, r.group, r.kind]), [
            ["material.bar.extra", "bar", "json"], ["material.bar.modulesLayout", "bar", "json"],
            ["appearance.typography.mainFont", "typography", "string"],
            ["material.dock.height", "dock", "number"], ["material.dock.label", "dock", "string"],
            ["zeta.flag", "", "bool"]
        ]);
        assert.deepEqual(rows[0].path, ["material", "bar", "extra"]);
        assert.equal(rows[1].shown, '["a"]');
        assert.equal(rows[3].value, 40);
        assert.deepEqual(flatten(makeLook({})), []);

        const before = JSON.stringify(preset);
        const set = setValue(preset, ["material", "dock", "height"], 50);
        assert.equal(JSON.stringify(preset), before);
        assert.equal(set.config.material.dock.height, 50);
        assert.equal(set.presetName, "Test");
        assert.deepEqual(setValue(preset, ["new", "deep"], 1).config.new, { deep: 1 });

        const removed = removeValue(removeValue(preset, ["zeta", "flag"]), ["appearance", "typography", "mainFont"]);
        assert.equal(JSON.stringify(preset), before);
        assert.equal("zeta" in removed.config, false);
        assert.equal("appearance" in removed.config, false);
        assert.equal(removed.config.material.dock.height, 40);
        assert.deepEqual(removeValue(preset, ["material", "missing", "x"]), preset);
        assert.deepEqual(removeValue(makeLook({ a: { b: { c: 1 } } }), ["a", "b", "c"]).config, {});
    },

    "overlay applies only the chosen groups of the preset"() {
        const current = makeLook({ material: { bar: { height: 30 }, dock: { height: 50 } } }, { wallpaper: { path: "/now.png" } });
        const preset = makeLook({ material: { bar: { height: 44 }, dock: { height: 70 } } }, { presetGroups: ["bar", "dock", "wallpaper"], wallpaper: { path: "/p.png" } });
        const some = overlay(current, preset, ["dock"]);
        assert.equal(some.config.material.bar.height, 30);
        assert.equal(some.config.material.dock.height, 70);
        assert.equal(some.wallpaper.path, "/now.png");
        // A group the preset does not hold is not applied even when asked for.
        const asked = overlay(current, makeLook({}, { presetGroups: ["bar"] }), ["dock", "bar"]);
        assert.equal(asked.config.material.dock.height, 50);
        assert.equal(asked.config.material.bar, undefined);
        assert.deepEqual(overlay(current, preset, undefined), overlay(current, preset));
        assert.equal(overlay(current, preset, []).config.material.dock.height, 50);
    },

    "bringBack takes a kept setting from the current look, or drops it from the kept list"() {
        const preset = makeLook({ material: { bar: { height: 44 } } }, { presetKeep: ["material.dock.height", "material.bar.bottom"] });
        const current = makeLook({ material: { dock: { height: 61 } } });
        const back = bringBack(preset, ["material", "dock", "height"], current);
        assert.equal(back.config.material.dock.height, 61);
        assert.deepEqual(back.presetKeep, ["material.bar.bottom"]);
        const gone = bringBack(back, ["material", "bar", "bottom"], current);
        assert.equal(gone.presetKeep, undefined);
        assert.equal(gone.config.material.bar.bottom, undefined);
        assert.deepEqual(preset.presetKeep, ["material.dock.height", "material.bar.bottom"]);
    },

    "applyEdits sets, removes and brings back settings"() {
        const preset = makeLook({ material: { bar: { height: 44, bottom: true } } }, { presetKeep: ["material.dock.height"] });
        const current = makeLook({ material: { dock: { height: 61 } } });
        const out = applyEdits(preset, {
            "material.bar.height": { path: ["material", "bar", "height"], value: 50 },
            "material.bar.bottom": { path: ["material", "bar", "bottom"], removed: true },
            "material.dock.height": { path: ["material", "dock", "height"], back: true }
        }, current);
        assert.deepEqual(out.config.material, { bar: { height: 50 }, dock: { height: 61 } });
        assert.deepEqual(out.presetKeep, ["material.bar.bottom"]);
        assert.deepEqual(applyEdits(preset, {}, null), preset);
        assert.equal(preset.config.material.bar.height, 44);
    },

    "importLook makes a preset of a look file and refuses anything else"() {
        const look = makeLook({ material: { dock: { height: 70 } }, other: { x: 1 } }, { name: "Shared" });
        const preset = importLook(JSON.stringify(look), "file-stem");
        assert.deepEqual(preset.presetGroups, ["dock"]);
        assert.equal(preset.presetName, "Shared");
        assert.equal(preset.config.other, undefined);
        assert.equal(importLook(JSON.stringify(makeLook({ material: { dock: { height: 1 } } })), " stem ").presetName, "stem");
        const own = makeLook({ material: { dock: { height: 1 }, bar: { height: 2 } } }, { presetName: "Mine", presetGroups: ["bar", "nope"] });
        assert.deepEqual(importLook(JSON.stringify(own), "x").presetGroups, ["bar"]);
        assert.equal(importLook(JSON.stringify(own), "x").config.material.dock, undefined);
        assert.equal(importLook(JSON.stringify(makeLook({ unknown: { a: 1 } })), "x"), null);
        assert.equal(importLook("{\"inirLook\": 0, \"config\": {}}", "x"), null);
        assert.equal(importLook("not json", "x"), null);
        assert.equal(importLook(JSON.stringify({ config: {} }), "x"), null);
    },

    "makes filename slugs and resolves name collisions"() {
        assert.equal(slug("  Café / Blue___Night!  "), "cafe-blue-night");
        assert.equal(slug("../"), "preset");
        assert.equal(uniqueName("  Blue Sky  ", []), "Blue Sky");
        assert.equal(uniqueName("Blue Sky", ["blue-sky", " BLUE SKY (2) "]), "Blue Sky (3)");
        assert.equal(uniqueName("  ", ["Preset"]), "Preset (2)");
    }
};

const X = logicModule.exports;
Object.assign(tests, {
    "changes is empty when the preset is what is on"() {
        const look = makeLook({ iris: { bar: { position: "top" } } }, { family: "iris", wallpaper: { path: "/w.png" } });
        const preset = filterLook(look, ["family", "bar", "wallpaper"]);
        assert.equal(X.changes(look, preset, preset.presetGroups, true).length, 0);
    },
    "changes lists what is set, unset and different, by group"() {
        const now = makeLook({ iris: { bar: { position: "top", height: 40 } } }, { family: "ii", wallpaper: { path: "/a.png" } });
        const preset = { ...makeLook({ iris: { bar: { position: "left", glass: true } } }, { family: "iris", wallpaper: { path: "/b.png" } }), presetGroups: ["family", "bar", "wallpaper"] };
        const rows = X.changes(now, preset, preset.presetGroups, true);
        const by = text => rows.find(r => r.text === text);
        assert.deepEqual([by("iris.bar.position").from, by("iris.bar.position").to], ["top", "left"]);
        assert.equal(by("iris.bar.glass").from, undefined);
        assert.equal(by("iris.bar.height").to, undefined);
        assert.equal(by("family").to, "iris");
        assert.deepEqual(X.countByGroup(rows), { family: 1, wallpaper: 1, bar: 3 });
        assert.equal(X.changes(now, preset, preset.presetGroups, false).some(r => r.text === "wallpaper"), false);
    },
    "the swatch and pin travel with an update but not to the desktop"() {
        const look = makeLook({ iris: { bar: { height: 1 } } }, { family: "iris" });
        const swatch = { back: "#000000", surface: "#111111", text: "#ffffff", accent: "#ff0000", second: "#00ff00", third: "#0000ff" }; // literal: sample colours for the test
        const preset = { ...filterLook(look, ["bar"]), presetSwatch: swatch, presetPinned: true };
        const updated = mergeUpdate(preset, look, ["bar"], []);
        assert.deepEqual(updated.presetSwatch, swatch);
        assert.equal(updated.presetPinned, true);
        const sent = overlay(look, preset, ["bar"]);
        assert.equal("presetSwatch" in sent || "presetPinned" in sent, false);
    },
    "a swatch needs six colours"() {
        const palette = { m3background: "#000000", m3surfaceContainer: "#111111", m3onSurface: "#ffffff", m3primary: "#ff0000", m3secondary: "#00ff00", m3tertiary: "#0000ff" }; // literal: sample colours for the test
        assert.equal(X.swatchFrom(palette).accent, "#ff0000"); // literal: sample colours for the test
        assert.equal(X.swatchFrom({ ...palette, m3primary: "red" }), null);
        assert.equal(X.swatchFrom(null), null);
        assert.equal(X.savedSwatch({ presetSwatch: { back: "#000000" } }), null); // literal: sample colours for the test
    },
    "edges follows each family"() {
        assert.deepEqual(X.edges(makeLook({}, { family: "iris" })), { bar: "top", dock: "bottom" });
        assert.deepEqual(X.edges(makeLook({ iris: { bar: { position: "left" }, dock: { enable: false } } }, { family: "iris" })), { bar: "left", dock: "" });
        assert.deepEqual(X.edges(makeLook({ material: { bar: { vertical: true, bottom: true }, dock: { enable: true } } }, { family: "ii" })), { bar: "right", dock: "bottom" });
        assert.deepEqual(X.edges(makeLook({}, { family: "waffle" })), { bar: "bottom", dock: "" });
        assert.deepEqual(X.edges({}), { bar: "top", dock: "" });
    },
    "shareable drops everything that names home"() {
        const preset = { ...makeLook({ iris: { bar: { height: 3 }, lock: { image: "/home/a/me.png" } }, background: { list: ["file:///home/a/x"] } }, { wallpaper: { path: "/home/a/w.png" } }), presetGroups: ["bar"], presetPinned: true };
        const out = X.shareable(preset, "/home/a");
        assert.equal(JSON.stringify(out.preset).includes("/home/a"), false);
        assert.equal(out.preset.config.iris.bar.height, 3);
        assert.deepEqual(out.left.sort(), ["background.list", "iris.lock.image", "wallpaper"]);
        assert.equal(preset.wallpaper.path, "/home/a/w.png");
    },
    "fontsOf lists each family once"() {
        assert.deepEqual(X.fontsOf(makeLook({ appearance: { typography: { mainFont: "Inter", titleFont: "Inter", scale: 1 } } })), ["Inter"]);
        assert.deepEqual(X.fontsOf({}), []);
    }
});

for (const [name, test] of Object.entries(tests)) {
    test();
    console.log(`PASS ${name}`);
}
console.log(`${Object.keys(tests).length} tests passed`);
