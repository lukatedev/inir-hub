const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const logicPath = path.join(__dirname, "../logic/StoreLogic.js");
const source = fs.readFileSync(logicPath, "utf8");
const logicModule = { exports: {} };
vm.compileFunction(source.replace(/^\.pragma library\r?\n/, ""), ["module"], { filename: logicPath })(logicModule);
const L = logicModule.exports;

const tests = {
    "cleanFolder removes separators, leading dots and extra spaces"() {
        assert.equal(L.cleanFolder("  ../a/b\\c  "), "a b c");
        assert.equal(L.cleanFolder(".hidden"), "hidden");
        assert.equal(L.cleanFolder("x".repeat(80)).length, 60);
        assert.equal(L.cleanFolder("  /  "), "");
    },
    "validRoot wants an absolute path without .. or a trash folder"() {
        assert.equal(L.validRoot("/home/a/presets"), true);
        assert.equal(L.validRoot("presets"), false);
        assert.equal(L.validRoot("/a/../b"), false);
        assert.equal(L.validRoot("/a/.trash/b"), false);
        assert.equal(L.validRoot("/"), false);
    },
    "path helpers"() {
        assert.equal(L.stem("Work/dark-blue.look.json"), "dark-blue");
        assert.equal(L.folderOf("Work/x.look.json"), "Work");
        assert.equal(L.folderOf("x.look.json"), "");
        assert.equal(L.relOf("/r", "/r/Work/x.look.json"), "Work/x.look.json");
        assert.equal(L.relOf("/r", "/other/x.look.json"), null);
        assert.equal(L.fileFor("/r", "", "a"), "/r/a.look.json");
        assert.equal(L.fileFor("/r", "W", "a"), "/r/W/a.look.json");
        assert.equal(L.trashDest("/r", "5", "W/a.look.json"), "/r/.trash/5/W/a.look.json");
    },
    "parseListing keeps one-level folders and preset files"() {
        const out = L.parseListing("d\tWork\nd\tWork/deep\nd\tarch\nf\ta.look.json\nf\tWork/b.look.json\nf\tWork/deep/c.look.json\nf\tnotes.txt\n");
        assert.deepEqual(out.folders, ["arch", "Work"]);
        assert.deepEqual(out.files, ["a.look.json", "Work/b.look.json"]);
    },
    "familyLabel names the families and keeps unknown ones"() {
        assert.equal(L.familyLabel("ii"), "Material");
        assert.equal(L.familyLabel("iris"), "iRiS");
        assert.equal(L.familyLabel("waffle"), "Waffle");
        assert.equal(L.familyLabel("other"), "other");
        assert.equal(L.familyLabel("toString"), "toString");
    },
    "madeMs reads ISO stamps"() {
        assert.equal(L.madeMs("2099-01-01T00:00:00Z"), Date.UTC(2099, 0, 1));
        assert.ok(Number.isNaN(L.madeMs("nope")));
        assert.ok(Number.isNaN(L.madeMs(undefined)));
    },
    "takenNames counts every preset file of the folder, also the ones that could not be read"() {
        const presets = [
            { folder: "", name: "Blue Sky", file: "/r/blue-sky.look.json" },
            { folder: "W", name: "Night", file: "/r/W/night.look.json" }
        ];
        const files = ["blue-sky.look.json", "broken.look.json", "W/night.look.json", "W/bad.look.json"];
        assert.deepEqual(L.takenNames("/r", presets, files, "", ""), ["Blue Sky", "blue-sky", "broken"]);
        assert.deepEqual(L.takenNames("/r", presets, files, "W", "/r/W/night.look.json"), ["bad"]);
        assert.deepEqual(L.takenNames("/r", [], [], "W", ""), []);
    },
    "moveOutcome refuses a taken target and a move that did not happen"() {
        assert.equal(L.moveOutcome(true, -1, true), "exists");
        assert.equal(L.moveOutcome(false, 0, false), "ok");
        // mv -n answers 0 when it skips: the source still there means nothing moved.
        assert.equal(L.moveOutcome(false, 0, true), "failed");
        assert.equal(L.moveOutcome(false, 1, false), "failed");
    },
    "listState says what the empty list means, and a folder that could not be read"() {
        assert.equal(L.listState(false, false, 0, 0), "reading");
        assert.equal(L.listState(false, true, 0, 0), "failed");
        assert.equal(L.listState(true, true, 3, 0), "failed");
        assert.equal(L.listState(true, false, 0, 0), "empty");
        assert.equal(L.listState(true, false, 2, 0), "emptyFolder");
        assert.equal(L.listState(true, true, 2, 2), "list");
    },
    "scopeOf keeps one folder, or every folder, by name"() {
        const presets = [{ name: "b", folder: "W" }, { name: "A", folder: "" }, { name: "c", folder: "W" }];
        assert.deepEqual(L.scopeOf(presets, "").map(p => p.name), ["A", "b", "c"]);
        assert.deepEqual(L.scopeOf(presets, "W").map(p => p.name), ["b", "c"]);
        assert.deepEqual(L.scopeOf(presets, "X"), []);
        assert.deepEqual(presets.map(p => p.name), ["b", "A", "c"]);
    },
    "nextName goes round the names after the last one applied"() {
        assert.equal(L.nextName(["A", "b", "c"], "b"), "c");
        assert.equal(L.nextName(["A", "b", "c"], "C"), "A");
        assert.equal(L.nextName(["A", "b", "c"], "gone"), "A");
        assert.equal(L.nextName(["A", "b", "c"], ""), "A");
        assert.equal(L.nextName([], "A"), "");
    },
    "randomName never repeats the last one when there is another"() {
        assert.equal(L.randomName(["A", "b"], "a", 0), "b");
        assert.equal(L.randomName(["A", "b"], "a", 0.99), "b");
        assert.equal(L.randomName(["A", "b", "c"], "b", 0.5), "c");
        assert.equal(L.randomName(["A", "b", "c"], "b", 0), "A");
        assert.equal(L.randomName(["A"], "A", 0.3), "A");
        assert.equal(L.randomName([], "A", 0.3), "");
    },
    "expandPath reads ~ and wants an absolute path"() {
        assert.equal(L.expandPath(" ~/Downloads/a.look.json ", "/home/u"), "/home/u/Downloads/a.look.json");
        assert.equal(L.expandPath("~", "/home/u"), "/home/u");
        assert.equal(L.expandPath("/srv/presets///", "/home/u"), "/srv/presets");
        assert.equal(L.expandPath("presets", "/home/u"), "");
        assert.equal(L.expandPath("~other/x", "/home/u"), "");
        assert.equal(L.expandPath("", "/home/u"), "");
    },
    "isTrashStamp accepts only the epoch names Presets makes"() {
        assert.equal(L.isTrashStamp("1795732832474"), true);
        assert.equal(L.isTrashStamp("179573283247"), false);
        assert.equal(L.isTrashStamp("17957328324740"), false);
        assert.equal(L.isTrashStamp("notes"), false);
        assert.equal(L.isTrashStamp("1795732832474.bak"), false);
        assert.equal(L.isTrashStamp(""), false);
    },
    "parseTrash groups what each trash entry holds, newest first"() {
        const text = [
            "d\t1700000000000", "f\t1700000000000/a.look.json",
            "d\t1800000000000", "d\t1800000000000/Work", "f\t1800000000000/Work/b.look.json", "f\t1800000000000/Work/notes.txt",
            "d\tmine", "f\tmine/c.look.json", "d\t1900000000000/../x", ""
        ].join("\n");
        assert.deepEqual(L.parseTrash(text), [
            { stamp: "1800000000000", ms: 1800000000000, files: ["Work/b.look.json"], dirs: ["Work"] },
            { stamp: "1700000000000", ms: 1700000000000, files: ["a.look.json"], dirs: [] }
        ]);
        assert.deepEqual(L.parseTrash(""), []);
    },
    "firstLine skips blank lines"() {
        assert.equal(L.firstLine("\n  \nboom\nmore"), "boom");
        assert.equal(L.firstLine(""), "");
    },
    "pinned presets come first and the previous one wraps"() {
        const list = [{ name: "b", pinned: false }, { name: "a", pinned: false }, { name: "z", pinned: true }].sort(L.byPinned);
        assert.deepEqual(list.map(p => p.name), ["z", "a", "b"]);
        assert.equal(L.previousName(["a", "b", "c"], "a"), "c");
        assert.equal(L.previousName(["a", "b", "c"], "c"), "b");
    },
    "followRel follows a preset and its folder"() {
        assert.equal(L.followRel("a/x.look.json", "a", "b"), "b/x.look.json");
        assert.equal(L.followRel("a/x.look.json", "a/x.look.json", "y.look.json"), "y.look.json");
        assert.equal(L.followRel("ab/x.look.json", "a", "b"), "ab/x.look.json");
    },
    "pathOfUrl reads file addresses only"() {
        assert.equal(L.pathOfUrl("file:///a/b%20c.json"), "/a/b c.json");
        assert.equal(L.pathOfUrl("https://a/b"), "");
        assert.equal(L.pathOfUrl("file:///%zz"), "");
    }
};

let failed = 0;
for (const [name, fn] of Object.entries(tests)) {
    try { fn(); console.log("ok - " + name); } catch (error) { failed += 1; console.error("not ok - " + name + "\n" + error.message); }
}
process.exit(failed ? 1 : 0);
