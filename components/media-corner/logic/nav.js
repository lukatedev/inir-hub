.pragma library
// Which control an arrow key moves to. Rects are {x, y, w, h, zone} in the coordinates of a view of size {w, h}.

function gap(a0, a1, b0, b1) { return Math.max(0, Math.max(b0 - a1, a0 - b1)); }

function pick(rects, from, dir, view) {
    var cur = rects[from];
    if (!cur) return first(rects, view);
    var cx = cur.x + cur.w / 2, cy = cur.y + cur.h / 2;
    var side = dir === "left" || dir === "right";
    var sign = dir === "right" || dir === "down" ? 1 : -1;
    var ahead = [];
    rects.forEach(function (r, i) {
        if (i === from) return;
        var dx = r.x + r.w / 2 - cx, dy = r.y + r.h / 2 - cy;
        if (side) {
            if (dx * sign <= 1) return;
            var level = gap(cur.y, cur.y + cur.h, r.y, r.y + r.h) === 0;
            var seen = r.y + r.h > 0 && r.y < view.h && r.x + r.w > 0 && r.x < view.w;
            // Off the row only to cross between the rail and the page.
            if (!level && !(r.zone !== cur.zone && seen)) return;
            ahead.push({ i: i, near: gap(cur.x, cur.x + cur.w, r.x, r.x + r.w), off: Math.abs(dy), level: level });
        } else {
            if (r.zone !== cur.zone || dy * sign <= 1) return;
            if (gap(cur.y, cur.y + cur.h, r.y, r.y + r.h) === 0 && Math.abs(dy) < Math.min(cur.h, r.h) / 2) return;
            if (r.x + r.w <= 0 || r.x >= view.w) return;
            ahead.push({ i: i, near: gap(cur.y, cur.y + cur.h, r.y, r.y + r.h), off: Math.abs(dx), level: true });
        }
    });
    if (ahead.some(function (a) { return a.level; })) ahead = ahead.filter(function (a) { return a.level; });
    if (ahead.length === 0) return -1;
    var nearest = Math.min.apply(null, ahead.map(function (a) { return a.near; }));
    ahead = ahead.filter(function (a) { return a.near <= nearest + 24; });
    ahead.sort(function (a, b) { return a.off - b.off || a.near - b.near; });
    return ahead[0].i;
}

// Where the keys start: the topmost, leftmost control of the page that is on screen.
function first(rects, view) {
    var best = -1;
    rects.forEach(function (r, i) {
        if (r.zone === "rail" || r.y + r.h <= 0 || r.y >= view.h || r.x + r.w <= 0 || r.x >= view.w) return;
        var b = rects[best];
        if (!b || r.y < b.y - 8 || (Math.abs(r.y - b.y) <= 8 && r.x < b.x)) best = i;
    });
    return best;
}
