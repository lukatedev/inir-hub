import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

function loadQmlJs(relPath) {
    const abs = path.resolve(relPath);
    const code = fs.readFileSync(abs, "utf8").replace(/^\.pragma\s+library\s*\n/, "");
    const sandbox = {};
    vm.createContext(sandbox);
    vm.runInContext(code, sandbox, { filename: abs });
    return sandbox;
}

const ProfileEngine = loadQmlJs("components/media-corner/logic/ProfileEngine.js");
const StreamsLogic = loadQmlJs("components/media-corner/logic/StreamsLogic.js");
const SourceLogic = loadQmlJs("components/media-corner/logic/SourceLogic.js");
const SubtitleParser = loadQmlJs("components/media-corner/logic/SubtitleParser.js");

// 1. Multi-profile & recommendation algorithm tests
const p1 = ProfileEngine.createProfile("p1", "Alex", "movie", "crimson", false);
const kids = ProfileEngine.createProfile("p2", "Kids", "face", "emerald", true);

const scifi = { id: "tt1", kind: "movie", title: "Interstellar", genres: ["Sci-Fi", "Drama"], score: 8.7, year: "2014" };
const horror = { id: "tt2", kind: "movie", title: "Nightmare", genres: ["Horror"], score: 7.4, year: "2020" };
const scifi2 = { id: "tt3", kind: "movie", title: "Arrival", genres: ["Sci-Fi", "Drama"], score: 8.1, year: "2016" };
const comedy = { id: "tt4", kind: "movie", title: "Paddington", genres: ["Family", "Comedy"], score: 8.0, year: "2017" };

// Kids profile filters out Horror
assert.equal(ProfileEngine.allowedForProfile(kids, horror), false);
assert.equal(ProfileEngine.allowedForProfile(kids, comedy), true);

// Watching & liking Sci-Fi boosts Sci-Fi recommendations
p1.watchProgress["movie:tt1"] = { position: 6000, duration: 6400, at: Date.now(), item: scifi };
p1.likes["movie:tt1"] = 1;
const vec = ProfileEngine.buildTasteVector(p1, Date.now());
assert.ok(ProfileEngine.scoreItem(vec, p1, scifi2) > ProfileEngine.scoreItem(vec, p1, comedy));
assert.ok(ProfileEngine.matchPercent(vec, p1, scifi2) >= 75);
const ranked = ProfileEngine.rankRecommendations(p1, [comedy, scifi2, scifi], 5, true);
assert.equal(ranked[0].id, "tt3");

// 1b. Cross-media "Because you watched/read" & special sections
const manga1 = { id: "mg1", kind: "manga", title: "Blame!", genres: ["Sci-Fi", "Action"], score: 8.6, year: "1998" };
const manga2 = { id: "mg2", kind: "manga", title: "Akira", genres: ["Sci-Fi", "Action"], score: 8.8, year: "1982" };
const book1 = { id: "bk1", kind: "book", title: "Dune", genres: ["Sci-Fi", "Adventure"], score: 8.9, year: "1965" };
const anime1 = { id: "an1", kind: "anime", title: "Steins;Gate", genres: ["Sci-Fi", "Thriller"], score: 9.1, year: "2011" };
p1.history = [
    { key: "movie:tt1", at: Date.now(), kind: "movie", item: scifi },
    { key: "manga:mg1", at: Date.now() - 1000, kind: "manga", item: manga1 }
];
const fullPool = [scifi, scifi2, comedy, manga1, manga2, book1, anime1];
const becauseRows = ProfileEngine.buildBecauseRows(p1, fullPool, 2);
assert.equal(becauseRows.length, 2);
assert.equal(becauseRows[0].isRead, false);
assert.equal(becauseRows[1].isRead, true);
assert.ok(becauseRows[0].items.length >= 2);
const specials = ProfileEngine.buildSpecialSections(p1, fullPool);
assert.equal(specials.favoriteGenreName, "Sci-fi");
assert.ok(specials.genreSpotlight.length >= 3);
assert.ok(specials.bingeNight.some(it => it.id === "an1"));
assert.ok(specials.readingLounge.some(it => it.id === "bk1" || it.id === "mg2"));

// 2. StreamsLogic SSRF protection & Stremio paths
assert.equal(StreamsLogic.mediaUrl("https://cdn.example.com/video.mp4", false), true);
assert.equal(StreamsLogic.mediaUrl("https://127.0.0.1/video.mp4", false), false);
assert.equal(StreamsLogic.mediaUrl("https://192.168.1.10/video.mp4", false), false);
assert.equal(StreamsLogic.mediaUrl("https://[::1]/video.mp4", false), false);
assert.equal(StreamsLogic.mediaUrl("http://cdn.example.com/video.mp4", false), false);
assert.equal(StreamsLogic.mediaUrl("file:///home/user/movie.mp4", true), true);
assert.equal(StreamsLogic.mediaUrl("file:///home/user/../etc/passwd", true), false);
assert.equal(StreamsLogic.formatClock(3665), "1:01:05");

// 3. SourceLogic validation
assert.ok(SourceLogic.normalizeSource({ type: "stremio", name: "Addon", url: "https://addon.example.com/manifest.json" }));
assert.equal(SourceLogic.normalizeSource({ type: "stremio", name: "Bad", url: "http://addon.example.com/manifest.json" }), null);
assert.ok(SourceLogic.normalizeSource({ type: "opds", name: "Komga", url: "http://192.168.1.5:25600/opds/v1.2/catalog", allowLocal: true }));
assert.equal(SourceLogic.normalizeSource({ type: "local-folder", name: "Bad", path: "/home/../etc" }), null);

// 4. SubtitleParser SRT & VTT
const srt = "1\n00:00:01,000 --> 00:00:04,500\n<i>Hello</i> world\n\n2\n00:00:05,000 --> 00:00:08,000\nSecond line\n";
const cues = SubtitleParser.parse(srt);
assert.equal(cues.length, 2);
assert.equal(SubtitleParser.activeCue(cues, 2.0, 0), "Hello world");
assert.equal(SubtitleParser.activeCue(cues, 4.8, 0), "");
assert.equal(SubtitleParser.activeCue(cues, 6.0, 0), "Second line");

console.log("All Media Corner JS logic tests passed.");
