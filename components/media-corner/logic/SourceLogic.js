.pragma library

// Validation and normalization for user-managed Media Corner sources.
// Media Corner ships NO unofficial streaming sites; users opt in to every external source.

function isHttps(url) {
    return /^https:\/\/[^\s/?#]+(?:[/?#][^\s]*)?$/i.test(String(url || "").trim());
}

function isLocalOrHttp(url) {
    return /^https?:\/\/[^\s/?#]+(?:[/?#][^\s]*)?$/i.test(String(url || "").trim());
}

function webSearchUrl(template, query) {
    var t = String(template || "").trim();
    if (!isHttps(t) || t.split("%s").length !== 2) return "";
    var authority = t.match(/^https:\/\/[^/?#]+/i);
    if (!authority || t.indexOf("%s") < authority[0].length) return "";
    try { return t.replace("%s", encodeURIComponent(String(query || ""))); }
    catch (e) { return ""; }
}

var VALID_TYPES = ["stremio", "opds", "rss", "json-catalog", "suwayomi", "web", "local-folder"];
var VALID_CATEGORIES = ["all", "movie", "series", "anime", "manga", "book", "video"];

function normalizeSource(raw) {
    if (!raw || typeof raw !== "object") return null;
    var type = String(raw.type || "");
    if (VALID_TYPES.indexOf(type) === -1) return null;
    var name = String(raw.name || "").trim().slice(0, 64);
    if (!name) return null;
    var category = VALID_CATEGORIES.indexOf(raw.category) !== -1 ? raw.category : "all";
    var base = {
        id: String(raw.id || ("src_" + Date.now() + "_" + Math.floor(Math.random() * 10000))),
        type: type,
        name: name,
        alias: String(raw.alias || "").trim().slice(0, 64),
        category: category,
        on: raw.on !== false,
        allowLocal: Boolean(raw.allowLocal),
        checkedAt: Number(raw.checkedAt || 0)
    };
    if (type === "stremio") {
        var sUrl = String(raw.url || "").trim();
        if (!isHttps(sUrl) || !/\/manifest\.json$/.test(sUrl)) return null;
        base.url = sUrl;
        base.types = Array.isArray(raw.types) ? raw.types : [];
        base.prefixes = Array.isArray(raw.prefixes) ? raw.prefixes : [];
        base.streamTypes = Array.isArray(raw.streamTypes) ? raw.streamTypes : base.types;
        base.streamPrefixes = Array.isArray(raw.streamPrefixes) ? raw.streamPrefixes : base.prefixes;
        base.subtitleTypes = Array.isArray(raw.subtitleTypes) ? raw.subtitleTypes : base.types;
        base.subtitlePrefixes = Array.isArray(raw.subtitlePrefixes) ? raw.subtitlePrefixes : base.prefixes;
        base.hasStreams = raw.hasStreams !== false;
        base.hasSubtitles = Boolean(raw.hasSubtitles);
        base.streamsEnabled = raw.streamsEnabled !== false;
        base.subtitlesEnabled = raw.subtitlesEnabled !== false;
        return base;
    }
    if (type === "web") {
        var tpl = String(raw.template || "").trim();
        if (!webSearchUrl(tpl, "test")) return null;
        base.template = tpl;
        return base;
    }
    if (type === "local-folder") {
        var folder = String(raw.path || "").trim();
        if (!folder.startsWith("/") || folder.indexOf("..") !== -1) return null;
        base.path = folder;
        return base;
    }
    if (type === "suwayomi") {
        var suUrl = String(raw.url || "").trim().replace(/\/+$/, "");
        if (!isLocalOrHttp(suUrl)) return null;
        base.url = suUrl;
        base.allowLocal = true;
        return base;
    }
    // opds | rss | json-catalog
    var feedUrl = String(raw.url || "").trim();
    if (!(base.allowLocal ? isLocalOrHttp(feedUrl) : isHttps(feedUrl))) return null;
    base.url = feedUrl;
    return base;
}

function parseSourcesJson(text) {
    var parsed;
    try { parsed = JSON.parse(String(text || "[]")); }
    catch (e) { return { sources: [], invalid: 1 }; }
    var arr = Array.isArray(parsed) ? parsed : (parsed && Array.isArray(parsed.sources) ? parsed.sources : null);
    if (!arr) return { sources: [], invalid: 1 };
    var out = [], invalid = 0;
    for (var i = 0; i < arr.length && i < 128; i++) {
        var norm = normalizeSource(arr[i]);
        if (norm) out.push(norm);
        else invalid++;
    }
    return { sources: out, invalid: invalid };
}

var OPTIONAL_CLIS = [
    { id: "ani-cli",    binary: "ani-cli",    label: "ani-cli",    category: "anime", description: "Community anime CLI (optional, user-installed)" },
    { id: "ani-cli-mx", binary: "ani-cli-mx", label: "ani-cli-mx", category: "anime", description: "Spanish anime CLI (optional, user-installed)" },
    { id: "mov-cli",    binary: "mov-cli",    label: "mov-cli",    category: "movie", description: "Movies & series CLI (optional, user-installed)" }
];

var ALLOWED_PLAYERS = [
    { id: "builtin",   label: "Media Corner Player (Built-in)", binary: "" },
    { id: "mpv",       label: "mpv (with live sync)",           binary: "mpv" },
    { id: "vlc",       label: "VLC Media Player",               binary: "vlc" },
    { id: "celluloid", label: "Celluloid",                      binary: "celluloid" },
    { id: "haruna",    label: "Haruna",                         binary: "haruna" }
];
