pragma Singleton

import QtQuick
import Quickshell
import "../logic/nav.js" as Logic

// Arrow keys over any page: finds the controls on screen, moves to the nearest one that way and scrolls it into view.
Singleton {
    id: root

    property bool keys: false       // the person is driving with keys, so the current control shows its ring
    property Item area: null        // the layer the keys move in

    // Every control on show inside an item.
    function _stops(item: Item): var {
        let out = []
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (!child.visible || child.opacity === 0) continue
            if (child.navStop !== true) out = out.concat(root._stops(child))
            else if (child.enabled) out.push(child)
        }
        return out
    }

    function _current(): Item {
        let item = root.area?.Window.activeFocusItem ?? null
        while (item && item.navStop !== true) item = item.parent
        return item
    }

    function _find(dir: string): Item {
        if (!root.area) return null
        const stops = root._stops(root.area)
        const rects = stops.map(s => {
            const r = s.mapToItem(root.area, 0, 0, s.width, s.height)
            return { x: r.x, y: r.y, w: r.width, h: r.height, zone: s.zone }
        })
        const view = { w: root.area.width, h: root.area.height }
        // Landing on a page goes to its main action, when it has one on screen.
        const from = stops.indexOf(root._current())
        if (!dir || from < 0) for (let m = 0; m < stops.length; m++)
            if (stops[m].main === true && rects[m].y >= 0 && rects[m].y + rects[m].h <= view.h) return stops[m]
        const i = dir ? Logic.pick(rects, from, dir, view) : Logic.first(rects, view)
        return i < 0 ? null : stops[i]
    }

    function move(dir: string): void {
        root.keys = true
        const next = root._find(dir)
        if (next) root.focus(next)
        else if (dir === "up" || dir === "down") root._nudge(dir === "down" ? 1 : -1)
    }

    function start(): void {
        const item = root._find("")
        if (item) item.forceActiveFocus()
        else if (root.area) root.area.forceActiveFocus()
    }

    function focus(item: Item): void {
        item.forceActiveFocus(Qt.TabFocusReason)
        root.reveal(item)
    }

    function reveal(item: Item): void {
        for (let p = item.parent; p; p = p.parent) if (p.glideTo) p.glideTo(item)
    }

    // Nothing further that way: show the rest of the text or the top of the page.
    function _nudge(sign: int): void {
        for (let p = root._current(); p; p = p.parent) if (p.glideBy) { p.glideBy(sign); return }
    }
}
