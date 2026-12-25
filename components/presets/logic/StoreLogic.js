.pragma library

// File-level helpers of the presets folder: names, paths, the listing read from `find`.

var EXT = ".look.json";
var TRASH = ".trash";
var WORK = ".work";

function cleanFolder(name) {
    return String(name).replace(/[\/\\\u0000-\u001f]/g, " ").replace(/^[.\s]+/, "").replace(/\s+/g, " ").trim().slice(0, 60);
}

function validRoot(path) {
    return typeof path === "string" && path.charAt(0) === "/" && path.length > 1
        && path.split("/").indexOf("..") < 0 && path.split("/").indexOf(TRASH) < 0;
}

function baseName(rel) {
    return rel.slice(rel.lastIndexOf("/") + 1);
}

function stem(rel) {
    const base = baseName(rel);
    return base.slice(-EXT.length) === EXT ? base.slice(0, base.length - EXT.length) : base;
}

function folderOf(rel) {
    const i = rel.lastIndexOf("/");
    return i < 0 ? "" : rel.slice(0, i);
}

function relOf(root, file) {
    return file.indexOf(root + "/") === 0 ? file.slice(root.length + 1) : null;
}

function fileFor(root, folder, slug) {
    return root + "/" + (folder === "" ? "" : folder + "/") + slug + EXT;
}

function trashDest(root, stamp, rel) {
    return root + "/" + TRASH + "/" + stamp + "/" + rel;
}

// Lines of `find -printf "d\t%P\n" / "f\t%P\n"`: folders one level deep and presets one or two levels deep.
function parseListing(text) {
    const folders = [];
    const files = [];
    text.split("\n").forEach(function (line) {
        const tab = line.indexOf("\t");
        if (tab < 0)
            return;
        const kind = line.slice(0, tab);
        const rel = line.slice(tab + 1);
        if (rel === "")
            return;
        if (kind === "d" && rel.indexOf("/") < 0)
            folders.push(rel);
        else if (kind === "f" && rel.slice(-EXT.length) === EXT && rel.split("/").length <= 2)
            files.push(rel);
    });
    folders.sort(function (a, b) { return a.toLowerCase().localeCompare(b.toLowerCase()); });
    return { folders: folders, files: files };
}

function byName(a, b) {
    return a.name.toLowerCase().localeCompare(b.name.toLowerCase());
}

// The gallery's order: pinned presets first, then by name.
function byPinned(a, b) {
    return a.pinned !== b.pinned ? (a.pinned ? -1 : 1) : byName(a, b);
}

// Where a path inside the presets folder is after from was renamed or moved to to (a preset, or a folder holding it).
function followRel(rel, from, to) {
    if (rel === from)
        return to;
    return rel.indexOf(from + "/") === 0 ? to + rel.slice(from.length) : rel;
}

// The path of a file:// address, or "" for any other.
function pathOfUrl(url) {
    const text = String(url);
    if (text.indexOf("file:///") !== 0)
        return "";
    try { return decodeURIComponent(text.slice(7)); } catch (e) { return ""; }
}

// The family name in a look file as people know it.
function familyLabel(family) {
    const known = { ii: "Material", material: "Material", iris: "iRiS", waffle: "Waffle", waffles: "Waffle", nihil: "NiHiL" };
    return Object.prototype.hasOwnProperty.call(known, family) ? known[family] : family;
}

// The "made" stamp of a look as milliseconds, or NaN.
function madeMs(made) {
    return typeof made === "string" ? Date.parse(made) : NaN;
}

// Names a new file in folder must not take: the name and file stem of every preset read there, and the stem of every
// preset file listed there, also the ones that could not be read (a new file with that stem would overwrite them).
// except: the full path of a file that does not count (the one being renamed).
function takenNames(root, presets, files, folder, except) {
    const names = [];
    presets.forEach(function (p) {
        if (p.folder === folder && p.file !== except)
            names.push(p.name);
    });
    files.forEach(function (rel) {
        if (folderOf(rel) === folder && root + "/" + rel !== except)
            names.push(stem(rel));
    });
    return names;
}

// How a move with `mv -n` went: it answers 0 also when it skips an existing target, so the target is checked before
// and the source after. targetExisted: the target was there before (mv is not run then); sourceLeft: the source is
// still there after mv. "exists", "failed" or "ok".
function moveOutcome(targetExisted, code, sourceLeft) {
    if (targetExisted)
        return "exists";
    return code === 0 && !sourceLeft ? "ok" : "failed";
}

// What the list of presets shows when it has no rows to show: "reading", "failed" (the folder could not be read; the
// pane offers to try again), "empty" (no presets at all) or "emptyFolder"; "list" when there are rows.
function listState(loaded, failed, total, shown) {
    if (shown > 0)
        return "list";
    if (failed)
        return "failed";
    if (!loaded)
        return "reading";
    return total === 0 ? "empty" : "emptyFolder";
}

// The presets next() and random() choose from: the ones in folder ("" for every folder), by name.
function scopeOf(presets, folder) {
    return presets.filter(function (p) { return folder === "" || p.folder === folder; }).slice().sort(byName);
}

// The name after last in names (wrapping round), or the first when last is not there; "" when names is empty.
function nextName(names, last) {
    if (names.length === 0)
        return "";
    var key = String(last).toLowerCase();
    var at = -1;
    for (var i = 0; i < names.length; i += 1) {
        if (names[i].toLowerCase() === key)
            at = i;
    }
    return names[(at + 1) % names.length];
}

function previousName(names, last) {
    return nextName(names.slice().reverse(), last);
}

// A name of names picked with r (0 <= r < 1), never last again when there is another; "" when names is empty.
function randomName(names, last, r) {
    var key = String(last).toLowerCase();
    var pool = names.length > 1 ? names.filter(function (n) { return n.toLowerCase() !== key; }) : names;
    if (pool.length === 0)
        return "";
    return pool[Math.min(pool.length - 1, Math.floor(r * pool.length))];
}

// A path typed by the person: trimmed, with ~ for home. "" when it is not absolute then.
function expandPath(text, home) {
    var path = String(text).trim();
    if (path === "~" || path.indexOf("~/") === 0)
        path = home + path.slice(1);
    path = path.replace(/\/+$/, "");
    return path.charAt(0) === "/" ? path : "";
}

// The trash entries Presets makes are named by the time they were made, in milliseconds (13 digits). Only those are
// ever restored or deleted.
function isTrashStamp(name) {
    return /^[0-9]{13}$/.test(String(name));
}

// Lines of `find TRASH -mindepth 1 -maxdepth 3 -printf "%y\t%P\n"` as entries, newest first:
// { stamp, ms, files: [path inside the presets folder], dirs: [...] }. Anything not under a stamp is left out.
function parseTrash(text) {
    var byStamp = {};
    var order = [];
    String(text).split("\n").forEach(function (line) {
        var tab = line.indexOf("\t");
        if (tab < 0)
            return;
        var kind = line.slice(0, tab);
        var parts = line.slice(tab + 1).split("/");
        if (!isTrashStamp(parts[0]) || parts.some(function (p) { return p === "" || p === ".."; }))
            return;
        if (!Object.prototype.hasOwnProperty.call(byStamp, parts[0])) {
            byStamp[parts[0]] = { stamp: parts[0], ms: Number(parts[0]), files: [], dirs: [] };
            order.push(parts[0]);
        }
        if (parts.length === 1)
            return;
        var rel = parts.slice(1).join("/");
        if (kind === "f" && rel.slice(-EXT.length) === EXT)
            byStamp[parts[0]].files.push(rel);
        else if (kind === "d")
            byStamp[parts[0]].dirs.push(rel);
    });
    return order.map(function (s) { return byStamp[s]; }).sort(function (a, b) { return b.ms - a.ms; });
}

function firstLine(text) {
    const lines = String(text).split("\n").map(function (l) { return l.trim(); }).filter(function (l) { return l !== ""; });
    return lines.length > 0 ? lines[0] : "";
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { EXT, TRASH, WORK, cleanFolder, validRoot, baseName, stem, folderOf, relOf, fileFor, trashDest, parseListing, byName, byPinned, followRel, pathOfUrl, previousName, familyLabel, madeMs, takenNames, moveOutcome, listState, scopeOf, nextName, randomName, expandPath, isTrashStamp, parseTrash, firstLine };
