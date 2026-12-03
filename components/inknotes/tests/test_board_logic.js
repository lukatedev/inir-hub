const assert = require("assert");
const load = require("./load");
const B = load("../board/BoardLogic.js");

let groups = 0;
function group(name, fn) { fn(); groups++; }

group("parse empty and malformed", () => {
    const d1 = B.parse("");
    assert.strictEqual(d1.version, 1);
    assert.strictEqual(d1.bg, "plain");
    assert.deepStrictEqual(d1.strokes, []);
    const d2 = B.parse("{not json");
    assert.deepStrictEqual(d2.strokes, []);
    const d3 = B.parse(JSON.stringify({ bg: "unknown", strokes: [{ tool: "pen", size: 4, points: [[1, 2]] }, { points: [] }] }));
    assert.strictEqual(d3.bg, "plain");
    assert.strictEqual(d3.strokes.length, 1);
});

group("serialize and round-trip", () => {
    let doc = B.emptyDoc();
    doc = B.setBackground(doc, "grid");
    doc = B.appendStroke(doc, { tool: "highlighter", color: "yellow", size: 8, points: [[0, 0, 0.5], [10.126, 20.555, 0.8]] });
    const raw = B.serialize(doc);
    const back = B.parse(raw);
    assert.strictEqual(back.bg, "grid");
    assert.strictEqual(back.strokes.length, 1);
    assert.strictEqual(back.strokes[0].tool, "highlighter");
    assert.strictEqual(back.strokes[0].color, "yellow");
    assert.deepStrictEqual(back.strokes[0].points[1], [10.13, 20.56, 0.8]);
});

group("hitTest finds topmost stroke", () => {
    let doc = B.emptyDoc();
    doc = B.appendStroke(doc, { tool: "pen", color: "ink", size: 4, points: [[0, 0], [100, 0]] });
    doc = B.appendStroke(doc, { tool: "pen", color: "red", size: 4, points: [[50, -50], [50, 50]] });
    assert.strictEqual(B.hitTest(doc.strokes, 50, 0, 8), 1);
    assert.strictEqual(B.hitTest(doc.strokes, 10, 2, 8), 0);
    assert.strictEqual(B.hitTest(doc.strokes, 200, 200, 8), -1);
});

group("removeStrokeAt and undo/redo history", () => {
    let h = B.createHistory(B.emptyDoc(), 5);
    const d1 = B.appendStroke(h.present, { tool: "pen", color: "ink", size: 4, points: [[0, 0], [10, 10]] });
    h = B.commit(h, d1);
    const d2 = B.removeStrokeAt(h.present, 0);
    h = B.commit(h, d2);
    assert.strictEqual(h.present.strokes.length, 0);
    h = B.undo(h);
    assert.strictEqual(h.present.strokes.length, 1);
    h = B.undo(h);
    assert.strictEqual(h.present.strokes.length, 0);
    h = B.redo(h);
    assert.strictEqual(h.present.strokes.length, 1);
});

group("palette and zoom clamping", () => {
    assert.strictEqual(B.swatchHex("ink", "#111111", "#222222"), "#111111"); // literal: test fixture
    assert.strictEqual(B.swatchHex("accent", "#111111", "#222222"), "#222222"); // literal: test fixture
    assert.strictEqual(B.swatchHex("red", "#111111", "#222222"), "#d9383a"); // literal: test fixture
    assert.strictEqual(B.clampZoom(0.05), 0.25);
    assert.strictEqual(B.clampZoom(10), 4.0);
});

console.log(`board logic: ${groups} groups ok`);
