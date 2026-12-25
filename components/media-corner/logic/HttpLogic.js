.pragma library

// HTTP retry-after parsing and clean error formatting.

function retryAfter(header) {
    var value = String(header || "").trim();
    if (!value) return "";
    if (/^\d+$/.test(value)) return value + "s";
    var when = Date.parse(value);
    if (!isNaN(when)) {
        var delta = Math.max(1, Math.ceil((when - Date.now()) / 1000));
        return delta + "s";
    }
    return "";
}

function stripHtml(text) {
    return String(text || "")
        .replace(/<br\s*\/?>/gi, "\n")
        .replace(/<[^>]+>/g, "")
        .replace(/\n{3,}/g, "\n\n")
        .trim();
}
