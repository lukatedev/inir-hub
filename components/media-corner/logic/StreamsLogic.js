.pragma library

// Strict URL validation, Stremio protocol helpers, track sanitization, and mpv status parsing.

function httpsUrl(value) {
    var text = String(value || "");
    var match = text.match(/^https:\/\/(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*|\[[0-9a-f:]+\])(?::([0-9]{1,5}))?(?:[/?#][^\s]*)?$/i);
    return Boolean(match) && (!match[1] || (Number(match[1]) > 0 && Number(match[1]) <= 65535))
        && !/[\x00-\x20\\]/.test(text) && !/%(?![0-9a-f]{2})/i.test(text);
}

function httpOrHttpsUrl(value) {
    var text = String(value || "");
    var match = text.match(/^https?:\/\/(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*|\[[0-9a-f:]+\])(?::([0-9]{1,5}))?(?:[/?#][^\s]*)?$/i);
    return Boolean(match) && (!match[1] || (Number(match[1]) > 0 && Number(match[1]) <= 65535))
        && !/[\x00-\x20\\]/.test(text) && !/%(?![0-9a-f]{2})/i.test(text);
}

function isLocalHost(host) {
    var h = String(host || "").toLowerCase();
    if (h === "localhost" || h.endsWith(".localhost")) return true;
    if (h.indexOf(":") !== -1) {
        var halves = h.split("::");
        if (halves.length > 2) return true;
        var left = halves[0] ? halves[0].split(":") : [];
        var right = halves.length === 2 && halves[1] ? halves[1].split(":") : [];
        if ((halves.length === 1 && left.length !== 8) || (halves.length === 2 && left.length + right.length >= 8)) return true;
        var fill = [];
        for (var k = 0; k < 8 - left.length - right.length; k++) fill.push("0");
        var parts = left.concat(fill, right).map(function(p) { return parseInt(p, 16); });
        for (var i = 0; i < parts.length; i++) {
            if (!isFinite(parts[i]) || parts[i] > 65535) return true;
        }
        var firstSevenZero = true;
        for (var j = 0; j < 7; j++) if (parts[j] !== 0) firstSevenZero = false;
        if (firstSevenZero && parts[7] <= 1) return true;
        if ((parts[0] & 0xfe00) === 0xfc00 || (parts[0] & 0xffc0) === 0xfe80) return true;
        if (parts[0] === 0 && parts[1] === 0 && parts[2] === 0 && parts[3] === 0 && parts[4] === 0 && parts[5] === 0xffff) return true;
        return false;
    }
    var labels = h.split(".");
    var allNumeric = true;
    for (var m = 0; m < labels.length; m++) {
        if (!/^(?:0x[0-9a-f]*|[0-9]+)$/i.test(labels[m])) { allNumeric = false; break; }
    }
    if (allNumeric) {
        if (labels.length !== 4) return true;
        for (var n = 0; n < 4; n++) {
            if (!/^(0|[1-9][0-9]{0,2})$/.test(labels[n]) || Number(labels[n]) > 255) return true;
        }
        var a = Number(labels[0]);
        var b = Number(labels[1]);
        return a === 0 || a === 10 || a === 127 || a >= 224
            || (a === 169 && b === 254)
            || (a === 172 && b >= 16 && b <= 31)
            || (a === 192 && b === 168)
            || (a === 100 && b >= 64 && b <= 127);
    }
    return false;
}

// Rejects non-https and literal loopback/private addresses to block SSRF from untrusted add-ons.
function mediaUrl(value, allowLocalFile) {
    var text = String(value || "");
    if (text.length === 0 || text.length > 8192) return false;
    if (allowLocalFile && text.indexOf("file:///") === 0 && text.indexOf("..") === -1) return true;
    if (!httpsUrl(text)) return false;
    var authority = text.slice(8).split(/[/?#]/)[0].toLowerCase();
    var host = authority.charAt(0) === "[" ? authority.slice(1, authority.indexOf("]")) : authority.split(":")[0];
    return !isLocalHost(host);
}

function hostOf(url) {
    return String(url || "").replace(/^https?:\/\//i, "").split(/[/?#]/)[0].split("@").pop();
}

function baseOf(url) {
    var text = String(url || "").trim().replace(/^stremio:\/\//, "https://");
    return /^https:\/\/[^\s/?#]+(\/[^\s?#]*)?\/manifest\.json$/.test(text)
        ? text.slice(0, -"/manifest.json".length) : "";
}

function manifestInfo(manifest) {
    var resources = Array.isArray(manifest && manifest.resources) ? manifest.resources.slice(0, 128) : [];
    var stream = null, subtitle = null, catalog = null;
    for (var i = 0; i < resources.length; i++) {
        var r = resources[i];
        if (!stream && (r === "stream" || (r && r.name === "stream"))) stream = r;
        if (!subtitle && (r === "subtitles" || (r && r.name === "subtitles"))) subtitle = r;
        if (!catalog && (r === "catalog" || (r && r.name === "catalog"))) catalog = r;
    }
    var catalogs = Array.isArray(manifest && manifest.catalogs) ? manifest.catalogs.slice(0, 32) : [];
    if (!stream && !subtitle && catalogs.length === 0) return null;
    function limited(arr) {
        if (!Array.isArray(arr)) return [];
        var out = [];
        for (var j = 0; j < arr.length && j < 128; j++) out.push(String(arr[j]).slice(0, 256));
        return out;
    }
    var mTypes = limited(manifest.types);
    var mPrefixes = limited(manifest.idPrefixes);
    return {
        name: String(manifest.name || "").slice(0, 48),
        description: String(manifest.description || "").slice(0, 160),
        types: mTypes,
        prefixes: mPrefixes,
        streamTypes: stream && Array.isArray(stream.types) ? limited(stream.types) : mTypes,
        streamPrefixes: stream && Array.isArray(stream.idPrefixes) ? limited(stream.idPrefixes) : mPrefixes,
        subtitleTypes: subtitle && Array.isArray(subtitle.types) ? limited(subtitle.types) : mTypes,
        subtitlePrefixes: subtitle && Array.isArray(subtitle.idPrefixes) ? limited(subtitle.idPrefixes) : mPrefixes,
        hasStreams: Boolean(stream),
        hasSubtitles: Boolean(subtitle),
        hasCatalogs: catalogs.length > 0
    };
}

function pathFor(source, show, episode, kitsuId, resource) {
    if (!source || !show) return "";
    var prefixes = resource === "subtitles" ? (source.subtitlePrefixes || source.prefixes || []) : (source.streamPrefixes || source.prefixes || []);
    var types = resource === "subtitles" ? (source.subtitleTypes || source.types || []) : (source.streamTypes || source.types || []);
    function asks(p) { return prefixes.length === 0 || prefixes.indexOf(p) !== -1; }
    function serves(t) { return types.length === 0 || types.indexOf(t) !== -1; }
    if (show.kind === "anime") {
        if (!kitsuId || !asks("kitsu")) return "";
        if (show.film || show.type === "Movie") return serves("movie") ? "movie/kitsu:" + kitsuId : "";
        var t = types.indexOf("anime") !== -1 ? "anime" : "series";
        return serves(t) ? t + "/kitsu:" + kitsuId + ":" + ((episode && episode.episode) || 1) : "";
    }
    if (!/^tt\d+$/.test(String(show.id || "")) || !asks("tt") || !serves(show.kind)) return "";
    return show.kind === "movie"
        ? "movie/" + show.id
        : "series/" + show.id + ":" + ((episode && episode.season) || 1) + ":" + ((episode && episode.episode) || 1);
}

function streamsFrom(body, sourceName) {
    var out = [];
    var items = Array.isArray(body && body.streams) ? body.streams.slice(0, 256) : [];
    for (var i = 0; i < items.length; i++) {
        var it = items[i];
        var url = String((it && it.url) || "");
        if (!mediaUrl(url, false)) continue;
        var reqHeaders = (it.behaviorHints && it.behaviorHints.proxyHeaders && it.behaviorHints.proxyHeaders.request) || {};
        var referer = String(reqHeaders.Referer || reqHeaders.referer || "");
        var parts = [];
        if (it.name) parts.push(String(it.name).split("\n")[0]);
        if (it.title || it.description) parts.push(String(it.title || it.description).split("\n")[0]);
        out.push({
            name: (parts.join(" · ") || "Stream").slice(0, 96),
            url: url,
            referer: mediaUrl(referer, false) ? referer : "",
            source: String(sourceName || "Add-on"),
            host: hostOf(url)
        });
    }
    return out;
}

function subtitlesFrom(body, sourceName) {
    var out = [];
    var items = Array.isArray(body && body.subtitles) ? body.subtitles.slice(0, 256) : [];
    for (var i = 0; i < items.length; i++) {
        var entry = items[i];
        var url = String((entry && entry.url) || "");
        var lang = String((entry && entry.lang) || "").toLowerCase();
        if (!mediaUrl(url, false) || !/^[a-z]{2,3}$/.test(lang)) continue;
        out.push({
            url: url,
            lang: lang,
            name: String(entry.label || lang).slice(0, 80),
            source: String(sourceName || "Add-on")
        });
    }
    return out;
}

function kitsuIdFrom(body) {
    var list = Array.isArray(body && body.included) ? body.included : [];
    for (var i = 0; i < list.length; i++) {
        if (list[i] && list[i].type === "anime" && /^\d+$/.test(String(list[i].id))) return String(list[i].id);
    }
    return "";
}

function playbackTracks(value) {
    if (!Array.isArray(value)) return [];
    var out = [];
    for (var i = 0; i < value.length && i < 128; i++) {
        var tr = value[i];
        if (!tr || (tr.type !== "audio" && tr.type !== "sub")) continue;
        if (typeof tr.id !== "number" || Math.floor(tr.id) !== tr.id || tr.id <= 0) continue;
        var lang = /^[a-z]{2,3}$/i.test(String(tr.lang || "")) ? String(tr.lang).toLowerCase() : "";
        out.push({ id: tr.id, type: tr.type, lang: lang, title: String(tr.title || "").slice(0, 48) });
    }
    return out;
}

function statusFrom(line) {
    var parts = String(line || "").split(" ");
    if (parts[0] !== "@@POS" || !/^\d/.test(parts[1] || "")) return null;
    return { position: Number(parts[1]), duration: Number(parts[2]) || 0, window: parts[3] === "yes" };
}

function watchKey(show, episode) {
    if (!show) return "";
    var base = String(show.kind || "media") + ":" + String(show.id || "");
    if (!episode) return base;
    return episode.season !== undefined
        ? base + ":" + episode.season + ":" + episode.episode
        : base + ":" + episode.episode;
}

function formatClock(seconds) {
    var total = Math.max(0, Math.floor(Number(seconds) || 0));
    var h = Math.floor(total / 3600);
    var m = Math.floor((total % 3600) / 60);
    var s = total % 60;
    var mm = m < 10 ? "0" + m : String(m);
    var ss = s < 10 ? "0" + s : String(s);
    return h > 0 ? h + ":" + mm + ":" + ss : m + ":" + ss;
}
