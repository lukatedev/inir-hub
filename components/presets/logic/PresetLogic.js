.pragma library

var GROUPS = [
    { id: "family", label: "Shell family", paths: [], special: "family" },
    { id: "bar", label: "Bar", paths: ["material.bar", "iris.bar", "waffles.bar"] },
    { id: "theme", label: "Theme", paths: [
        "appearance.theme", "appearance.palette", "appearance.customTheme",
        "appearance.wallpaperTheming", "iris.appearance"
    ] },
    { id: "typography", label: "Typography", paths: ["appearance.typography"] },
    { id: "icons", label: "Icons", paths: ["iris.pieces.icons"] },
    { id: "wallpaper", label: "Wallpaper", paths: ["background"], special: "wallpaper" },
    { id: "dock", label: "Dock", paths: ["material.dock", "iris.dock"] },
    { id: "surfaces", label: "Surfaces", paths: [
        "iris.widgets", "iris.surround", "material.settingsUi", "waffles.theming", "waffles.background"
    ] },
    { id: "panels", label: "Panels", paths: [
        "material.sidebar", "material.notifications", "iris.sidebars", "iris.bubbles",
        "iris.controlCenter", "iris.notifications", "iris.lock", "waffles.taskView",
        "waffles.notifications", "lock"
    ] }
];

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

function ownValue(object, key) {
    if (isObject(object) && Object.prototype.hasOwnProperty.call(object, key))
        return object[key];
    return undefined;
}

function readPath(object, parts) {
    return parts.reduce(ownValue, object);
}

function copyGroup(target, source, group) {
    if (group.special) {
        const value = ownValue(source, group.special);
        if (value !== undefined)
            target[group.special] = JSON.parse(JSON.stringify(value));
    }

    for (const path of group.paths) {
        const parts = path.split(".");
        const value = readPath(ownValue(source, "config"), parts);
        if (value === undefined)
            continue;

        let parent = target.config;
        const key = parts.pop();
        for (const part of parts) {
            if (!Object.prototype.hasOwnProperty.call(parent, part))
                parent[part] = {};
            parent = parent[part];
        }
        parent[key] = JSON.parse(JSON.stringify(value));
    }
}

// What Presets adds to a look file for itself: the colours its card is drawn with, and whether it is pinned.
const EXTRAS = ["presetSwatch", "presetPinned"];

function carryExtras(target, source) {
    EXTRAS.forEach(key => {
        const value = ownValue(source, key);
        if (value !== undefined)
            target[key] = value;
    });
    return target;
}

function filterLook(look, groupIds) {
    const result = carryExtras({ inirLook: look.inirLook, made: look.made, config: {}, presetGroups: groupIds.slice() }, look);
    for (const group of GROUPS) {
        if (groupIds.includes(group.id))
            copyGroup(result, look, group);
    }
    return withKept(result, keptPaths(look).filter(text => {
        const index = groupIndexOf(text);
        return index >= 0 && groupIds.includes(GROUPS[index].id);
    }));
}

function countSettings(value) {
    if (isObject(value))
        return Object.keys(value).reduce((count, key) => count + countSettings(value[key]), 0);
    // Arrays are whole setting values in a look file.
    return value === undefined ? 0 : 1;
}

function hasWallpaper(look) {
    const path = ownValue(ownValue(look, "wallpaper"), "path");
    return typeof path === "string" && path.length > 0;
}

function familyOf(look) {
    const family = ownValue(look, "family");
    return typeof family === "string" && family.length > 0 ? family : null;
}

function groupsPresent(look) {
    const config = ownValue(look, "config");
    return GROUPS.filter(group => {
        if (group.special === "family" && familyOf(look) !== null)
            return true;
        if (group.special === "wallpaper" && hasWallpaper(look))
            return true;
        return group.paths.some(path => countSettings(readPath(config, path.split("."))) > 0);
    }).map(group => group.id);
}

function summarize(look) {
    return {
        family: familyOf(look),
        groups: groupsPresent(look),
        settings: countSettings(ownValue(look, "config")),
        hasWallpaper: hasWallpaper(look)
    };
}

function mergeUpdate(oldPreset, currentLook, groupIds) {
    const oldGroups = groupsPresent(oldPreset);
    const savedGroups = ownValue(oldPreset, "presetGroups");
    const result = carryExtras({ inirLook: currentLook.inirLook, made: currentLook.made, config: {}, presetGroups: [] }, oldPreset);
    for (const group of GROUPS) {
        const recapture = groupIds.includes(group.id);
        copyGroup(result, recapture ? currentLook : oldPreset, group);
        if (recapture || oldGroups.includes(group.id) || (Array.isArray(savedGroups) && savedGroups.includes(group.id)))
            result.presetGroups.push(group.id);
    }
    // Settings removed with quick edit stay removed: a recaptured group does not bring them back.
    const kept = keptPaths(oldPreset);
    kept.forEach(text => deletePath(result.config, text.split(".")));
    return withKept(result, kept);
}

// The settings removed with quick edit: dotted paths under config that an apply leaves as they are on the desktop.
function keptPaths(preset) {
    const kept = ownValue(preset, "presetKeep");
    if (!Array.isArray(kept))
        return [];
    return kept.filter((text, index) => typeof text === "string" && text !== "" && kept.indexOf(text) === index);
}

// preset with its presetKeep set to paths; the field is left out when the list is empty, as in presets of 1.0.0.
function withKept(preset, paths) {
    if (paths.length > 0)
        preset.presetKeep = paths.slice().sort();
    else
        delete preset.presetKeep;
    return preset;
}

// Deletes one setting under config and the parents it leaves empty; true when it was there.
function deletePath(config, path) {
    if (path.length === 0 || !isObject(config))
        return false;
    const chain = [config];
    for (const key of path.slice(0, -1)) {
        const next = ownValue(chain[chain.length - 1], key);
        if (!isObject(next))
            return false;
        chain.push(next);
    }
    const last = path[path.length - 1];
    if (!Object.prototype.hasOwnProperty.call(chain[chain.length - 1], last))
        return false;
    delete chain[chain.length - 1][last];
    for (let i = chain.length - 1; i > 0 && Object.keys(chain[i]).length === 0; i -= 1)
        delete chain[i - 1][path[i - 1]];
    return true;
}

// The current look with the preset's groups laid over it; everything else stays as it is now. A group is applied whole:
// a setting it lacks goes back to inir's default (look files hold only settings that differ from the defaults), except
// the settings in presetKeep, which keep their current value. groupIds, when given, limits the apply to those of the
// preset's groups.
function overlay(currentLook, preset, groupIds) {
    const result = JSON.parse(JSON.stringify(currentLook));
    delete result.presetName;
    delete result.presetKeep;
    EXTRAS.forEach(key => delete result[key]);
    if (!isObject(result.config))
        result.config = {};
    const saved = ownValue(preset, "presetGroups");
    const ids = Array.isArray(saved) && Array.isArray(groupIds) ? saved.filter(id => groupIds.includes(id)) : saved;
    for (const group of GROUPS) {
        if (!Array.isArray(ids) || !ids.includes(group.id))
            continue;
        if (group.special) {
            const value = ownValue(preset, group.special);
            if (value !== undefined)
                result[group.special] = JSON.parse(JSON.stringify(value));
            else
                delete result[group.special];
        }
        for (const path of group.paths) {
            const parts = path.split(".");
            const key = parts.pop();
            const value = readPath(ownValue(preset, "config"), parts.concat(key));
            let parent = result.config;
            for (const part of parts) {
                if (!isObject(ownValue(parent, part))) {
                    if (value === undefined) { parent = null; break; }
                    parent[part] = {};
                }
                parent = parent[part];
            }
            if (parent === null)
                continue;
            if (value === undefined)
                delete parent[key];
            else
                parent[key] = JSON.parse(JSON.stringify(value));
        }
    }
    keptPaths(preset).forEach(text => {
        const parts = text.split(".");
        const value = readPath(ownValue(currentLook, "config"), parts);
        if (value === undefined) {
            deletePath(result.config, parts);
            return;
        }
        const key = parts.pop();
        let parent = result.config;
        for (const part of parts) {
            if (!isObject(ownValue(parent, part)))
                parent[part] = {};
            parent = parent[part];
        }
        parent[key] = JSON.parse(JSON.stringify(value));
    });
    return result;
}

function cloneValue(value) {
    return JSON.parse(JSON.stringify(value));
}

// The id of the group a dotted config path belongs to, or "".
function groupOf(text) {
    const index = groupIndexOf(text);
    return index < 0 ? "" : GROUPS[index].id;
}

function groupIndexOf(text) {
    for (let i = 0; i < GROUPS.length; i += 1) {
        if (GROUPS[i].paths.some(p => text === p || text.indexOf(p + ".") === 0))
            return i;
    }
    return -1;
}

// Every setting of the preset's config as one row: path (keys under config), dotted text, group id, kind, value.
// shown is the text of a value that cannot be edited here (arrays, null).
function flatten(preset) {
    const rows = [];
    const walk = (node, path) => {
        if (isObject(node)) {
            Object.keys(node).forEach(key => walk(node[key], path.concat([key])));
            return;
        }
        if (node === undefined)
            return;
        const text = path.join(".");
        const index = groupIndexOf(text);
        const kind = typeof node === "boolean" ? "bool" : typeof node === "number" ? "number" : typeof node === "string" ? "string" : "json";
        rows.push({
            path: path, text: text, group: index < 0 ? "" : GROUPS[index].id, kind: kind, value: node,
            shown: kind === "json" ? JSON.stringify(node) : "", order: index < 0 ? GROUPS.length : index
        });
    };
    walk(ownValue(preset, "config"), []);
    rows.sort((a, b) => a.order !== b.order ? a.order - b.order : a.text < b.text ? -1 : a.text > b.text ? 1 : 0);
    return rows.map(row => ({ path: row.path, text: row.text, group: row.group, kind: row.kind, value: row.value, shown: row.shown }));
}

// A copy of the preset with one config setting set (parents are made when missing); it leaves presetKeep.
function setValue(preset, path, value) {
    const result = withKept(cloneValue(preset), keptPaths(preset).filter(text => text !== path.join(".")));
    if (path.length === 0)
        return result;
    if (!isObject(result.config))
        result.config = {};
    let parent = result.config;
    for (const key of path.slice(0, -1)) {
        if (!isObject(ownValue(parent, key)))
            parent[key] = {};
        parent = parent[key];
    }
    parent[path[path.length - 1]] = value === undefined ? value : cloneValue(value);
    return result;
}

// A copy of the preset without one config setting (parents left empty are removed too). The path goes to presetKeep,
// so applying the preset leaves that setting as it is on the desktop instead of resetting it to the default.
function removeValue(preset, path) {
    const result = cloneValue(preset);
    if (!deletePath(ownValue(result, "config"), path))
        return result;
    return withKept(result, keptPaths(result).concat([path.join(".")]));
}

// A copy of the preset that no longer keeps path as it is: it takes the value the current look has, or (when the
// current look leaves it at the default) drops it from presetKeep so applying resets it to the default again.
function bringBack(preset, path, currentLook) {
    const value = readPath(ownValue(currentLook, "config"), path);
    if (value !== undefined)
        return setValue(preset, path, value);
    const text = path.join(".");
    return withKept(cloneValue(preset), keptPaths(preset).filter(t => t !== text));
}

// The preset with Quick edit's changes made, by dotted path: { path, value } sets, { path, removed } keeps the setting
// as it is on the desktop, { path, back } brings a kept one back from currentLook (needed only then).
function applyEdits(preset, edits, currentLook) {
    let out = preset;
    Object.keys(edits).sort().forEach(text => {
        const e = edits[text];
        if (e.removed)
            out = removeValue(out, e.path);
        else if (e.back)
            out = bringBack(out, e.path, currentLook);
        else
            out = setValue(out, e.path, e.value);
    });
    return out;
}

// A look file someone gives Presets, made into a preset: its groups (presetGroups when it has them, else the groups
// it holds) and a name (presetName, the name inir look export --name gave it, or fallback). null when it is not a
// look file or holds none of the groups.
function importLook(text, fallback) {
    const look = parsePreset(text);
    if (look === null)
        return null;
    const known = GROUPS.map(g => g.id);
    const saved = ownValue(look, "presetGroups");
    const groups = Array.isArray(saved) ? saved.filter(id => known.includes(id)) : groupsPresent(look);
    if (groups.length === 0)
        return null;
    const out = filterLook(look, groups);
    delete out.presetPinned;
    const named = [ownValue(look, "presetName"), ownValue(look, "name")].find(n => typeof n === "string" && n.trim() !== "");
    out.presetName = named !== undefined ? named.trim() : (String(fallback).trim() || "Preset");
    return out;
}

function slug(name) {
    return name.normalize("NFKD").replace(/[\u0300-\u036f]/g, "")
        .toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "preset";
}

function uniqueName(name, existingNames) {
    const base = name.trim() || "Preset";
    const used = new Set(existingNames.map(slug));
    let candidate = base;
    for (let suffix = 2; used.has(slug(candidate)); suffix += 1)
        candidate = `${base} (${suffix})`;
    return candidate;
}

function parsePreset(text) {
    if (typeof text !== "string")
        return null;

    try {
        const look = JSON.parse(text);
        const version = ownValue(look, "inirLook");
        if (Number.isInteger(version) && version > 0 && isObject(ownValue(look, "config")))
            return look;
    } catch (error) {
        return null;
    }
    return null;
}

// What applying the preset would change on the desktop: { text, group, from, to } per setting, undefined for inir's
// default. text is the dotted path under config, or "family" or "wallpaper". An empty list means it is on now.
function changes(currentLook, preset, groupIds, withWallpaper) {
    const target = overlay(currentLook, preset, groupIds);
    const rows = [];
    const family = familyOf(target);
    if (family !== null && family !== familyOf(currentLook))
        rows.push({ text: "family", group: "family", from: familyOf(currentLook) ?? undefined, to: family });
    const now = wallpaperOf(currentLook);
    const next = wallpaperOf(target);
    if (withWallpaper && next !== "" && next !== now)
        rows.push({ text: "wallpaper", group: "wallpaper", from: now || undefined, to: next });
    const before = {};
    flatten(currentLook).forEach(row => before[row.text] = row);
    // Not delete before[…]: Qt's engine can still list deleted keys of a big object.
    const kept = new Set();
    flatten(target).forEach(row => {
        const old = ownValue(before, row.text);
        kept.add(row.text);
        if (old === undefined || JSON.stringify(old.value) !== JSON.stringify(row.value))
            rows.push({ text: row.text, group: row.group, from: old === undefined ? undefined : old.value, to: row.value });
    });
    Object.keys(before).filter(text => !kept.has(text)).forEach(text => rows.push({ text: text, group: before[text].group, from: before[text].value, to: undefined }));
    return rows;
}

function countByGroup(rows) {
    const counts = {};
    rows.forEach(row => counts[row.group] = (counts[row.group] ?? 0) + 1);
    return counts;
}

function wallpaperOf(look) {
    return hasWallpaper(look) ? look.wallpaper.path : "";
}

// The six colours a card is drawn with, from a Material palette ({ m3primary: ... }); null unless all six are colours.
const SWATCH = { back: "m3background", surface: "m3surfaceContainer", text: "m3onSurface", accent: "m3primary", second: "m3secondary", third: "m3tertiary" };

function checkedSwatch(pick) {
    const out = {};
    const whole = Object.keys(SWATCH).every(key => {
        const value = pick(key);
        out[key] = String(value);
        return value !== undefined && value !== null && /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(out[key]);
    });
    return whole ? out : null;
}
function swatchFrom(palette) {
    return palette ? checkedSwatch(key => palette[SWATCH[key]]) : null;
}
function savedSwatch(preset) {
    const saved = ownValue(preset, "presetSwatch");
    return isObject(saved) ? checkedSwatch(key => ownValue(saved, key)) : null;
}

const OPPOSITE = { top: "bottom", bottom: "top", left: "right", right: "left" };

// Where the preset puts the bar and the dock, for its miniature: an edge, or "" for none.
function edges(preset) {
    const config = ownValue(preset, "config");
    const read = (text, fallback) => readPath(config, text.split(".")) ?? fallback;
    const family = familyOf(preset);
    if (family === "iris") {
        const bar = OPPOSITE[read("iris.bar.position", "top")] ? read("iris.bar.position", "top") : "top";
        const dock = read("iris.dock.position", "auto");
        return { bar: bar, dock: read("iris.dock.enable", true) ? (OPPOSITE[dock] ? dock : OPPOSITE[bar]) : "" };
    }
    if (family === "waffle")
        return { bar: read("waffles.bar.bottom", true) ? "bottom" : "top", dock: "" };
    if (family === "ii") {
        const far = read("material.bar.bottom", false) === true;
        const bar = read("material.bar.vertical", false) === true ? (far ? "right" : "left") : (far ? "bottom" : "top");
        const dock = read("material.dock.position", "bottom");
        return { bar: bar, dock: read("material.dock.enable", false) === true ? (OPPOSITE[dock] ? dock : "bottom") : "" };
    }
    return { bar: "top", dock: "" };
}

// A copy to give away: every setting that names a file under home is removed (applying it leaves that setting as the
// other person has it), and so is a wallpaper kept there. left lists what was removed.
function shareable(preset, home) {
    const left = [];
    let out = cloneValue(preset);
    delete out.presetPinned;
    const mine = value => home !== "" && JSON.stringify(value).indexOf(home) >= 0;
    if (mine(wallpaperOf(out))) {
        delete out.wallpaper;
        left.push("wallpaper");
    }
    flatten(out).filter(row => mine(row.value)).forEach(row => {
        out = removeValue(out, row.path);
        left.push(row.text);
    });
    return { preset: out, left: left };
}

// The font families the preset asks for.
function fontsOf(preset) {
    const type = readPath(ownValue(preset, "config"), ["appearance", "typography"]);
    return Object.keys(isObject(type) ? type : {}).filter(key => /Font$/.test(key) && typeof type[key] === "string" && type[key] !== "")
        .map(key => type[key]).filter((name, index, all) => all.indexOf(name) === index);
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { changes, countByGroup, wallpaperOf, swatchFrom, savedSwatch, edges, shareable, fontsOf, GROUPS, filterLook, groupsPresent, summarize, mergeUpdate, keptPaths, overlay, flatten, setValue, removeValue, bringBack, applyEdits, groupOf, slug, uniqueName, parsePreset, importLook };
