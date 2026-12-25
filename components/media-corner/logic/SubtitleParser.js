.pragma library

// Pure SRT and WebVTT subtitle parser for the built-in QtMultimedia video player.

function parseTimestamp(raw) {
    var text = String(raw || "").trim().replace(",", ".");
    var parts = text.split(":");
    if (parts.length === 2) {
        return Number(parts[0]) * 60 + Number(parts[1]);
    }
    if (parts.length === 3) {
        return Number(parts[0]) * 3600 + Number(parts[1]) * 60 + Number(parts[2]);
    }
    return NaN;
}

function stripTags(text) {
    return String(text || "")
        .replace(/<[^>]+>/g, "")
        .replace(/\{\\[^}]*\}/g, "")
        .trim();
}

function parse(rawText) {
    var content = String(rawText || "").replace(/\r\n/g, "\n").replace(/\r/g, "\n");
    if (content.length > 2 * 1024 * 1024) content = content.slice(0, 2 * 1024 * 1024);
    var blocks = content.split(/\n{2,}/);
    var cues = [];
    for (var i = 0; i < blocks.length; i++) {
        var lines = blocks[i].split("\n");
        var timeIdx = -1;
        for (var j = 0; j < lines.length; j++) {
            if (lines[j].indexOf("-->") !== -1) { timeIdx = j; break; }
        }
        if (timeIdx === -1) continue;
        var arrowParts = lines[timeIdx].split("-->");
        if (arrowParts.length < 2) continue;
        var start = parseTimestamp(arrowParts[0].trim());
        var end = parseTimestamp(arrowParts[1].trim().split(/\s+/)[0]);
        if (!isFinite(start) || !isFinite(end) || end <= start) continue;
        var textLines = [];
        for (var k = timeIdx + 1; k < lines.length; k++) {
            var cleaned = stripTags(lines[k]);
            if (cleaned.length > 0) textLines.push(cleaned);
        }
        if (textLines.length === 0) continue;
        cues.push({ start: start, end: end, text: textLines.join("\n") });
    }
    cues.sort(function(a, b) { return a.start - b.start; });
    return cues;
}

function activeCue(cues, positionSec, delaySec) {
    if (!Array.isArray(cues) || cues.length === 0) return "";
    var t = Number(positionSec || 0) - Number(delaySec || 0);
    // Binary search for fast per-frame subtitle lookup
    var lo = 0, hi = cues.length - 1, found = -1;
    while (lo <= hi) {
        var mid = (lo + hi) >> 1;
        if (cues[mid].start <= t) { found = mid; lo = mid + 1; }
        else hi = mid - 1;
    }
    if (found < 0) return "";
    // Check a small window around found for overlapping cues
    var active = [];
    for (var i = Math.max(0, found - 3); i <= Math.min(cues.length - 1, found + 1); i++) {
        if (t >= cues[i].start && t <= cues[i].end) active.push(cues[i].text);
    }
    return active.join("\n");
}
