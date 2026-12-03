import QtQuick
import qs.services
import "../skin"
import "../lib/freehand.js" as Freehand
import "BoardLogic.js" as Logic

// Interactive whiteboard surface: strokes, clean/rough shapes, text boxes, lasso select/move,
// stylus pressure/eraser (via PointHandler), pan/zoom, backgrounds and PNG export.
Item {
    id: root
    clip: true

    property string tool: "pen"
    property string colorId: "ink"
    property int strokeSize: 6
    property bool roughShapes: false
    property bool fillShapes: false
    property real zoom: 1.0
    property real panX: 0
    property real panY: 0
    property bool panMode: false
    property var history: Logic.createHistory(Logic.emptyDoc(), 60)
    property var activePoints: []
    property var activeShape: null
    property var marqueeRect: null
    property var selection: ({ strokes: [], shapes: [], texts: [] })
    property bool movingSel: false
    property real moveStartX: 0
    property real moveStartY: 0
    property bool textOpen: false
    property int editingShapeIndex: -1
    property real textWorldX: 0
    property real textWorldY: 0
    readonly property var doc: root.history.present
    readonly property string bg: root.doc.bg
    readonly property bool canUndo: root.history.past.length > 0
    readonly property bool canRedo: root.history.future.length > 0
    readonly property int zoomPercent: Math.round(root.zoom * 100)

    signal edited()

    function load(text: string): void {
        root.history = Logic.createHistory(Logic.parse(text), 60);
        root.activePoints = [];
        root.activeShape = null;
        root.marqueeRect = null;
        root.selection = { strokes: [], shapes: [], texts: [] };
        root.textOpen = false;
        root.editingShapeIndex = -1;
        root.panX = 0;
        root.panY = 0;
        root.zoom = 1.0;
        committed.requestPaint();
        live.requestPaint();
    }

    function serialize(): string { return Logic.serialize(root.doc) }

    function setBg(nextBg: string): void {
        if (root.doc.bg === nextBg) return;
        root.history = Logic.commit(root.history, Logic.setBackground(root.doc, nextBg));
        committed.requestPaint();
        root.edited();
    }

    function undo(): void {
        if (!root.canUndo) return;
        root.history = Logic.undo(root.history);
        root.selection = { strokes: [], shapes: [], texts: [] };
        committed.requestPaint();
        root.edited();
    }

    function redo(): void {
        if (!root.canRedo) return;
        root.history = Logic.redo(root.history);
        root.selection = { strokes: [], shapes: [], texts: [] };
        committed.requestPaint();
        root.edited();
    }

    function zoomBy(delta: real): void {
        root.zoom = Logic.clampZoom(root.zoom + delta);
        committed.requestPaint();
    }

    function resetView(): void {
        root.zoom = 1.0;
        root.panX = 0;
        root.panY = 0;
        committed.requestPaint();
        live.requestPaint();
    }

    function selectTool(nextTool: string): void {
        root.panMode = false;
        root.tool = nextTool;
        if (nextTool !== "lasso") {
            root.selection = { strokes: [], shapes: [], texts: [] };
            live.requestPaint();
        }
    }

    function toggleGrid(): void {
        root.setBg(root.bg === "grid" ? "plain" : "grid");
    }

    function selectAll(): void {
        root.panMode = false;
        root.tool = "lasso";
        root.selection = Logic.selectAll(root.doc);
        live.requestPaint();
    }

    function deleteSelection(): void {
        if (!Logic.hasSelection(root.selection)) return;
        root.history = Logic.commit(root.history, Logic.deleteSelection(root.doc, root.selection));
        root.selection = { strokes: [], shapes: [], texts: [] };
        committed.requestPaint();
        live.requestPaint();
        root.edited();
    }

    function duplicateSelection(): void {
        if (!Logic.hasSelection(root.selection)) return;
        const res = Logic.duplicateSelection(root.doc, root.selection, 24, 24);
        root.history = Logic.commit(root.history, res.doc);
        root.selection = res.sel;
        committed.requestPaint();
        live.requestPaint();
        root.edited();
    }

    function applyStyle(patch: var): void {
        if (!Logic.hasSelection(root.selection)) return;
        root.history = Logic.commit(root.history, Logic.updateSelectionStyle(root.doc, root.selection, patch));
        committed.requestPaint();
        root.edited();
    }

    function exportPng(path: string, done: var): void {
        const ok = root.grabToImage(result => {
            const saved = result.saveToFile(path);
            if (done) done(saved);
        });
        if (!ok && done) done(false);
    }

    function toWorld(sx: real, sy: real): var {
        return [(sx - root.panX) / root.zoom, (sy - root.panY) / root.zoom];
    }

    function eraseAt(sx: real, sy: real): void {
        const w = root.toWorld(sx, sy);
        const rad = 14 / root.zoom;
        const hitT = Logic.hitTestText(root.doc.texts, w[0], w[1], rad);
        if (hitT >= 0) {
            root.history = Logic.commit(root.history, Logic.removeTextAt(root.doc, hitT));
            committed.requestPaint();
            root.edited();
            return;
        }
        const hitSh = Logic.hitTestShape(root.doc.shapes, w[0], w[1], rad);
        if (hitSh >= 0) {
            root.history = Logic.commit(root.history, Logic.removeShapeAt(root.doc, hitSh));
            committed.requestPaint();
            root.edited();
            return;
        }
        const hit = Logic.hitTest(root.doc.strokes, w[0], w[1], rad);
        if (hit < 0) return;
        root.history = Logic.commit(root.history, Logic.removeStrokeAt(root.doc, hit));
        committed.requestPaint();
        root.edited();
    }

    function drawStroke(ctx, stroke): void {
        const outline = Freehand.getStroke(stroke.points, Logic.strokeOptions(stroke));
        if (!outline || outline.length === 0) return;
        ctx.save();
        ctx.fillStyle = Logic.swatchHex(stroke.color, String(InkSkin.text), String(InkSkin.accent));
        ctx.globalAlpha = stroke.tool === "highlighter" ? 0.35 : 1.0;
        ctx.beginPath();
        ctx.moveTo(outline[0][0], outline[0][1]);
        for (let i = 1; i < outline.length; i++) ctx.lineTo(outline[i][0], outline[i][1]);
        ctx.closePath();
        ctx.fill();
        ctx.restore();
    }

    function traceSegment(ctx, x1, y1, x2, y2, rough, seed): void {
        if (!rough) { ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); return; }
        const pts = Logic.roughSegment(x1, y1, x2, y2, seed);
        ctx.moveTo(pts[0][0], pts[0][1]);
        for (let i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1]);
    }

    function drawShape(ctx, sh): void {
        ctx.save();
        const col = Logic.swatchHex(sh.color, String(InkSkin.text), String(InkSkin.accent));
        ctx.strokeStyle = col;
        ctx.fillStyle = col;
        ctx.lineWidth = sh.size;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        ctx.beginPath();
        if (sh.kind === "rect") {
            root.traceSegment(ctx, sh.x1, sh.y1, sh.x2, sh.y1, sh.rough, sh.seed);
            root.traceSegment(ctx, sh.x2, sh.y1, sh.x2, sh.y2, sh.rough, sh.seed + 1);
            root.traceSegment(ctx, sh.x2, sh.y2, sh.x1, sh.y2, sh.rough, sh.seed + 2);
            root.traceSegment(ctx, sh.x1, sh.y2, sh.x1, sh.y1, sh.rough, sh.seed + 3);
            ctx.closePath();
        } else if (sh.kind === "diamond") {
            const mx = (sh.x1 + sh.x2) / 2, my = (sh.y1 + sh.y2) / 2;
            root.traceSegment(ctx, mx, sh.y1, sh.x2, my, sh.rough, sh.seed);
            root.traceSegment(ctx, sh.x2, my, mx, sh.y2, sh.rough, sh.seed + 1);
            root.traceSegment(ctx, mx, sh.y2, sh.x1, my, sh.rough, sh.seed + 2);
            root.traceSegment(ctx, sh.x1, my, mx, sh.y1, sh.rough, sh.seed + 3);
            ctx.closePath();
        } else if (sh.kind === "ellipse") {
            const cx = (sh.x1 + sh.x2) / 2, cy = (sh.y1 + sh.y2) / 2;
            const rx = Math.abs(sh.x2 - sh.x1) / 2, ry = Math.abs(sh.y2 - sh.y1) / 2;
            const steps = sh.rough ? 24 : 40;
            for (let i = 0; i <= steps; i++) {
                const a = (i / steps) * Math.PI * 2;
                const j = sh.rough ? (((sh.seed + i * 31) % 7) - 3) * 0.45 : 0;
                const px = cx + Math.cos(a) * (rx + j), py = cy + Math.sin(a) * (ry + j);
                if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
            }
            ctx.closePath();
        } else {
            root.traceSegment(ctx, sh.x1, sh.y1, sh.x2, sh.y2, sh.rough, sh.seed);
            if (sh.kind === "arrow") {
                const ang = Math.atan2(sh.y2 - sh.y1, sh.x2 - sh.x1);
                const head = Math.max(12, sh.size * 3.2);
                ctx.moveTo(sh.x2, sh.y2);
                ctx.lineTo(sh.x2 - head * Math.cos(ang - 0.45), sh.y2 - head * Math.sin(ang - 0.45));
                ctx.moveTo(sh.x2, sh.y2);
                ctx.lineTo(sh.x2 - head * Math.cos(ang + 0.45), sh.y2 - head * Math.sin(ang + 0.45));
            }
        }
        if (sh.filled && (sh.kind === "rect" || sh.kind === "diamond" || sh.kind === "ellipse")) {
            ctx.save();
            ctx.globalAlpha = 0.16;
            ctx.fill();
            ctx.restore();
        }
        ctx.stroke();
        if (sh.label && sh.label !== "") {
            ctx.fillStyle = col;
            ctx.font = Math.max(14, Math.round(sh.size * 3)) + "px sans-serif";
            ctx.textAlign = "center";
            ctx.textBaseline = "middle";
            ctx.fillText(sh.label, (sh.x1 + sh.x2) / 2, (sh.y1 + sh.y2) / 2);
        }
        ctx.restore();
    }

    function drawTextItem(ctx, t): void {
        ctx.save();
        ctx.fillStyle = Logic.swatchHex(t.color, String(InkSkin.text), String(InkSkin.accent));
        ctx.font = Math.round(t.size) + "px sans-serif";
        ctx.fillText(t.text, t.x, t.y);
        ctx.restore();
    }

    function drawBackground(ctx): void {
        ctx.fillStyle = String(InkSkin.paneFill);
        ctx.fillRect(0, 0, committed.width, committed.height);
        if (root.bg === "plain") return;
        const step = 28 * root.zoom;
        if (step < 8) return;
        const ox = ((root.panX % step) + step) % step;
        const oy = ((root.panY % step) + step) % step;
        ctx.save();
        ctx.strokeStyle = String(InkSkin.edge);
        ctx.fillStyle = String(InkSkin.edge);
        ctx.lineWidth = 1;
        if (root.bg === "grid" || root.bg === "lines") {
            ctx.beginPath();
            for (let y = oy; y < committed.height; y += step) { ctx.moveTo(0, y); ctx.lineTo(committed.width, y); }
            if (root.bg === "grid") for (let x = ox; x < committed.width; x += step) { ctx.moveTo(x, 0); ctx.lineTo(x, committed.height); }
            ctx.stroke();
        } else if (root.bg === "dots") {
            for (let y = oy; y < committed.height; y += step)
                for (let x = ox; x < committed.width; x += step) ctx.fillRect(x - 1, y - 1, 2, 2);
        }
        ctx.restore();
    }

    Canvas {
        id: committed
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.resetTransform();
            ctx.clearRect(0, 0, width, height);
            root.drawBackground(ctx);
            ctx.save();
            ctx.translate(root.panX, root.panY);
            ctx.scale(root.zoom, root.zoom);
            for (let i = 0; i < root.doc.strokes.length; i++) root.drawStroke(ctx, root.doc.strokes[i]);
            for (let j = 0; j < root.doc.shapes.length; j++) root.drawShape(ctx, root.doc.shapes[j]);
            for (let k = 0; k < root.doc.texts.length; k++) root.drawTextItem(ctx, root.doc.texts[k]);
            ctx.restore();
        }
    }

    Canvas {
        id: live
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.resetTransform();
            ctx.clearRect(0, 0, width, height);
            ctx.save();
            ctx.translate(root.panX, root.panY);
            ctx.scale(root.zoom, root.zoom);
            if (root.activePoints.length > 0) {
                root.drawStroke(ctx, {
                    tool: root.tool === "highlighter" ? "highlighter" : "pen",
                    color: root.colorId, size: root.strokeSize, points: root.activePoints
                });
            }
            if (root.activeShape) root.drawShape(ctx, root.activeShape);
            if (root.marqueeRect) {
                const mx = Math.min(root.marqueeRect.x1, root.marqueeRect.x2);
                const my = Math.min(root.marqueeRect.y1, root.marqueeRect.y2);
                const mw = Math.abs(root.marqueeRect.x2 - root.marqueeRect.x1);
                const mh = Math.abs(root.marqueeRect.y2 - root.marqueeRect.y1);
                ctx.save();
                ctx.fillStyle = String(InkSkin.accent);
                ctx.globalAlpha = 0.14;
                ctx.fillRect(mx, my, mw, mh);
                ctx.globalAlpha = 1.0;
                ctx.strokeStyle = String(InkSkin.accent);
                ctx.lineWidth = 1.5 / root.zoom;
                ctx.strokeRect(mx, my, mw, mh);
                ctx.restore();
            }
            const bounds = Logic.selectionBounds(root.doc, root.selection);
            if (bounds) {
                ctx.strokeStyle = String(InkSkin.accent);
                ctx.lineWidth = 1.5 / root.zoom;
                ctx.setLineDash([5 / root.zoom, 4 / root.zoom]);
                ctx.strokeRect(bounds.x, bounds.y, bounds.w, bounds.h);
            }
            ctx.restore();
        }
    }

    // Stylus pressure & eraser tip handler (Qt documentation; untested on physical stylus hardware).
    PointHandler {
        id: stylus
        acceptedDevices: PointerDevice.Stylus | PointerDevice.Airbrush
        onActiveChanged: {
            if (!active) {
                if (root.activePoints.length === 0) return;
                const stroke = { tool: root.tool === "highlighter" ? "highlighter" : "pen", color: root.colorId, size: root.strokeSize, points: root.activePoints, stylus: true };
                root.activePoints = [];
                root.history = Logic.commit(root.history, Logic.appendStroke(root.doc, stroke));
                live.requestPaint();
                committed.requestPaint();
                root.edited();
            }
        }
        onPointChanged: {
            if (!active) return;
            const pos = point.position;
            if (point.device.pointerType === PointerDevice.Eraser || root.tool === "eraser") {
                root.eraseAt(pos.x, pos.y);
                return;
            }
            const w = root.toWorld(pos.x, pos.y);
            const pr = point.pressure > 0 ? point.pressure : 0.5;
            root.activePoints = root.activePoints.concat([[w[0], w[1], pr]]);
            live.requestPaint();
        }
    }

    MouseArea {
        id: input
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        hoverEnabled: false
        cursorShape: root.panMode || panning ? Qt.OpenHandCursor : root.tool === "text" ? Qt.IBeamCursor : root.tool === "lasso" ? Qt.ArrowCursor : Qt.CrossCursor
        property bool panning: false
        property real lastX: 0
        property real lastY: 0

        onPressed: mouse => {
            if (root.textOpen) { textInput.commitText(); return; }
            if (mouse.button === Qt.MiddleButton || root.panMode) {
                panning = true; lastX = mouse.x; lastY = mouse.y; return;
            }
            if (root.tool === "eraser") { root.eraseAt(mouse.x, mouse.y); return; }
            const w = root.toWorld(mouse.x, mouse.y);
            if (root.tool === "text") {
                root.editingShapeIndex = -1;
                root.textWorldX = w[0]; root.textWorldY = w[1];
                textInput.x = Math.max(8, Math.min(root.width - textInput.width - 8, mouse.x));
                textInput.y = Math.max(8, Math.min(root.height - textInput.height - 8, mouse.y - textInput.height / 2));
                textInput.text = "";
                root.textOpen = true;
                textInput.focusField();
                return;
            }
            if (root.tool === "lasso") {
                const b = Logic.selectionBounds(root.doc, root.selection);
                if (b && w[0] >= b.x && w[0] <= b.x + b.w && w[1] >= b.y && w[1] <= b.y + b.h) {
                    root.movingSel = true; root.moveStartX = w[0]; root.moveStartY = w[1]; return;
                }
                const hit = Logic.selectAt(root.doc, w[0], w[1], 12 / root.zoom);
                if (Logic.hasSelection(hit)) {
                    root.selection = hit;
                    root.movingSel = true; root.moveStartX = w[0]; root.moveStartY = w[1];
                    live.requestPaint();
                    return;
                }
                root.selection = { strokes: [], shapes: [], texts: [] };
                root.marqueeRect = { x1: w[0], y1: w[1], x2: w[0], y2: w[1] };
                live.requestPaint();
                return;
            }
            if (Logic.isShapeTool(root.tool)) {
                root.activeShape = {
                    kind: root.tool, x1: w[0], y1: w[1], x2: w[0], y2: w[1],
                    color: root.colorId, size: root.strokeSize, rough: root.roughShapes, filled: root.fillShapes, seed: Date.now() % 99991
                };
                live.requestPaint();
                return;
            }
            root.activePoints = [[w[0], w[1], 0.5]];
            live.requestPaint();
        }

        onPositionChanged: mouse => {
            if (panning) {
                root.panX += mouse.x - lastX; root.panY += mouse.y - lastY;
                lastX = mouse.x; lastY = mouse.y;
                committed.requestPaint();
                return;
            }
            if (root.tool === "eraser") { root.eraseAt(mouse.x, mouse.y); return; }
            const w = root.toWorld(mouse.x, mouse.y);
            if (root.movingSel) {
                const dx = w[0] - root.moveStartX, dy = w[1] - root.moveStartY;
                root.moveStartX = w[0]; root.moveStartY = w[1];
                root.history = { past: root.history.past, present: Logic.translateSelection(root.doc, root.selection, dx, dy), future: [], max: root.history.max };
                committed.requestPaint();
                return;
            }
            if (root.tool === "lasso" && root.marqueeRect) {
                root.marqueeRect = { x1: root.marqueeRect.x1, y1: root.marqueeRect.y1, x2: w[0], y2: w[1] };
                live.requestPaint();
                return;
            }
            if (root.activeShape) {
                root.activeShape = Object.assign({}, root.activeShape, { x2: w[0], y2: w[1] });
                live.requestPaint();
                return;
            }
            if (root.activePoints.length === 0) return;
            root.activePoints = root.activePoints.concat([[w[0], w[1], 0.5]]);
            live.requestPaint();
        }

        onReleased: {
            if (panning) { panning = false; return; }
            if (root.movingSel) {
                root.movingSel = false;
                live.requestPaint();
                root.edited();
                return;
            }
            if (root.tool === "lasso" && root.marqueeRect) {
                root.selection = Logic.selectInRect(root.doc, root.marqueeRect.x1, root.marqueeRect.y1, root.marqueeRect.x2, root.marqueeRect.y2);
                root.marqueeRect = null;
                live.requestPaint();
                return;
            }
            if (root.activeShape) {
                const sh = root.activeShape;
                root.activeShape = null;
                root.history = Logic.commit(root.history, Logic.appendShape(root.doc, sh));
                live.requestPaint();
                committed.requestPaint();
                root.edited();
                return;
            }
            if (root.activePoints.length === 0) return;
            const stroke = { tool: root.tool === "highlighter" ? "highlighter" : "pen", color: root.colorId, size: root.strokeSize, points: root.activePoints };
            root.activePoints = [];
            root.history = Logic.commit(root.history, Logic.appendStroke(root.doc, stroke));
            live.requestPaint();
            committed.requestPaint();
            root.edited();
        }

        onDoubleClicked: mouse => {
            const w = root.toWorld(mouse.x, mouse.y);
            const hitSh = Logic.hitTestShape(root.doc.shapes, w[0], w[1], 10 / root.zoom);
            if (hitSh < 0) return;
            const sh = root.doc.shapes[hitSh];
            root.editingShapeIndex = hitSh;
            const cx = ((sh.x1 + sh.x2) / 2) * root.zoom + root.panX;
            const cy = ((sh.y1 + sh.y2) / 2) * root.zoom + root.panY;
            textInput.x = Math.max(8, Math.min(root.width - textInput.width - 8, cx - textInput.width / 2));
            textInput.y = Math.max(8, Math.min(root.height - textInput.height - 8, cy - textInput.height / 2));
            textInput.text = sh.label || "";
            root.textOpen = true;
            textInput.focusField();
            textInput.selectAll();
        }

        onWheel: wheel => {
            const step = wheel.angleDelta.y > 0 ? 0.15 : -0.15;
            const next = Logic.clampZoom(root.zoom + step);
            if (next === root.zoom) return;
            const ratio = next / root.zoom;
            root.panX = wheel.x - (wheel.x - root.panX) * ratio;
            root.panY = wheel.y - (wheel.y - root.panY) * ratio;
            root.zoom = next;
            committed.requestPaint();
        }
    }

    InkField {
        id: textInput
        visible: root.textOpen
        width: InkSkin.body * 14
        placeholder: Translation.tr("Type text…")
        function commitText(): void {
            const val = text.trim();
            const shapeIdx = root.editingShapeIndex;
            root.textOpen = false;
            root.editingShapeIndex = -1;
            if (shapeIdx >= 0) {
                root.history = Logic.commit(root.history, Logic.setShapeLabel(root.doc, shapeIdx, val));
                committed.requestPaint();
                root.edited();
                return;
            }
            if (val === "") return;
            root.history = Logic.commit(root.history, Logic.appendText(root.doc, {
                x: root.textWorldX, y: root.textWorldY, text: val, color: root.colorId, size: Math.max(14, root.strokeSize * 3)
            }));
            committed.requestPaint();
            root.edited();
        }
        onAccepted: commitText()
    }

    Connections {
        target: InkSkin
        function onTextChanged(): void { committed.requestPaint() }
        function onPaneFillChanged(): void { committed.requestPaint() }
        function onAccentChanged(): void { committed.requestPaint() }
    }
}
