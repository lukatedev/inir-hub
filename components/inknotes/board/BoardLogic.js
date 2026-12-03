.pragma library

// Whiteboard (.board.json) data model, undo/redo, hit-testing for whole-stroke erasing, and tool options.
// Pure functions: nothing here touches QML or files.

var FORMAT_VERSION = 1;

var BACKGROUNDS = ["plain", "grid", "dots", "lines"];
var TOOLS = ["pen", "highlighter", "eraser"];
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
    return { version: FORMAT_VERSION, bg: "plain", strokes: [] };
}

function validBg(bg) {
    return BACKGROUNDS.indexOf(bg) >= 0 ? bg : "plain";
}

function clonePoints(pts) {
    var out = [];
    if (!Array.isArray(pts)) return out;
    for (var i = 0; i < pts.length; i++) {
        var p = pts[i];
        if (!Array.isArray(p) || p.length < 2) continue;
        var x = Number(p[0]), y = Number(p[1]);
        if (!isFinite(x) || !isFinite(y)) continue;
        var pr = p.length >= 3 && isFinite(Number(p[2])) ? Number(p[2]) : 0.5;
        out.push([Math.round(x * 100) / 100, Math.round(y * 100) / 100, Math.round(pr * 1000) / 1000]);
    }
    return out;
}

function cleanStroke(s) {
    if (!s || typeof s !== "object") return null;
    var pts = clonePoints(s.points);
    if (pts.length === 0) return null;
    var tool = s.tool === "highlighter" ? "highlighter" : "pen";
    var size = Number(s.size);
    if (!isFinite(size) || size < 1) size = 6;
    if (size > 80) size = 80;
    var color = typeof s.color === "string" && s.color !== "" ? s.color : "ink";
    return { tool: tool, color: color, size: size, points: pts };
}

function parse(text) {
    var raw = String(text || "").trim();
    if (raw === "") return emptyDoc();
    try {
        var data = JSON.parse(raw);
        if (!data || typeof data !== "object") return emptyDoc();
        var strokes = [];
        if (Array.isArray(data.strokes)) {
            for (var i = 0; i < data.strokes.length; i++) {
                var c = cleanStroke(data.strokes[i]);
                if (c) strokes.push(c);
            }
        }
        return { version: FORMAT_VERSION, bg: validBg(data.bg), strokes: strokes };
    } catch (e) {
        return emptyDoc();
    }
}

function serialize(doc) {
    var d = doc || emptyDoc();
    return JSON.stringify({
        version: FORMAT_VERSION,
        bg: validBg(d.bg),
        strokes: Array.isArray(d.strokes) ? d.strokes : []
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
        simulatePressure: true,
        last: true
    };
}

// Squared distance from point (px, py) to segment (ax, ay)-(bx, by).
function distSqSegment(px, py, ax, ay, bx, by) {
    var dx = bx - ax, dy = by - ay;
    var lenSq = dx * dx + dy * dy;
    if (lenSq === 0) {
        var ex = px - ax, ey = py - ay;
        return ex * ex + ey * ey;
    }
    var t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / lenSq));
    var cx = ax + t * dx, cy = ay + t * dy;
    var rx = px - cx, ry = py - cy;
    return rx * rx + ry * ry;
}

// Index of the topmost stroke hit by (x, y) within radius, or -1.
function hitTest(strokes, x, y, radius) {
    if (!Array.isArray(strokes)) return -1;
    var base = Math.max(4, Number(radius) || 12);
    for (var i = strokes.length - 1; i >= 0; i--) {
        var s = strokes[i];
        var pts = s.points;
        if (!pts || pts.length === 0) continue;
        var r = base + (s.tool === "highlighter" ? s.size * 1.2 : s.size * 0.5);
        var rSq = r * r;
        if (pts.length === 1) {
            var dx = x - pts[0][0], dy = y - pts[0][1];
            if (dx * dx + dy * dy <= rSq) return i;
            continue;
        }
        for (var j = 1; j < pts.length; j++) {
            if (distSqSegment(x, y, pts[j - 1][0], pts[j - 1][1], pts[j][0], pts[j][1]) <= rSq) return i;
        }
    }
    return -1;
}

function appendStroke(doc, stroke) {
    var c = cleanStroke(stroke);
    if (!c) return doc;
    return { version: FORMAT_VERSION, bg: validBg(doc.bg), strokes: doc.strokes.concat([c]) };
}

function removeStrokeAt(doc, index) {
    if (index < 0 || index >= doc.strokes.length) return doc;
    var next = doc.strokes.slice(0, index).concat(doc.strokes.slice(index + 1));
    return { version: FORMAT_VERSION, bg: validBg(doc.bg), strokes: next };
}

function setBackground(doc, bg) {
    return { version: FORMAT_VERSION, bg: validBg(bg), strokes: doc.strokes };
}

// Undo/redo stack: pure immutable history capped at maxSteps.
function createHistory(doc, maxSteps) {
    return { past: [], present: doc || emptyDoc(), future: [], max: maxSteps || 60 };
}

function commit(hist, nextDoc) {
    var past = hist.past.concat([hist.present]);
    if (past.length > hist.max) past = past.slice(past.length - hist.max);
    return { past: past, present: nextDoc, future: [], max: hist.max };
}

function undo(hist) {
    if (hist.past.length === 0) return hist;
    var prev = hist.past[hist.past.length - 1];
    return {
        past: hist.past.slice(0, -1),
        present: prev,
        future: [hist.present].concat(hist.future),
        max: hist.max
    };
}

function redo(hist) {
    if (hist.future.length === 0) return hist;
    var next = hist.future[0];
    return {
        past: hist.past.concat([hist.present]),
        present: next,
        future: hist.future.slice(1),
        max: hist.max
    };
}

function clampZoom(z) {
    return Math.max(0.25, Math.min(4.0, Math.round(z * 100) / 100));
}
