.pragma library

// Multi-profile state helpers, Netflix-style onboarding seeding, and on-device recommendation engine.

var KIDS_BLOCKED_GENRES = [
    "horror", "gore", "ecchi", "hentai", "erotica", "adult", "thriller", "crime", "war"
];

function createProfile(id, name, avatarGlyph, avatarColor, isKids, photoUrl, handle) {
    var safeName = String(name || "Profile").trim().slice(0, 32) || "Profile";
    var cleanHandle = String(handle || "").trim().replace(/^@+/, "").slice(0, 24);
    if (!cleanHandle) cleanHandle = safeName.toLowerCase().replace(/[^a-z0-9]+/g, "").slice(0, 18) || "viewer";
    return {
        id: String(id || ("p_" + Date.now())),
        name: safeName,
        handle: cleanHandle,
        avatarGlyph: String(avatarGlyph || "movie"),
        avatarColor: String(avatarColor || "crimson"),
        photoUrl: String(photoUrl || "").trim().slice(0, 1024),
        isKids: Boolean(isKids),
        preferredLang: "en",
        themeOverride: "",
        watchlist: {},
        watchProgress: {},
        readProgress: {},
        seenMarks: {},
        likes: {},
        history: [],
        channels: []
    };
}

function defaultStore() {
    var primary = createProfile("default", "Main", "person", "crimson", false, "", "main");
    return {
        schemaVersion: 2,
        activeId: primary.id,
        profiles: [primary]
    };
}

function parseStore(text) {
    var parsed;
    try { parsed = JSON.parse(String(text || "")); }
    catch (e) { return defaultStore(); }
    if (!parsed || typeof parsed !== "object" || !Array.isArray(parsed.profiles) || parsed.profiles.length === 0) {
        return defaultStore();
    }
    var list = [];
    for (var i = 0; i < parsed.profiles.length && i < 12; i++) {
        var p = parsed.profiles[i];
        if (!p || typeof p !== "object" || !p.id) continue;
        var base = createProfile(p.id, p.name, p.avatarGlyph, p.avatarColor, p.isKids, p.photoUrl, p.handle);
        base.preferredLang = typeof p.preferredLang === "string" ? p.preferredLang.slice(0, 8) : "en";
        base.themeOverride = typeof p.themeOverride === "string" ? p.themeOverride.slice(0, 32) : "";
        base.watchlist = (p.watchlist && typeof p.watchlist === "object" && !Array.isArray(p.watchlist)) ? p.watchlist : {};
        base.watchProgress = (p.watchProgress && typeof p.watchProgress === "object" && !Array.isArray(p.watchProgress)) ? p.watchProgress : {};
        base.readProgress = (p.readProgress && typeof p.readProgress === "object" && !Array.isArray(p.readProgress)) ? p.readProgress : {};
        base.seenMarks = (p.seenMarks && typeof p.seenMarks === "object" && !Array.isArray(p.seenMarks)) ? p.seenMarks : {};
        base.likes = (p.likes && typeof p.likes === "object" && !Array.isArray(p.likes)) ? p.likes : {};
        base.history = Array.isArray(p.history) ? p.history.slice(0, 200) : [];
        base.channels = Array.isArray(p.channels) ? p.channels.slice(0, 200) : [];
        list.push(base);
    }
    if (list.length === 0) return defaultStore();
    var activeId = String(parsed.activeId || list[0].id);
    var hasActive = false;
    for (var j = 0; j < list.length; j++) {
        if (list[j].id === activeId) { hasActive = true; break; }
    }
    return { schemaVersion: 2, activeId: hasActive ? activeId : list[0].id, profiles: list };
}

function itemKey(item) {
    if (!item) return "";
    return String(item.kind || "media") + ":" + String(item.id || "");
}

function allowedForProfile(profile, item) {
    if (!profile || !profile.isKids || !item) return true;
    if (item.isAdult) return false;
    var genres = Array.isArray(item.genres) ? item.genres : [];
    for (var i = 0; i < genres.length; i++) {
        var g = String(genres[i] || "").toLowerCase();
        for (var j = 0; j < KIDS_BLOCKED_GENRES.length; j++) {
            if (g.indexOf(KIDS_BLOCKED_GENRES[j]) !== -1) return false;
        }
    }
    return true;
}

function filterForProfile(profile, items) {
    if (!Array.isArray(items)) return [];
    if (!profile || !profile.isKids) return items;
    var out = [];
    for (var i = 0; i < items.length; i++) {
        if (allowedForProfile(profile, items[i])) out.push(items[i]);
    }
    return out;
}

// Seed a brand-new profile from Netflix-style onboarding picks (movies, series, anime, manga, books).
function applyOnboardingPicks(profile, pickedItems) {
    if (!profile || !Array.isArray(pickedItems)) return profile;
    var likes = Object.assign({}, profile.likes || {});
    var history = Array.isArray(profile.history) ? profile.history.slice() : [];
    var now = Date.now();
    for (var i = 0; i < pickedItems.length; i++) {
        var it = pickedItems[i];
        var k = itemKey(it);
        if (!k) continue;
        likes[k] = 1;
        history.unshift({ key: k, at: now - i * 1000, kind: it.kind || "movie", item: it });
    }
    return Object.assign({}, profile, { likes: likes, history: history.slice(0, 120) });
}

function buildTasteVector(profile, nowMs) {
    var now = nowMs || Date.now();
    var genres = {};
    var kinds = {};
    var creators = {};
    var decades = {};
    var watchedKeys = {};
    var signalCount = 0;

    function addWeight(map, key, weight) {
        if (!key) return;
        var norm = String(key).trim().toLowerCase();
        if (!norm) return;
        map[norm] = (map[norm] || 0) + weight;
    }

    function applyItem(item, weight) {
        if (!item || !weight) return;
        signalCount++;
        addWeight(kinds, item.kind, weight * 0.7);
        var gs = Array.isArray(item.genres) ? item.genres : [];
        for (var i = 0; i < gs.length; i++) addWeight(genres, gs[i], weight);
        var cs = [];
        if (Array.isArray(item.studios)) cs = cs.concat(item.studios);
        if (Array.isArray(item.director)) cs = cs.concat(item.director);
        if (Array.isArray(item.authors)) cs = cs.concat(item.authors);
        for (var j = 0; j < cs.length; j++) addWeight(creators, cs[j], weight * 0.8);
        var yr = parseInt(String(item.year || "").slice(0, 4), 10);
        if (yr >= 1950 && yr <= 2100) addWeight(decades, String(Math.floor(yr / 10) * 10), weight * 0.35);
    }

    if (!profile) return { genres: genres, kinds: kinds, creators: creators, decades: decades, watchedKeys: watchedKeys, signalCount: 0 };

    var wp = profile.watchProgress || {};
    for (var wk in wp) {
        var entry = wp[wk];
        if (!entry || !entry.item) continue;
        watchedKeys[itemKey(entry.item)] = true;
        var ratio = entry.duration > 0 ? Math.min(1, entry.position / entry.duration) : 0.4;
        var ageDays = Math.max(0, (now - (Number(entry.at) || now)) / 86400000);
        var decay = Math.exp(-ageDays / 30);
        applyItem(entry.item, (ratio >= 0.8 ? 3.0 : ratio >= 0.3 ? 1.5 : -0.35) * decay);
    }

    var rp = profile.readProgress || {};
    for (var rk in rp) {
        var rentry = rp[rk];
        if (!rentry || !rentry.item) continue;
        watchedKeys[itemKey(rentry.item)] = true;
        var rAgeDays = Math.max(0, (now - (Number(rentry.at) || now)) / 86400000);
        var rDecay = Math.exp(-rAgeDays / 30);
        var rRatio = rentry.total > 0 ? Math.min(1, (rentry.page + 1) / rentry.total) : 0.5;
        applyItem(rentry.item, (rRatio >= 0.5 ? 2.6 : 1.4) * rDecay);
    }

    var wl = profile.watchlist || {};
    for (var lk in wl) {
        if (wl[lk] && wl[lk].item) applyItem(wl[lk].item, 2.2);
    }

    var likes = profile.likes || {};
    var hist = Array.isArray(profile.history) ? profile.history : [];
    var histByKey = {};
    for (var h = 0; h < hist.length; h++) {
        if (hist[h] && hist[h].key && hist[h].item) histByKey[hist[h].key] = hist[h].item;
    }
    for (var ik in likes) {
        var val = Number(likes[ik]) || 0;
        var foundItem = histByKey[ik] || (wl[ik] ? wl[ik].item : null);
        if (foundItem) applyItem(foundItem, val > 0 ? 4.2 : -4.8);
    }

    return { genres: genres, kinds: kinds, creators: creators, decades: decades, watchedKeys: watchedKeys, signalCount: signalCount };
}

function scoreItem(vector, profile, item) {
    if (!item) return 0;
    var key = itemKey(item);
    var likes = (profile && profile.likes) ? profile.likes : {};
    if (likes[key] < 0) return -100;
    var baseScore = Number(item.score || 0);
    var quality = baseScore > 0 ? Math.min(10, baseScore) * 0.45 : 2.5;
    if (!vector || vector.signalCount === 0) return quality + (likes[key] > 0 ? 4.0 : 0);

    var raw = 0;
    var gs = Array.isArray(item.genres) ? item.genres : [];
    for (var i = 0; i < gs.length; i++) {
        var g = String(gs[i] || "").toLowerCase();
        if (vector.genres[g]) raw += vector.genres[g];
    }
    var kNorm = String(item.kind || "").toLowerCase();
    if (vector.kinds[kNorm]) raw += vector.kinds[kNorm] * 0.5;

    var cs = [];
    if (Array.isArray(item.studios)) cs = cs.concat(item.studios);
    if (Array.isArray(item.director)) cs = cs.concat(item.director);
    if (Array.isArray(item.authors)) cs = cs.concat(item.authors);
    for (var j = 0; j < cs.length; j++) {
        var c = String(cs[j] || "").toLowerCase();
        if (vector.creators[c]) raw += vector.creators[c] * 1.1;
    }
    var yr = parseInt(String(item.year || "").slice(0, 4), 10);
    if (yr >= 1950) {
        var dec = String(Math.floor(yr / 10) * 10);
        if (vector.decades[dec]) raw += vector.decades[dec];
    }
    if (likes[key] > 0) raw += 5.0;
    return raw + quality;
}

function matchPercent(vector, profile, item) {
    if (!item) return 0;
    var key = itemKey(item);
    if (profile && profile.likes && profile.likes[key] < 0) return 24;
    if (profile && profile.likes && profile.likes[key] > 0) return 99;
    var s = scoreItem(vector, profile, item);
    if (!vector || vector.signalCount === 0) {
        var q = Number(item.score || 7.2);
        return Math.max(68, Math.min(97, Math.round(55 + q * 4.2)));
    }
    var normalized = 1 / (1 + Math.exp(-(s - 3.5) / 5.5));
    return Math.max(58, Math.min(99, Math.round(56 + normalized * 43)));
}

function topGenres(vector, limit) {
    var max = limit || 3;
    var entries = [];
    if (!vector || !vector.genres) return entries;
    for (var g in vector.genres) {
        if (vector.genres[g] > 0.4) entries.push({ name: g, weight: vector.genres[g] });
    }
    entries.sort(function(a, b) { return b.weight - a.weight; });
    var out = [];
    for (var i = 0; i < entries.length && i < max; i++) {
        var name = entries[i].name;
        out.push(name.charAt(0).toUpperCase() + name.slice(1));
    }
    return out;
}

function rankRecommendations(profile, pool, limit, excludeWatched) {
    var filtered = filterForProfile(profile, pool || []);
    var vector = buildTasteVector(profile);
    var scored = [];
    var seen = {};
    for (var i = 0; i < filtered.length; i++) {
        var it = filtered[i];
        var k = itemKey(it);
        if (!k || seen[k]) continue;
        seen[k] = true;
        if (excludeWatched && vector.watchedKeys[k]) continue;
        var sc = scoreItem(vector, profile, it);
        if (sc <= -50) continue;
        scored.push({ item: it, score: sc });
    }
    scored.sort(function(a, b) { return b.score - a.score; });
    var max = limit || 20;
    var out = [];
    for (var j = 0; j < scored.length && j < max; j++) out.push(scored[j].item);
    return out;
}

function similarTo(profile, anchor, pool, limit) {
    if (!anchor || !Array.isArray(pool)) return [];
    var anchorKey = itemKey(anchor);
    var anchorGenres = {};
    var ag = Array.isArray(anchor.genres) ? anchor.genres : [];
    for (var i = 0; i < ag.length; i++) anchorGenres[String(ag[i]).toLowerCase()] = true;
    var filtered = filterForProfile(profile, pool);
    var scored = [];
    for (var j = 0; j < filtered.length; j++) {
        var it = filtered[j];
        if (itemKey(it) === anchorKey) continue;
        var overlap = 0;
        var gs = Array.isArray(it.genres) ? it.genres : [];
        for (var g = 0; g < gs.length; g++) {
            if (anchorGenres[String(gs[g]).toLowerCase()]) overlap += 2.5;
        }
        if (it.kind === anchor.kind) overlap += 1.0;
        if (overlap > 1.0) scored.push({ item: it, score: overlap + (Number(it.score || 0) * 0.2) });
    }
    scored.sort(function(a, b) { return b.score - a.score; });
    var out = [];
    var max = limit || 14;
    for (var k = 0; k < scored.length && k < max; k++) out.push(scored[k].item);
    return out;
}

// Build multiple "Because you watched/read X, we have..." personalized anchor rows across movies, series, anime, manga & books.
function buildBecauseRows(profile, pool, maxRows) {
    if (!profile || !Array.isArray(pool) || pool.length === 0) return [];
    var limit = maxRows || 2;
    var candidates = [];
    var seenCand = {};
    var addCandidate = function(it) {
        if (!it || !it.title || !Array.isArray(it.genres) || it.genres.length === 0) return;
        var k = itemKey(it);
        if (!k || seenCand[k]) return;
        seenCand[k] = true;
        candidates.push(it);
    };
    var hist = Array.isArray(profile.history) ? profile.history : [];
    for (var i = 0; i < hist.length; i++) addCandidate(hist[i] && hist[i].item);
    var wp = profile.watchProgress || {};
    for (var wk in wp) addCandidate(wp[wk] && wp[wk].item);
    var rp = profile.readProgress || {};
    for (var rk in rp) addCandidate(rp[rk] && rp[rk].item);
    var wl = profile.watchlist || {};
    for (var lk in wl) addCandidate(wl[lk] && wl[lk].item);

    // First pass: prefer distinct media kinds (e.g. one film/series + one anime/manga/book), then fill remaining slots.
    var anchors = [];
    var picked = {};
    var seenKind = {};
    for (var p = 0; p < candidates.length && anchors.length < limit; p++) {
        var c = candidates[p];
        if (!seenKind[c.kind]) {
            seenKind[c.kind] = true;
            picked[itemKey(c)] = true;
            anchors.push(c);
        }
    }
    for (var q = 0; q < candidates.length && anchors.length < limit; q++) {
        var c2 = candidates[q];
        var k2 = itemKey(c2);
        if (!picked[k2]) {
            picked[k2] = true;
            anchors.push(c2);
        }
    }

    var rows = [];
    for (var j = 0; j < anchors.length; j++) {
        var rel = similarTo(profile, anchors[j], pool, 14);
        if (rel.length >= 2) {
            rows.push({
                anchor: anchors[j],
                isRead: anchors[j].kind === "book" || anchors[j].kind === "manga",
                items: rel
            });
        }
    }
    return rows;
}

// Curated special Home sections driven by the active profile's vector.
function buildSpecialSections(profile, pool) {
    var filtered = filterForProfile(profile, pool || []);
    var vec = buildTasteVector(profile);
    var favs = topGenres(vec, 2);

    var binge = [];
    var reading = [];
    var genreSpotlight = [];
    var favGenreLower = favs.length > 0 ? favs[0].toLowerCase() : "";

    for (var i = 0; i < filtered.length; i++) {
        var it = filtered[i];
        if (!it) continue;
        if (it.kind === "series" || it.kind === "anime") binge.push(it);
        if (it.kind === "manga" || it.kind === "book") reading.push(it);
        if (favGenreLower && Array.isArray(it.genres)) {
            for (var g = 0; g < it.genres.length; g++) {
                if (String(it.genres[g]).toLowerCase() === favGenreLower) {
                    genreSpotlight.push(it);
                    break;
                }
            }
        }
    }

    return {
        favoriteGenreName: favs.length > 0 ? favs[0] : "",
        genreSpotlight: rankRecommendations(profile, genreSpotlight, 14, false),
        bingeNight: rankRecommendations(profile, binge, 14, false),
        readingLounge: rankRecommendations(profile, reading, 14, false)
    };
}
