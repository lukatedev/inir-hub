.pragma library
// Real numbers for "My corner", from the seconds watched each day.

function dayKey(date) {
    return date.getFullYear() + "-" + ("0" + (date.getMonth() + 1)).slice(-2) + "-" + ("0" + date.getDate()).slice(-2);
}

// Progress is saved every few seconds while something plays; a bigger jump is a seek, not time watched.
function logWatch(log, before, now, item, date) {
    var step = Number(now) - Number(before || 0);
    if (!(step > 0 && step <= 45)) return log || {};
    var next = Object.assign({}, log || {});
    var key = dayKey(date);
    var day = next[key] ? { s: next[key].s, g: Object.assign({}, next[key].g) } : { s: 0, g: {} };
    day.s = Math.round(day.s + step);
    (item.genres || []).slice(0, 3).forEach(function (g) { day.g[g] = Math.round((day.g[g] || 0) + step); });
    next[key] = day;
    return next;
}

function summary(log, progress, today) {
    log = log || {};
    var out = { seconds: 0, week: [], streak: 0, best: 0, genres: [], finished: 0 };
    var genres = {};
    var keys = Object.keys(log).sort();
    var run = 0, last = "";
    keys.forEach(function (key) {
        out.seconds += log[key].s;
        for (var g in log[key].g) genres[g] = (genres[g] || 0) + log[key].g[g];
        run = last && nextDay(last) === key ? run + 1 : 1;
        out.best = Math.max(out.best, run);
        last = key;
    });
    for (var i = 6; i >= 0; i--) {
        var d = new Date(today.getFullYear(), today.getMonth(), today.getDate() - i);
        out.week.push({ date: d, seconds: log[dayKey(d)] ? log[dayKey(d)].s : 0 });
    }
    // A streak still stands today until the day ends without watching.
    var back = log[dayKey(today)] ? 0 : 1;
    while (log[dayKey(new Date(today.getFullYear(), today.getMonth(), today.getDate() - back - out.streak))]) out.streak++;
    out.genres = Object.keys(genres).map(function (g) { return { name: g, seconds: genres[g] }; })
        .sort(function (a, b) { return b.seconds - a.seconds; }).slice(0, 5);
    for (var k in progress || {}) {
        var p = progress[k];
        if (p && p.duration > 0 && p.position / p.duration >= 0.92) out.finished++;
    }
    return out;
}

function nextDay(key) {
    var p = key.split("-");
    return dayKey(new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]) + 1));
}
