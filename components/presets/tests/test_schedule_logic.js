const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const logicPath = path.join(__dirname, "../logic/ScheduleLogic.js");
const logicModule = { exports: {} };
vm.compileFunction(fs.readFileSync(logicPath, "utf8").replace(/^\.pragma library\r?\n/, ""), ["module"], { filename: logicPath })(logicModule);
const { parseTime, slotAt } = logicModule.exports;

assert.equal(parseTime("7:05"), 425);
assert.equal(parseTime("23:59"), 1439);
for (const bad of ["24:00", "7", "7:5", "", "a:b"])
    assert.equal(parseTime(bad), -1);

assert.equal(slotAt(425, 420, 1200), "day");
assert.equal(slotAt(1200, 420, 1200), "night");
assert.equal(slotAt(10, 420, 1200), "night");
assert.equal(slotAt(10, 1200, 420), "day");
assert.equal(slotAt(600, 1200, 420), "night");
assert.equal(slotAt(10, 420, 420), "");
assert.equal(slotAt(10, -1, 420), "");
console.log("ok - schedule");
