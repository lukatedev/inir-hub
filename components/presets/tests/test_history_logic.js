const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const file = path.join(__dirname, "../logic/HistoryLogic.js");
const mod = { exports: {} };
vm.compileFunction(fs.readFileSync(file, "utf8").replace(/^\.pragma library\r?\n/, ""), ["module"], { filename: file })(mod);
const H = mod.exports;

// The shape `inir look history --json` prints (iNiR 3.1.1), with made-up paths.
const sample = JSON.stringify([
    { n: 2, made: "2026-11-23T20:30:00-05:00", why: "before restoring 1", family: "iris", wallpaper: "/w/b.png", file: "/s/20261123-203000.look.json" },
    { n: 1, made: "2026-11-23T20:33:55-05:00", why: "before importing apply-1795484035390.look.json", family: "ii", wallpaper: "/w/a.png", file: "/s/20261123-203355.look.json" }
], null, 2);

const tests = {
    "parseHistory reads the list in n order and drops broken entries"() {
        const list = H.parseHistory(sample);
        assert.deepEqual(list.map(e => e.n), [1, 2]);
        assert.equal(list[0].family, "ii");
        assert.equal(list[0].wallpaper, "/w/a.png");
        const mixed = H.parseHistory(JSON.stringify([{ n: 1.5, file: "/a" }, { n: 0, file: "/b" }, { n: 3 }, null, { n: 4, file: "/c", why: 7 }]));
        assert.deepEqual(mixed, [{ n: 4, file: "/c", made: "", why: "", family: "", wallpaper: "" }]);
        assert.deepEqual(H.parseHistory("[]"), []);
        assert.equal(H.parseHistory("{}"), null);
        assert.equal(H.parseHistory("not json"), null);
        assert.equal(H.parseHistory(""), null);
    },
    "reason tells an apply by Presets from other imports and restores"() {
        assert.deepEqual(H.reason("before importing apply-1795484035390.look.json"), { kind: "apply", detail: "" });
        assert.deepEqual(H.reason("before importing Sunset.look.json"), { kind: "import", detail: "Sunset.look.json" });
        assert.deepEqual(H.reason("before importing apply-x.look.json"), { kind: "import", detail: "apply-x.look.json" });
        assert.deepEqual(H.reason("before restoring 3"), { kind: "restore", detail: "3" });
        assert.deepEqual(H.reason("something else"), { kind: "other", detail: "something else" });
    },
    "beforeImport finds the snapshot of the last apply by its file name"() {
        const list = H.parseHistory(sample);
        assert.equal(H.beforeImport(list, "apply-1795484035390.look.json"), 1);
        assert.equal(H.beforeImport(list, "apply-1.look.json"), -1);
        assert.equal(H.beforeImport(list, ""), -1);
    },
    "numberOf finds where a snapshot is now"() {
        const list = H.parseHistory(sample);
        assert.equal(H.numberOf(list, "/s/20261123-203000.look.json"), 2);
        assert.equal(H.numberOf(list, "/s/none.look.json"), -1);
    },
    "the history this machine prints parses (read-only check, skipped without inir)"() {
        const real = process.env.PRESETS_REAL_HISTORY;
        if (!real) return;
        const list = H.parseHistory(fs.readFileSync(real, "utf8"));
        assert.ok(Array.isArray(list));
        list.forEach(e => assert.ok(e.n > 0 && e.file !== ""));
    }
};

let failed = 0;
for (const [name, fn] of Object.entries(tests)) {
    try { fn(); console.log("ok - " + name); } catch (error) { failed += 1; console.error("not ok - " + name + "\n" + error.message); }
}
process.exit(failed ? 1 : 0);
