const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

function load(name) {
    const file = path.join(__dirname, "../logic/" + name);
    const mod = { exports: {} };
    vm.compileFunction(fs.readFileSync(file, "utf8").replace(/^\.pragma library\r?\n/, ""), ["module"], { filename: file })(mod);
    return mod.exports;
}
const Q = load("QuickCatalog.js");
const P = load("PresetLogic.js");
const hex = digits => "#" + digits;

const tests = {
    "every catalogue entry has a known section, kind and a path in a group"() {
        const sections = Q.SECTIONS.map(s => s.id);
        const kinds = ["switch", "range", "number", "choice", "colour", "font", "text"];
        const seen = new Set();
        assert.ok(Q.CATALOG.length >= 50);
        for (const e of Q.CATALOG) {
            assert.ok(sections.includes(e.section), e.path);
            assert.ok(kinds.includes(e.kind), e.path);
            assert.notEqual(P.groupOf(e.path), "", e.path);
            assert.ok(!seen.has(e.path), "twice: " + e.path);
            seen.add(e.path);
            if (e.kind === "range") assert.ok(e.min < e.max && e.step > 0, e.path);
            if (e.kind === "choice") {
                assert.ok(e.options.length >= 2, e.path);
                if (e.fallback !== undefined) assert.ok(e.options.some(o => o.value === e.fallback), e.path);
            }
            assert.ok(!/\./.test(e.label), "label looks like a path: " + e.path);
        }
    },
    "entryFor finds catalogue entries only"() {
        assert.equal(Q.entryFor("iris.dock.iconSize").label, "Icon size");
        assert.equal(Q.entryFor("iris.dock.nothing"), null);
        assert.equal(Q.entryFor("toString"), null);
    },
    "words turns camelCase keys into words"() {
        assert.equal(Q.words("iconSize"), "Icon size");
        assert.equal(Q.words("m3primary"), "M3 primary");
        assert.equal(Q.words("enableVSCode"), "Enable VS code");
        assert.equal(Q.words("leftAlignApps"), "Left align apps");
        assert.equal(Q.words("wght"), "Wght");
    },
    "labelFor makes a breadcrumb without the family and never a dotted path"() {
        assert.equal(Q.labelFor("iris.dock.iconSize"), "Dock › Icon size");
        assert.equal(Q.labelFor("material.bar.utilButtons.showMicToggle"), "Bar › Util buttons › Show mic toggle");
        assert.equal(Q.labelFor("appearance.customTheme.m3primary"), "Custom theme › M3 primary");
        assert.equal(Q.labelFor("background.widgets.clock.enable"), "Background › Widgets › Clock › Enable");
        assert.equal(Q.labelFor("lock.useHyprlock"), "Lock screen › Use hyprlock");
        assert.equal(Q.familyOf("waffles.bar.iconSize"), "Waffle");
        assert.equal(Q.familyOf("appearance.theme"), "");
    },
    "kindOf picks a control from the value"() {
        assert.equal(Q.kindOf("a.b", true), "switch");
        assert.equal(Q.kindOf("a.b", 3), "number");
        assert.equal(Q.kindOf("a.b", hex("0a0f0e")), "colour");
        assert.equal(Q.kindOf("a.b", hex("abc")), "colour");
        assert.equal(Q.kindOf("a.b", "#zz0000"), "text");
        assert.equal(Q.kindOf("x.mainFont", "Inter"), "font");
        assert.equal(Q.kindOf("x.titleFontFamily", "Inter"), "font");
        assert.equal(Q.kindOf("a.b", "plain"), "text");
        assert.equal(Q.kindOf("a.b", [1, 2]), "list");
        assert.equal(Q.kindOf("a.b", null), "list");
    },
    "accept checks values by kind"() {
        assert.deepEqual(Q.accept({ kind: "number" }, "12.5"), { ok: true, value: 12.5 });
        assert.equal(Q.accept({ kind: "number" }, "").ok, false);
        assert.equal(Q.accept({ kind: "range" }, "x").ok, false);
        assert.equal(Q.accept({ kind: "colour" }, hex("123456")).ok, true);
        assert.equal(Q.accept({ kind: "colour" }, "#12").ok, false);
        assert.equal(Q.accept({ kind: "colour", emptyOk: true }, "").ok, true);
        assert.equal(Q.accept({ kind: "colour" }, "").ok, false);
        assert.equal(Q.accept({ kind: "choice", options: [{ value: 1 }] }, 1).ok, true);
        assert.equal(Q.accept({ kind: "choice", options: [{ value: 1 }] }, "1").ok, false);
        assert.equal(Q.accept({ kind: "switch" }, false).ok, true);
        assert.equal(Q.accept({ kind: "list" }, []).ok, false);
    },
    "build splits curated, more and kept rows"() {
        const preset = {
            inirLook: 1, family: "iris", presetGroups: ["dock", "bar"], presetKeep: ["iris.dock.magnification"],
            config: { iris: { dock: { iconSize: 48, weird: true }, bar: { navItems: ["a", "b"] } }, material: { dock: { enable: false } } }
        };
        const b = Q.build(P.flatten(preset), preset.presetGroups, preset.family, P.keptPaths(preset), P.groupOf);
        const byText = {};
        b.curated.forEach(r => byText[r.text] = r);
        assert.equal(byText["iris.dock.iconSize"].value, 48);
        assert.equal(byText["iris.dock.iconSize"].held, true);
        // Not held: shown at its default for the preset's family and groups only.
        assert.equal(byText["iris.dock.enable"].held, false);
        assert.equal(byText["iris.dock.enable"].value, true);
        assert.equal(byText["material.dock.enable"].held, true);
        assert.equal(byText["material.dock.iconSize"], undefined);
        assert.equal(byText["iris.appearance.scheme"], undefined);
        // A kept setting is not offered again as a row.
        assert.equal(byText["iris.dock.magnification"], undefined);
        assert.deepEqual(b.more.map(r => [r.label, r.kind]), [["Bar › Nav items", "list"], ["Dock › Weird", "switch"]]);
        assert.equal(b.more[0].count, 2);
        assert.equal(Q.countOf(null), -1);
        assert.deepEqual(b.kept.map(r => r.label), ["Magnify on hover"]);
    },
    "arrange groups rows under headers, folds More settings and searches labels"() {
        const preset = { inirLook: 1, family: "iris", presetGroups: ["dock"], presetKeep: ["iris.dock.badges"], config: { iris: { dock: { iconSize: 48, weird: 1 } } } };
        const b = Q.build(P.flatten(preset), ["dock"], "iris", P.keptPaths(preset), P.groupOf);
        const labels = { dock: "Dock" };
        const closed = Q.arrange(b, "", false, labels);
        assert.equal(closed[0].type, "header");
        assert.equal(closed[0].title, "Dock");
        assert.ok(closed.some(i => i.type === "more" && i.count === 1 && !i.open));
        assert.ok(!closed.some(i => i.type === "row" && i.row.text === "iris.dock.weird"));
        assert.deepEqual(closed.filter(i => i.type === "kept").map(i => i.row.text), ["iris.dock.badges"]);
        const open = Q.arrange(b, "", true, labels);
        assert.ok(open.some(i => i.type === "row" && i.row.text === "iris.dock.weird"));
        const found = Q.arrange(b, "icon SIZE", false, labels);
        assert.deepEqual(found.filter(i => i.type === "row").map(i => i.row.text), ["iris.dock.iconSize"]);
        // Searching by path finds nothing: people search by the words they see.
        assert.equal(Q.arrange(b, "iris.dock", false, labels).filter(i => i.type === "row").length, 0);
        assert.deepEqual(Q.arrange(b, "weird", false, labels).filter(i => i.type === "row").map(i => i.row.text), ["iris.dock.weird"]);
    }
};

let failed = 0;
for (const [name, fn] of Object.entries(tests)) {
    try { fn(); console.log("ok - " + name); } catch (error) { failed += 1; console.error("not ok - " + name + "\n" + error.message); }
}
process.exit(failed ? 1 : 0);
