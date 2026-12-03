import QtQuick
import "../skin"
import "../lib/freehand.js" as Freehand
import "BoardLogic.js" as Logic

// Interactive whiteboard surface: committed strokes + live stroke layer, pan/zoom, background patterns, PNG export.
Item {
    id: root
    clip: true

    property string tool: "pen"
    property string colorId: "ink"
    property int strokeSize: 6
    property real zoom: 1.0
    property real panX: 0
    property real panY: 0
    property bool panMode: false
    property var history: Logic.createHistory(Logic.emptyDoc(), 60)
    property var activePoints: []
    readonly property var doc: root.history.present
    readonly property string bg: root.doc.bg
    readonly property bool canUndo: root.history.past.length > 0
    readonly property bool canRedo: root.history.future.length > 0
    readonly property int zoomPercent: Math.round(root.zoom * 100)

    signal edited()

    function load(text: string): void {
        root.history = Logic.createHistory(Logic.parse(text), 60);
        root.activePoints = [];
        root.panX = 0;
        root.panY = 0;
        root.zoom = 1.0;
        committed.requestPaint();
        live.requestPaint();
    }

    function serialize(): string {
        return Logic.serialize(root.doc);
    }

    function setBg(nextBg: string): void {
        if (root.doc.bg === nextBg) return;
        root.history = Logic.commit(root.history, Logic.setBackground(root.doc, nextBg));
        committed.requestPaint();
        root.edited();
    }

    function undo(): void {
        if (!root.canUndo) return;
        root.history = Logic.undo(root.history);
        committed.requestPaint();
        root.edited();
    }

    function redo(): void {
        if (!root.canRedo) return;
        root.history = Logic.redo(root.history);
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
            for (let y = oy; y < committed.height; y += step) {
                ctx.moveTo(0, y);
                ctx.lineTo(committed.width, y);
            }
            if (root.bg === "grid") {
                for (let x = ox; x < committed.width; x += step) {
                    ctx.moveTo(x, 0);
                    ctx.lineTo(x, committed.height);
                }
            }
            ctx.stroke();
        } else if (root.bg === "dots") {
            for (let y = oy; y < committed.height; y += step) {
                for (let x = ox; x < committed.width; x += step) {
                    ctx.fillRect(x - 1, y - 1, 2, 2);
                }
            }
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
            const strokes = root.doc.strokes;
            for (let i = 0; i < strokes.length; i++) root.drawStroke(ctx, strokes[i]);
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
            if (root.activePoints.length === 0) return;
            ctx.save();
            ctx.translate(root.panX, root.panY);
            ctx.scale(root.zoom, root.zoom);
            root.drawStroke(ctx, {
                tool: root.tool === "highlighter" ? "highlighter" : "pen",
                color: root.colorId,
                size: root.strokeSize,
                points: root.activePoints
            });
            ctx.restore();
        }
    }

    MouseArea {
        id: input
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        hoverEnabled: false
        cursorShape: root.panMode || panning ? Qt.OpenHandCursor : Qt.CrossCursor
        property bool panning: false
        property real lastX: 0
        property real lastY: 0

        function eraseAt(sx: real, sy: real): void {
            const w = root.toWorld(sx, sy);
            const hit = Logic.hitTest(root.doc.strokes, w[0], w[1], 14 / root.zoom);
            if (hit < 0) return;
            root.history = Logic.commit(root.history, Logic.removeStrokeAt(root.doc, hit));
            committed.requestPaint();
            root.edited();
        }

        onPressed: mouse => {
            if (mouse.button === Qt.MiddleButton || root.panMode) {
                panning = true;
                lastX = mouse.x;
                lastY = mouse.y;
                return;
            }
            if (root.tool === "eraser") {
                eraseAt(mouse.x, mouse.y);
                return;
            }
            const w = root.toWorld(mouse.x, mouse.y);
            root.activePoints = [[w[0], w[1], 0.5]];
            live.requestPaint();
        }

        onPositionChanged: mouse => {
            if (panning) {
                root.panX += mouse.x - lastX;
                root.panY += mouse.y - lastY;
                lastX = mouse.x;
                lastY = mouse.y;
                committed.requestPaint();
                return;
            }
            if (root.tool === "eraser") {
                eraseAt(mouse.x, mouse.y);
                return;
            }
            if (root.activePoints.length === 0) return;
            const w = root.toWorld(mouse.x, mouse.y);
            root.activePoints = root.activePoints.concat([[w[0], w[1], 0.5]]);
            live.requestPaint();
        }

        onReleased: {
            if (panning) { panning = false; return; }
            if (root.activePoints.length === 0) return;
            const stroke = {
                tool: root.tool === "highlighter" ? "highlighter" : "pen",
                color: root.colorId,
                size: root.strokeSize,
                points: root.activePoints
            };
            root.activePoints = [];
            root.history = Logic.commit(root.history, Logic.appendStroke(root.doc, stroke));
            live.requestPaint();
            committed.requestPaint();
            root.edited();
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

    Connections {
        target: InkSkin
        function onTextChanged(): void { committed.requestPaint() }
        function onPaneFillChanged(): void { committed.requestPaint() }
        function onAccentChanged(): void { committed.requestPaint() }
    }
}
