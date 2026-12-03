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
    assert.deepStrictEqual(d1.shapes, []);
    assert.deepStrictEqual(d1.texts, []);
    const d2 = B.parse("{not json");
    assert.deepStrictEqual(d2.strokes, []);
    const d3 = B.parse(JSON.stringify({ bg: "unknown", strokes: [{ tool: "pen", size: 4, points: [[1, 2]] }, { points: [] }] }));
    assert.strictEqual(d3.bg, "plain");
    assert.strictEqual(d3.strokes.length, 1);
});

group("serialize and round-trip strokes, shapes and texts", () => {
    let doc = B.emptyDoc();
    doc = B.setBackground(doc, "grid");
    doc = B.appendStroke(doc, { tool: "highlighter", color: "yellow", size: 8, points: [[0, 0, 0.5], [10.126, 20.555, 0.8]] });
    doc = B.appendShape(doc, { kind: "arrow", x1: 0, y1: 0, x2: 80, y2: 40, color: "blue", size: 4, rough: true, seed: 7 });
    doc = B.appendText(doc, { x: 20, y: 30, text: "Hello", color: "ink", size: 18 });
    const back = B.parse(B.serialize(doc));
    assert.strictEqual(back.bg, "grid");
    assert.strictEqual(back.strokes.length, 1);
    assert.strictEqual(back.shapes.length, 1);
    assert.strictEqual(back.shapes[0].kind, "arrow");
    assert.strictEqual(back.shapes[0].rough, true);
    assert.strictEqual(back.texts.length, 1);
    assert.strictEqual(back.texts[0].text, "Hello");
});

group("hitTest finds topmost stroke, shape and text", () => {
    let doc = B.emptyDoc();
    doc = B.appendStroke(doc, { tool: "pen", color: "ink", size: 4, points: [[0, 0], [100, 0]] });
    doc = B.appendStroke(doc, { tool: "pen", color: "red", size: 4, points: [[50, -50], [50, 50]] });
    doc = B.appendShape(doc, { kind: "rect", x1: 10, y1: 10, x2: 60, y2: 60, color: "blue", size: 4, rough: false, seed: 1 });
    doc = B.appendText(doc, { x: 100, y: 100, text: "Note", color: "ink", size: 18 });
    assert.strictEqual(B.hitTest(doc.strokes, 50, 0, 8), 1);
    assert.strictEqual(B.hitTestShape(doc.shapes, 30, 30, 8), 0);
    assert.strictEqual(B.hitTestText(doc.texts, 110, 95, 8), 0);
    assert.strictEqual(B.hitTestShape(doc.shapes, 300, 300, 8), -1);
});

group("lasso selection and translateSelection", () => {
    let doc = B.emptyDoc();
    doc = B.appendStroke(doc, { tool: "pen", color: "ink", size: 4, points: [[15, 15], [25, 25]] });
    doc = B.appendShape(doc, { kind: "rect", x1: 10, y1: 10, x2: 30, y2: 30, color: "blue", size: 4, rough: false, seed: 2 });
    doc = B.appendText(doc, { x: 20, y: 20, text: "Box", color: "ink", size: 18 });
    const poly = [[0, 0], [50, 0], [50, 50], [0, 50]];
    const sel = B.selectByLasso(doc, poly);
    assert.deepStrictEqual(sel, { strokes: [0], shapes: [0], texts: [0] });
    const moved = B.translateSelection(doc, sel, 10, -5);
    assert.deepStrictEqual(moved.strokes[0].points[0], [25, 10, 0.5]);
    assert.strictEqual(moved.shapes[0].x1, 20);
    assert.strictEqual(moved.texts[0].y, 15);
});

group("roughSegment is deterministic", () => {
    const a = B.roughSegment(0, 0, 100, 0, 42);
    const b = B.roughSegment(0, 0, 100, 0, 42);
    assert.deepStrictEqual(a, b);
    assert.ok(a.length >= 3);
});

group("undo/redo history", () => {
    let h = B.createHistory(B.emptyDoc(), 5);
    h = B.commit(h, B.appendShape(h.present, { kind: "ellipse", x1: 0, y1: 0, x2: 20, y2: 20, color: "ink", size: 4, rough: false, seed: 1 }));
    h = B.commit(h, B.removeShapeAt(h.present, 0));
    assert.strictEqual(h.present.shapes.length, 0);
    h = B.undo(h);
    assert.strictEqual(h.present.shapes.length, 1);
    h = B.redo(h);
    assert.strictEqual(h.present.shapes.length, 0);
});

group("palette and zoom clamping", () => {
    assert.strictEqual(B.swatchHex("ink", "#111111", "#222222"), "#111111"); // literal: test fixture
    assert.strictEqual(B.swatchHex("accent", "#111111", "#222222"), "#222222"); // literal: test fixture
    assert.strictEqual(B.swatchHex("red", "#111111", "#222222"), "#d9383a"); // literal: test fixture
    assert.strictEqual(B.clampZoom(0.05), 0.25);
    assert.strictEqual(B.clampZoom(10), 4.0);
});

group("diamond, filled, selectAll, duplicate and delete selection", () => {
    let doc = B.emptyDoc();
    doc = B.appendShape(doc, { kind: "diamond", x1: 0, y1: 0, x2: 40, y2: 40, color: "purple", size: 4, rough: false, filled: true, seed: 3 });
    assert.strictEqual(doc.shapes[0].kind, "diamond");
    assert.strictEqual(doc.shapes[0].filled, true);
    const all = B.selectAll(doc);
    assert.deepStrictEqual(all.shapes, [0]);
    const b = B.selectionBounds(doc, all);
    assert.ok(b && b.w > 40 && b.h > 40);
    const dup = B.duplicateSelection(doc, all, 20, 20);
    assert.strictEqual(dup.doc.shapes.length, 2);
    assert.strictEqual(dup.doc.shapes[1].x1, 20);
    const afterDel = B.deleteSelection(dup.doc, dup.sel);
    assert.strictEqual(afterDel.shapes.length, 1);
});

group("selectAt, selectInRect, shape label and updateSelectionStyle", () => {
    let doc = B.emptyDoc();
    doc = B.appendShape(doc, { kind: "rect", x1: 10, y1: 10, x2: 110, y2: 70, color: "ink", size: 4, rough: false, filled: false, seed: 1 });
    const hit = B.selectAt(doc, 60, 40, 10);
    assert.deepStrictEqual(hit.shapes, [0]);
    const box = B.selectInRect(doc, 0, 0, 50, 50);
    assert.deepStrictEqual(box.shapes, [0]);
    doc = B.setShapeLabel(doc, 0, "Server");
    assert.strictEqual(doc.shapes[0].label, "Server");
    doc = B.updateSelectionStyle(doc, hit, { color: "blue", filled: true });
    assert.strictEqual(doc.shapes[0].color, "blue");
    assert.strictEqual(doc.shapes[0].filled, true);
});

console.log(`board logic: ${groups} groups ok`);
