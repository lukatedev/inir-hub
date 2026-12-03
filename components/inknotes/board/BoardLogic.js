.pragma library

// Whiteboard (.board.json) data model: strokes, shapes (clean or rough), text boxes, lasso selection/move,
// undo/redo, hit-testing for whole-item erasing, and tool options. Pure functions only.

var FORMAT_VERSION = 1;

var BACKGROUNDS = ["plain", "grid", "dots", "lines"];
var TOOLS = ["pen", "highlighter", "eraser", "lasso", "rect", "diamond", "ellipse", "line", "arrow", "text"];
var SHAPE_TOOLS = ["rect", "diamond", "ellipse", "line", "arrow"];
var SIZES = [3, 6, 12, 20];

// Fixed ink palette: "ink" and "accent" resolve from the active family's skin; the 8 swatches are user-chosen inks.
var PALETTE = [
    { id: "ink", hex: "" },
    { id: "accent", hex: "" },
    { id: "charcoal", hex: "#1f2328" }, // literal: charcoal ink swatch
    { id: "red", hex: "#d9383a" }, // literal: red ink swatch
    { id: "orange", hex: "#e07a24" }, // literal: orange ink swatch
    { id: "yellow", hex: "#d4a72c" }, // literal: yellow ink swatch
    { id: "green", hex: "#2f9e44" }, // literal: green ink swatch
    { id: "blue", hex: "#228be6" }, // literal: blue ink swatch
    { id: "purple", hex: "#7950f2" }, // literal: purple ink swatch
    { id: "pink", hex: "#d6336c" } // literal: pink ink swatch
];

function emptyDoc() {
    return { version: FORMAT_VERSION, bg: "plain", strokes: [], shapes: [], texts: [] };
}

function validBg(bg) { return BACKGROUNDS.indexOf(bg) >= 0 ? bg : "plain"; }
function isShapeTool(tool) { return SHAPE_TOOLS.indexOf(tool) >= 0; }
function round2(n) { return Math.round(n * 100) / 100; }

function clonePoints(pts) {
    var out = [];
    if (!Array.isArray(pts)) return out;
    for (var i = 0; i < pts.length; i++) {
        var p = pts[i];
        if (!Array.isArray(p) || p.length < 2) continue;
        var x = Number(p[0]), y = Number(p[1]);
        if (!isFinite(x) || !isFinite(y)) continue;
        var pr = p.length >= 3 && isFinite(Number(p[2])) ? Number(p[2]) : 0.5;
        out.push([round2(x), round2(y), Math.round(pr * 1000) / 1000]);
    }
    return out;
}

function cleanStroke(s) {
    if (!s || typeof s !== "object") return null;
    var pts = clonePoints(s.points);
    if (pts.length === 0) return null;
    var tool = s.tool === "highlighter" ? "highlighter" : "pen";
    var size = Math.max(1, Math.min(80, Number(s.size) || 6));
    var color = typeof s.color === "string" && s.color !== "" ? s.color : "ink";
    return { tool: tool, color: color, size: size, points: pts };
}

function cleanShape(sh) {
    if (!sh || typeof sh !== "object" || !isShapeTool(sh.kind)) return null;
    var x1 = Number(sh.x1), y1 = Number(sh.y1), x2 = Number(sh.x2), y2 = Number(sh.y2);
    if (!isFinite(x1) || !isFinite(y1) || !isFinite(x2) || !isFinite(y2)) return null;
    var size = Math.max(1, Math.min(80, Number(sh.size) || 4));
    var color = typeof sh.color === "string" && sh.color !== "" ? sh.color : "ink";
    var seed = Math.abs(Math.floor(Number(sh.seed) || 1)) % 100000;
    var label = typeof sh.label === "string" ? sh.label.trim() : "";
    return { kind: sh.kind, x1: round2(x1), y1: round2(y1), x2: round2(x2), y2: round2(y2), color: color, size: size, rough: !!sh.rough, filled: !!sh.filled, seed: seed, label: label };
}

function cleanText(t) {
    if (!t || typeof t !== "object") return null;
    var txt = String(t.text || "").trim();
    if (txt === "") return null;
    var x = Number(t.x), y = Number(t.y);
    if (!isFinite(x) || !isFinite(y)) return null;
    var size = Math.max(10, Math.min(72, Number(t.size) || 18));
    var color = typeof t.color === "string" && t.color !== "" ? t.color : "ink";
    return { x: round2(x), y: round2(y), text: txt, color: color, size: size };
}

function parse(text) {
    var raw = String(text || "").trim();
    if (raw === "") return emptyDoc();
    try {
        var data = JSON.parse(raw);
        if (!data || typeof data !== "object") return emptyDoc();
        var strokes = [], shapes = [], texts = [];
        if (Array.isArray(data.strokes)) data.strokes.forEach(function (s) { var c = cleanStroke(s); if (c) strokes.push(c); });
        if (Array.isArray(data.shapes)) data.shapes.forEach(function (sh) { var c = cleanShape(sh); if (c) shapes.push(c); });
        if (Array.isArray(data.texts)) data.texts.forEach(function (t) { var c = cleanText(t); if (c) texts.push(c); });
        return { version: FORMAT_VERSION, bg: validBg(data.bg), strokes: strokes, shapes: shapes, texts: texts };
    } catch (e) {
        return emptyDoc();
    }
}

function serialize(doc) {
    var d = doc || emptyDoc();
    return JSON.stringify({
        version: FORMAT_VERSION,
        bg: validBg(d.bg),
        strokes: Array.isArray(d.strokes) ? d.strokes : [],
        shapes: Array.isArray(d.shapes) ? d.shapes : [],
        texts: Array.isArray(d.texts) ? d.texts : []
    }) + "\n";
}

function swatchHex(colorId, inkColor, accentColor) {
    if (!colorId || colorId === "ink") return inkColor;
    if (colorId === "accent") return accentColor;
    for (var i = 0; i < PALETTE.length; i++) {
        if (PALETTE[i].id === colorId && PALETTE[i].hex !== "") return PALETTE[i].hex;
    }
    if (/^#[0-9a-f]{6}$/i.test(colorId)) return colorId;
    return inkColor;
}

function strokeOptions(stroke) {
    var isHi = stroke.tool === "highlighter";
    return {
        size: isHi ? stroke.size * 2.4 : stroke.size,
        thinning: isHi ? 0.05 : 0.45,
        smoothing: 0.5,
        streamline: 0.5,
        simulatePressure: !stroke.stylus,
        last: true
    };
}

function distSqSegment(px, py, ax, ay, bx, by) {
    var dx = bx - ax, dy = by - ay;
    var lenSq = dx * dx + dy * dy;
    if (lenSq === 0) return (px - ax) * (px - ax) + (py - ay) * (py - ay);
    var t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / lenSq));
    var cx = ax + t * dx, cy = ay + t * dy;
    return (px - cx) * (px - cx) + (py - cy) * (py - cy);
}

function hitTest(strokes, x, y, radius) {
    if (!Array.isArray(strokes)) return -1;
    var base = Math.max(4, Number(radius) || 12);
    for (var i = strokes.length - 1; i >= 0; i--) {
        var s = strokes[i], pts = s.points;
        if (!pts || pts.length === 0) continue;
        var r = base + (s.tool === "highlighter" ? s.size * 1.2 : s.size * 0.5);
        var rSq = r * r;
        if (pts.length === 1) {
            if ((x - pts[0][0]) * (x - pts[0][0]) + (y - pts[0][1]) * (y - pts[0][1]) <= rSq) return i;
            continue;
        }
        for (var j = 1; j < pts.length; j++) {
            if (distSqSegment(x, y, pts[j - 1][0], pts[j - 1][1], pts[j][0], pts[j][1]) <= rSq) return i;
        }
    }
    return -1;
}

function hitTestShape(shapes, x, y, radius) {
    if (!Array.isArray(shapes)) return -1;
    var base = Math.max(6, Number(radius) || 12);
    for (var i = shapes.length - 1; i >= 0; i--) {
        var sh = shapes[i];
        var r = base + sh.size * 0.5;
        var minX = Math.min(sh.x1, sh.x2), maxX = Math.max(sh.x1, sh.x2);
        var minY = Math.min(sh.y1, sh.y2), maxY = Math.max(sh.y1, sh.y2);
        if (sh.kind === "line" || sh.kind === "arrow") {
            if (distSqSegment(x, y, sh.x1, sh.y1, sh.x2, sh.y2) <= r * r) return i;
        } else {
            if (x >= minX - r && x <= maxX + r && y >= minY - r && y <= maxY + r) return i;
        }
    }
    return -1;
}

function hitTestText(texts, x, y, radius) {
    if (!Array.isArray(texts)) return -1;
    var pad = Math.max(6, Number(radius) || 10);
    for (var i = texts.length - 1; i >= 0; i--) {
        var t = texts[i];
        var w = Math.max(40, t.text.length * t.size * 0.6);
        var h = t.size * 1.4;
        if (x >= t.x - pad && x <= t.x + w + pad && y >= t.y - h - pad && y <= t.y + pad) return i;
    }
    return -1;
}

// Deterministic hand-drawn jitter for a line segment (returns [[x, y], ...]).
function roughSegment(x1, y1, x2, y2, seed) {
    var dx = x2 - x1, dy = y2 - y1;
    var len = Math.sqrt(dx * dx + dy * dy);
    var steps = Math.max(2, Math.min(12, Math.ceil(len / 32)));
    var amp = Math.min(3.5, Math.max(0.8, len * 0.012));
    var s = (Number(seed) || 1) + 13;
    function rand() { s = (s * 16807) % 2147483647; return (s / 2147483647) * 2 - 1; }
    var pts = [[x1, y1]];
    for (var i = 1; i < steps; i++) {
        var f = i / steps;
        pts.push([round2(x1 + dx * f + rand() * amp), round2(y1 + dy * f + rand() * amp)]);
    }
    pts.push([x2, y2]);
    return pts;
}

// Ray-casting point-in-polygon for lasso selection.
function pointInPolygon(x, y, poly) {
    if (!Array.isArray(poly) || poly.length < 3) return false;
    var inside = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
        var xi = poly[i][0], yi = poly[i][1];
        var xj = poly[j][0], yj = poly[j][1];
        var hit = ((yi > y) !== (yj > y)) && (x < (xj - xi) * (y - yi) / ((yj - yi) || 1e-9) + xi);
        if (hit) inside = !inside;
    }
    return inside;
}

function selectByLasso(doc, poly) {
    var sel = { strokes: [], shapes: [], texts: [] };
    if (!doc || !Array.isArray(poly) || poly.length < 3) return sel;
    for (var i = 0; i < doc.strokes.length; i++) {
        var pts = doc.strokes[i].points;
        for (var j = 0; j < pts.length; j++) {
            if (pointInPolygon(pts[j][0], pts[j][1], poly)) { sel.strokes.push(i); break; }
        }
    }
    for (var k = 0; k < doc.shapes.length; k++) {
        var sh = doc.shapes[k];
        if (pointInPolygon((sh.x1 + sh.x2) / 2, (sh.y1 + sh.y2) / 2, poly)) sel.shapes.push(k);
    }
    for (var m = 0; m < doc.texts.length; m++) {
        var t = doc.texts[m];
        if (pointInPolygon(t.x, t.y, poly)) sel.texts.push(m);
    }
    return sel;
}

function hasSelection(sel) {
    return !!sel && (sel.strokes.length > 0 || sel.shapes.length > 0 || sel.texts.length > 0);
}

function translateSelection(doc, sel, dx, dy) {
    if (!hasSelection(sel) || (dx === 0 && dy === 0)) return doc;
    var strokes = doc.strokes.map(function (s, idx) {
        if (sel.strokes.indexOf(idx) < 0) return s;
        return {
            tool: s.tool, color: s.color, size: s.size,
            points: s.points.map(function (p) { return [round2(p[0] + dx), round2(p[1] + dy), p[2]]; })
        };
    });
    var shapes = doc.shapes.map(function (sh, idx) {
        if (sel.shapes.indexOf(idx) < 0) return sh;
        return {
            kind: sh.kind, x1: round2(sh.x1 + dx), y1: round2(sh.y1 + dy),
            x2: round2(sh.x2 + dx), y2: round2(sh.y2 + dy),
            color: sh.color, size: sh.size, rough: sh.rough, filled: !!sh.filled, seed: sh.seed, label: sh.label || ""
        };
    });
    var texts = doc.texts.map(function (t, idx) {
        if (sel.texts.indexOf(idx) < 0) return t;
        return { x: round2(t.x + dx), y: round2(t.y + dy), text: t.text, color: t.color, size: t.size };
    });
    return { version: FORMAT_VERSION, bg: validBg(doc.bg), strokes: strokes, shapes: shapes, texts: texts };
}

function selectAll(doc) {
    return {
        strokes: doc.strokes.map(function (_, i) { return i; }),
        shapes: doc.shapes.map(function (_, i) { return i; }),
        texts: doc.texts.map(function (_, i) { return i; })
    };
}

function deleteSelection(doc, sel) {
    if (!hasSelection(sel)) return doc;
    return withDoc(doc, {
        strokes: doc.strokes.filter(function (_, i) { return sel.strokes.indexOf(i) < 0; }),
        shapes: doc.shapes.filter(function (_, i) { return sel.shapes.indexOf(i) < 0; }),
        texts: doc.texts.filter(function (_, i) { return sel.texts.indexOf(i) < 0; })
    });
}

function duplicateSelection(doc, sel, dx, dy) {
    if (!hasSelection(sel)) return { doc: doc, sel: sel };
    var ox = Number(dx) || 24, oy = Number(dy) || 24;
    var nextStrokes = doc.strokes.slice(), nextShapes = doc.shapes.slice(), nextTexts = doc.texts.slice();
    var newSel = { strokes: [], shapes: [], texts: [] };
    sel.strokes.forEach(function (i) {
        var s = doc.strokes[i];
        if (!s) return;
        newSel.strokes.push(nextStrokes.length);
        nextStrokes.push({ tool: s.tool, color: s.color, size: s.size, points: s.points.map(function (p) { return [round2(p[0] + ox), round2(p[1] + oy), p[2]]; }) });
    });
    sel.shapes.forEach(function (i) {
        var sh = doc.shapes[i];
        if (!sh) return;
        newSel.shapes.push(nextShapes.length);
        nextShapes.push({ kind: sh.kind, x1: round2(sh.x1 + ox), y1: round2(sh.y1 + oy), x2: round2(sh.x2 + ox), y2: round2(sh.y2 + oy), color: sh.color, size: sh.size, rough: sh.rough, filled: !!sh.filled, seed: sh.seed + 7, label: sh.label || "" });
    });
    sel.texts.forEach(function (i) {
        var t = doc.texts[i];
        if (!t) return;
        newSel.texts.push(nextTexts.length);
        nextTexts.push({ x: round2(t.x + ox), y: round2(t.y + oy), text: t.text, color: t.color, size: t.size });
    });
    return { doc: withDoc(doc, { strokes: nextStrokes, shapes: nextShapes, texts: nextTexts }), sel: newSel };
}

function selectionBounds(doc, sel) {
    if (!hasSelection(sel)) return null;
    var minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
    function grow(x, y) { if (x < minX) minX = x; if (y < minY) minY = y; if (x > maxX) maxX = x; if (y > maxY) maxY = y; }
    sel.strokes.forEach(function (i) { var s = doc.strokes[i]; if (s) s.points.forEach(function (p) { grow(p[0], p[1]); }); });
    sel.shapes.forEach(function (i) { var sh = doc.shapes[i]; if (sh) { grow(sh.x1, sh.y1); grow(sh.x2, sh.y2); } });
    sel.texts.forEach(function (i) { var t = doc.texts[i]; if (t) { grow(t.x, t.y - t.size); grow(t.x + t.text.length * t.size * 0.6, t.y + 4); } });
    return isFinite(minX) ? { x: minX - 8, y: minY - 8, w: (maxX - minX) + 16, h: (maxY - minY) + 16 } : null;
}

function selectAt(doc, x, y, radius) {
    var r = Math.max(8, Number(radius) || 12);
    var ti = hitTestText(doc.texts, x, y, r);
    if (ti >= 0) return { strokes: [], shapes: [], texts: [ti] };
    var si = hitTestShape(doc.shapes, x, y, r);
    if (si >= 0) return { strokes: [], shapes: [si], texts: [] };
    var ki = hitTest(doc.strokes, x, y, r);
    if (ki >= 0) return { strokes: [ki], shapes: [], texts: [] };
    return { strokes: [], shapes: [], texts: [] };
}

function selectInRect(doc, x1, y1, x2, y2) {
    var minX = Math.min(x1, x2), maxX = Math.max(x1, x2);
    var minY = Math.min(y1, y2), maxY = Math.max(y1, y2);
    var sel = { strokes: [], shapes: [], texts: [] };
    for (var i = 0; i < doc.strokes.length; i++) {
        var pts = doc.strokes[i].points;
        for (var j = 0; j < pts.length; j++) {
            if (pts[j][0] >= minX && pts[j][0] <= maxX && pts[j][1] >= minY && pts[j][1] <= maxY) { sel.strokes.push(i); break; }
        }
    }
    for (var k = 0; k < doc.shapes.length; k++) {
        var sh = doc.shapes[k];
        var sx1 = Math.min(sh.x1, sh.x2), sx2 = Math.max(sh.x1, sh.x2);
        var sy1 = Math.min(sh.y1, sh.y2), sy2 = Math.max(sh.y1, sh.y2);
        if (sx2 >= minX && sx1 <= maxX && sy2 >= minY && sy1 <= maxY) sel.shapes.push(k);
    }
    for (var m = 0; m < doc.texts.length; m++) {
        var t = doc.texts[m];
        if (t.x >= minX && t.x <= maxX && t.y >= minY && t.y <= maxY) sel.texts.push(m);
    }
    return sel;
}

function setShapeLabel(doc, index, label) {
    if (index < 0 || index >= doc.shapes.length) return doc;
    var text = String(label || "").trim();
    var next = doc.shapes.map(function (sh, i) { return i === index ? Object.assign({}, sh, { label: text }) : sh; });
    return withDoc(doc, { shapes: next });
}

function updateSelectionStyle(doc, sel, patch) {
    if (!hasSelection(sel) || !patch) return doc;
    var strokes = doc.strokes.map(function (s, i) {
        if (sel.strokes.indexOf(i) < 0) return s;
        return Object.assign({}, s, {
            color: patch.color !== undefined ? patch.color : s.color,
            size: patch.size !== undefined ? patch.size : s.size
        });
    });
    var shapes = doc.shapes.map(function (sh, i) {
        if (sel.shapes.indexOf(i) < 0) return sh;
        return Object.assign({}, sh, {
            color: patch.color !== undefined ? patch.color : sh.color,
            size: patch.size !== undefined ? patch.size : sh.size,
            filled: patch.filled !== undefined ? !!patch.filled : !!sh.filled,
            rough: patch.rough !== undefined ? !!patch.rough : !!sh.rough
        });
    });
    var texts = doc.texts.map(function (t, i) {
        if (sel.texts.indexOf(i) < 0) return t;
        return Object.assign({}, t, {
            color: patch.color !== undefined ? patch.color : t.color,
            size: patch.size !== undefined ? Math.max(14, patch.size * 3) : t.size
        });
    });
    return withDoc(doc, { strokes: strokes, shapes: shapes, texts: texts });
}

function withDoc(doc, patch) {
    return {
        version: FORMAT_VERSION,
        bg: patch.bg !== undefined ? validBg(patch.bg) : validBg(doc.bg),
        strokes: patch.strokes !== undefined ? patch.strokes : doc.strokes,
        shapes: patch.shapes !== undefined ? patch.shapes : doc.shapes,
        texts: patch.texts !== undefined ? patch.texts : doc.texts
    };
}

function appendStroke(doc, stroke) { var c = cleanStroke(stroke); return c ? withDoc(doc, { strokes: doc.strokes.concat([c]) }) : doc; }
function removeStrokeAt(doc, i) { return i >= 0 && i < doc.strokes.length ? withDoc(doc, { strokes: doc.strokes.slice(0, i).concat(doc.strokes.slice(i + 1)) }) : doc; }
function appendShape(doc, shape) { var c = cleanShape(shape); return c ? withDoc(doc, { shapes: doc.shapes.concat([c]) }) : doc; }
function removeShapeAt(doc, i) { return i >= 0 && i < doc.shapes.length ? withDoc(doc, { shapes: doc.shapes.slice(0, i).concat(doc.shapes.slice(i + 1)) }) : doc; }
function appendText(doc, item) { var c = cleanText(item); return c ? withDoc(doc, { texts: doc.texts.concat([c]) }) : doc; }
function removeTextAt(doc, i) { return i >= 0 && i < doc.texts.length ? withDoc(doc, { texts: doc.texts.slice(0, i).concat(doc.texts.slice(i + 1)) }) : doc; }
function setBackground(doc, bg) { return withDoc(doc, { bg: bg }); }

function createHistory(doc, maxSteps) { return { past: [], present: doc || emptyDoc(), future: [], max: maxSteps || 60 }; }
function commit(hist, nextDoc) {
    var past = hist.past.concat([hist.present]);
    if (past.length > hist.max) past = past.slice(past.length - hist.max);
    return { past: past, present: nextDoc, future: [], max: hist.max };
}
function undo(hist) {
    if (hist.past.length === 0) return hist;
    return { past: hist.past.slice(0, -1), present: hist.past[hist.past.length - 1], future: [hist.present].concat(hist.future), max: hist.max };
}
function redo(hist) {
    if (hist.future.length === 0) return hist;
    return { past: hist.past.concat([hist.present]), present: hist.future[0], future: hist.future.slice(1), max: hist.max };
}
function clampZoom(z) { return Math.max(0.25, Math.min(4.0, round2(z))); }
