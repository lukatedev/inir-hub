.pragma library
// Releases grouped into the seven days of a week that starts on Monday.

function monday(date, weeks) {
    var day = (date.getDay() + 6) % 7;
    return new Date(date.getFullYear(), date.getMonth(), date.getDate() - day + 7 * weeks);
}

// entries: [{at: seconds, ...}]. Returns seven {date, items}, items by time.
function group(entries, start) {
    var days = [];
    for (var i = 0; i < 7; i++) days.push({ date: new Date(start.getFullYear(), start.getMonth(), start.getDate() + i), items: [] });
    entries.forEach(function (e) {
        var d = new Date(e.at * 1000);
        for (var n = 0; n < 7; n++) {
            var day = days[n].date;
            if (d.getFullYear() === day.getFullYear() && d.getMonth() === day.getMonth() && d.getDate() === day.getDate()) days[n].items.push(e);
        }
    });
    days.forEach(function (d) { d.items.sort(function (a, b) { return a.at - b.at; }); });
    return days;
}

// Episodes of a Cinemeta series released between two dates.
function episodesBetween(videos, start, end) {
    return (videos || []).filter(function (v) {
        var t = Date.parse(v.released || v.firstAired || "");
        return t >= start.getTime() && t < end.getTime();
    }).map(function (v) {
        return { at: Date.parse(v.released || v.firstAired) / 1000, season: Number(v.season || 0),
                 episode: Number(v.episode || v.number || 0), name: String(v.title || v.name || ""), thumb: String(v.thumbnail || "") };
    });
}
