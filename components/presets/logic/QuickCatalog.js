.pragma library

// The settings Quick edit shows by name: path under config, control, words and range. Labels and hints are English
// keys the views pass through Translation.tr. Every other setting gets a label made from its path (labelFor).

var SECTIONS = [
    { id: "colours", label: "Theme and colours" },
    { id: "style", label: "Style" },
    { id: "typography", label: "Typography" },
    { id: "bar", label: "Bar" },
    { id: "dock", label: "Dock" },
    { id: "surfaces", label: "Surfaces" },
    { id: "panels", label: "Panels" },
    { id: "wallpaper", label: "Wallpaper" }
];

var EDGES = [["top", "Top"], ["bottom", "Bottom"], ["left", "Left"], ["right", "Right"]];
var SHAPES = [["auto", "Auto"], ["round", "Round"], ["squircle", "Squircle"], ["square", "Square"]];

function choice(list) {
    return list.map(function (o) { return { value: o[0], label: o[1] }; });
}

// kind: switch, range (min, max, step, unit), number (unit), choice (options), colour, font, text. fallback: the value
// inir uses when the preset does not hold the setting.
var CATALOG = [
    { path: "appearance.theme", kind: "text", label: "Colour theme", hint: "The palette your shell and apps wear.", section: "colours", fallback: "auto" },
    { path: "appearance.palette.accentColor", kind: "colour", label: "Accent colour", hint: "Empty takes it from the wallpaper.", section: "colours", fallback: "" },
    { path: "appearance.customTheme.darkmode", kind: "switch", label: "Dark mode", section: "colours", fallback: true },
    { path: "appearance.customTheme.m3primary", kind: "colour", label: "Primary colour", section: "colours" },
    { path: "appearance.customTheme.m3secondary", kind: "colour", label: "Secondary colour", section: "colours" },
    { path: "appearance.customTheme.m3tertiary", kind: "colour", label: "Tertiary colour", section: "colours" },
    { path: "appearance.customTheme.m3background", kind: "colour", label: "Background colour", section: "colours" },
    { path: "appearance.wallpaperTheming.autoDarkLightMode", kind: "switch", label: "Light or dark from the wallpaper", hint: "With Auto, bright wallpapers pick light and dark ones pick dark.", section: "colours", fallback: false },
    { path: "appearance.wallpaperTheming.enableAppsAndShell", kind: "switch", label: "GTK and KDE apps", hint: "They wear the shell's colours, made again for each wallpaper.", section: "colours", fallback: true },
    { path: "appearance.wallpaperTheming.enableTerminal", kind: "switch", label: "Terminals", hint: "They wear the shell's colours too.", section: "colours", fallback: true },
    { path: "iris.appearance.scheme", kind: "choice", label: "Scheme", section: "colours", fallback: "auto", options: choice([["auto", "Auto"], ["dark", "Dark mode"], ["ink", "Ink"], ["light", "Light mode"]]) },
    { path: "iris.appearance.accent", kind: "choice", label: "System accent", hint: "What your apps wear, and what marks the chosen thing.", section: "colours", fallback: "blue", options: choice([["blue", "Blue"], ["mint", "Mint"], ["rose", "Rose"], ["lilac", "Lilac"], ["theme", "Theme"], ["wallpaper", "Wallpaper"], ["custom", "Custom"]]) },
    { path: "iris.appearance.highlight", kind: "choice", label: "Highlight", hint: "The glanced detail: clock separator, day number, timers.", section: "colours", fallback: "orange", options: choice([["orange", "Orange"], ["yellow", "Yellow"], ["red", "Red"], ["pink", "Pink"], ["green", "Green"], ["accent", "Accent"], ["theme", "Theme"], ["wallpaper", "Wallpaper"], ["custom", "Custom"]]) },
    { path: "iris.appearance.followTheme", kind: "switch", label: "Match the shell", hint: "The shell takes the theme's accent, highlight and material too.", section: "colours", fallback: true },
    { path: "iris.appearance.theme.surface", kind: "choice", label: "Material", hint: "What every surface is made of.", section: "colours", fallback: "black", options: choice([["black", "Black"], ["graphite", "Graphite"], ["midnight", "Midnight"], ["wallpaper", "Wallpaper"], ["theme", "Theme"]]) },
    { path: "iris.appearance.tint", kind: "range", label: "Wallpaper tint", hint: "How much wallpaper colour the black carries.", section: "colours", fallback: 0, min: 0, max: 100, step: 5, unit: "%" },
    { path: "iris.appearance.theme.contrast", kind: "range", label: "Contrast", hint: "Secondary and quiet text.", section: "colours", fallback: 100, min: 60, max: 150, step: 5, unit: "%" },
    { path: "iris.appearance.look", kind: "choice", label: "Look", hint: "How controls are made and what marks the chosen thing.", section: "style", fallback: "apple", options: choice([["apple", "Apple"], ["nothing", "Nothing OS"], ["synth", "Synth"], ["gel", "Gel"], ["prism", "Prism"]]) },
    { path: "iris.appearance.texture", kind: "choice", label: "Texture", hint: "How surfaces are drawn.", section: "style", fallback: "flat", options: choice([["flat", "Flat"], ["solid", "Ricelin"], ["aurora", "Aurora"], ["angel", "Angel"], ["regalia", "Regalia"], ["afterglow", "Afterglow"], ["leak", "Light leak"], ["streak", "Light streak"]]) },
    { path: "iris.appearance.glass.mode", kind: "choice", label: "Glass", hint: "Glass blurs the wallpaper.", section: "style", fallback: "off", options: choice([["off", "Off"], ["wallpaper", "Glass"], ["compositor", "Blur"]]) },
    { path: "iris.appearance.density", kind: "range", label: "Spacing", hint: "Padding, gaps and control sizes.", section: "style", fallback: 1, min: 0.8, max: 1.35, step: 0.05, unit: "×" },
    { path: "iris.appearance.expandedRadius", kind: "range", label: "Base corners", hint: "Corners of panels, buttons and fields that don't set their own.", section: "style", fallback: 22, min: 16, max: 40, step: 1, unit: "px" },
    { path: "iris.appearance.theme.shape", kind: "range", label: "Corners", hint: "Every radius in the family.", section: "style", fallback: 100, min: 30, max: 160, step: 5, unit: "%" },
    { path: "iris.appearance.motion", kind: "switch", label: "Animations", section: "style", fallback: true },
    { path: "iris.appearance.icons.style", kind: "choice", label: "Icon pack", section: "style", fallback: "glyph", options: choice([["glyph", "Glyph"], ["iris", "iRiS"], ["tile", "Tiles"]]) },
    { path: "iris.appearance.icons.glyphs", kind: "choice", label: "Glyphs", hint: "The set every glyph is drawn from.", section: "style", fallback: "rounded", options: choice([["rounded", "Rounded"], ["standard", "Standard"], ["sharp", "Sharp"]]) },
    { path: "appearance.typography.mainFont", kind: "font", label: "Main font", section: "typography", fallback: "Google Sans Flex" },
    { path: "appearance.typography.titleFont", kind: "font", label: "Title font", section: "typography", fallback: "Gabarito" },
    { path: "appearance.typography.monospaceFont", kind: "font", label: "Monospace font", section: "typography", fallback: "JetBrainsMono Nerd Font" },
    { path: "appearance.typography.sizeScale", kind: "range", label: "Text size", section: "typography", fallback: 1, min: 0.8, max: 1.5, step: 0.05, unit: "×" },
    { path: "iris.appearance.fontFamily", kind: "font", label: "Text", hint: "Labels, rows and everything you read.", section: "typography", fallback: "" },
    { path: "iris.appearance.titleFontFamily", kind: "font", label: "Titles", hint: "Page titles and card heads.", section: "typography", fallback: "" },
    { path: "iris.appearance.numbersFontFamily", kind: "font", label: "Figures", hint: "Clocks, timers and levels.", section: "typography", fallback: "" },
    { path: "iris.appearance.figureWeight", kind: "choice", label: "Figure weight", section: "typography", fallback: "bold", options: choice([["light", "Light"], ["regular", "Regular"], ["bold", "Bold"]]) },
    { path: "iris.bar.position", kind: "choice", label: "Screen edge", section: "bar", fallback: "top", options: choice(EDGES) },
    { path: "iris.bar.layout", kind: "choice", label: "Island layout", hint: "Where the Island sits on its edge.", section: "bar", fallback: "island", options: choice([["island", "Island"], ["left", "Corner left"], ["right", "Corner right"], ["full", "Shelf"], ["pods", "Pods"], ["menubar", "Menu bar"]]) },
    { path: "iris.bar.design", kind: "choice", label: "Island design", hint: "How the resting Island shows the time.", section: "bar", fallback: "halo", options: choice([["halo", "Halo"], ["ledger", "Ledger"], ["tiles", "Tiles"], ["dial", "Dial"], ["marquee", "Marquee"], ["duo", "Duo"], ["headline", "Headline"], ["rings", "Rings"], ["aura", "Aura"], ["status", "Status"], ["forecast", "Forecast"], ["world", "World"], ["comet", "Comet"], ["lumen", "Lumen"], ["glyph", "Glyph"], ["tide", "Tide"]]) },
    { path: "iris.bar.clockStyle", kind: "choice", label: "Clock", hint: "What the resting Island shows beside the time.", section: "bar", fallback: "dateTime", options: choice([["time", "Time"], ["dateTime", "Date"], ["weather", "Weather"]]) },
    { path: "iris.bar.height", kind: "range", label: "Island height", section: "bar", fallback: 42, min: 32, max: 64, step: 1, unit: "px" },
    { path: "iris.bar.margin", kind: "range", label: "Gap from the edge", section: "bar", fallback: 8, min: 0, max: 24, step: 1, unit: "px" },
    { path: "iris.bar.shape", kind: "choice", label: "Island shape", section: "bar", fallback: "auto", options: choice(SHAPES) },
    { path: "iris.bar.notch", kind: "switch", label: "Notch", hint: "The Island melts into the screen edge.", section: "bar", fallback: true },
    { path: "iris.bar.autoHide", kind: "switch", label: "Automatically hide", section: "bar", fallback: false },
    { path: "material.bar.bottom", kind: "switch", label: "Bar at the bottom", section: "bar", fallback: false },
    { path: "material.bar.vertical", kind: "switch", label: "Vertical bar", section: "bar", fallback: false },
    { path: "material.bar.cornerStyle", kind: "choice", label: "Bar style", section: "bar", fallback: 1, options: choice([[0, "Hug"], [1, "Float"], [2, "Plain rectangle"]]) },
    { path: "material.bar.height", kind: "number", label: "Bar height", section: "bar", fallback: 40, min: 20, max: 120, step: 1, unit: "px" },
    { path: "material.bar.showBackground", kind: "switch", label: "Bar background", section: "bar", fallback: true },
    { path: "waffles.bar.bottom", kind: "switch", label: "Taskbar at the bottom", section: "bar", fallback: true },
    { path: "waffles.bar.leftAlignApps", kind: "switch", label: "Apps on the left", section: "bar", fallback: false },
    { path: "waffles.bar.iconSize", kind: "number", label: "Taskbar icon size", section: "bar", fallback: 26, min: 12, max: 64, step: 1, unit: "px" },
    { path: "iris.dock.enable", kind: "switch", label: "Show dock", section: "dock", fallback: true },
    { path: "iris.dock.position", kind: "choice", label: "Dock edge", hint: "Auto keeps the Dock on the edge opposite the Island.", section: "dock", fallback: "auto", options: choice([["auto", "Auto"]].concat(EDGES)) },
    { path: "iris.dock.iconSize", kind: "range", label: "Icon size", section: "dock", fallback: 40, min: 28, max: 64, step: 1, unit: "px" },
    { path: "iris.dock.autoHide", kind: "switch", label: "Automatically hide", hint: "Rest the pointer at the screen edge to reveal it.", section: "dock", fallback: true },
    { path: "iris.dock.magnification", kind: "switch", label: "Magnify on hover", section: "dock", fallback: false },
    { path: "iris.dock.magnifySize", kind: "range", label: "Magnification", section: "dock", fallback: 150, min: 110, max: 200, step: 5, unit: "%" },
    { path: "iris.dock.shape", kind: "choice", label: "Dock shape", section: "dock", fallback: "auto", options: choice(SHAPES) },
    { path: "iris.dock.material", kind: "choice", label: "Dock material", section: "dock", fallback: "inherit", options: choice([["inherit", "iRiS"], ["solid", "Solid"], ["glass", "Glass"], ["blur", "Blur"]]) },
    { path: "material.dock.enable", kind: "switch", label: "Show dock", section: "dock", fallback: true },
    { path: "material.dock.iconSize", kind: "number", label: "Icon size", section: "dock", fallback: 35, min: 16, max: 96, step: 1, unit: "px" },
    { path: "material.dock.height", kind: "number", label: "Dock height", section: "dock", fallback: 60, min: 30, max: 140, step: 1, unit: "px" },
    { path: "material.dock.hoverToReveal", kind: "switch", label: "Reveal on hover", section: "dock", fallback: false },
    { path: "material.dock.monochromeIcons", kind: "switch", label: "Monochrome icons", section: "dock", fallback: true },
    { path: "iris.widgets.material", kind: "choice", label: "Widget material", hint: "What sits behind every widget.", section: "surfaces", fallback: "glass", options: choice([["glass", "Glass"], ["clear", "Transparent"], ["solid", "Solid"], ["tinted", "Tinted"]]) },
    { path: "iris.widgets.opacity", kind: "range", label: "Widget opacity", section: "surfaces", fallback: 100, min: 20, max: 100, step: 5, unit: "%" },
    { path: "iris.widgets.radius", kind: "range", label: "Widget corners", section: "surfaces", fallback: 22, min: 0, max: 40, step: 1, unit: "px" },
    { path: "iris.surround.enable", kind: "switch", label: "Screen frame", hint: "A band around the screen with rounded inner corners.", section: "surfaces", fallback: true },
    { path: "iris.surround.thickness", kind: "range", label: "Frame width", section: "surfaces", fallback: 10, min: 4, max: 28, step: 1, unit: "px" },
    { path: "iris.surround.radius", kind: "range", label: "Screen corners", section: "surfaces", fallback: 22, min: 0, max: 44, step: 1, unit: "px" },
    { path: "iris.controlCenter.columns", kind: "range", label: "Control center columns", section: "panels", fallback: 4, min: 3, max: 6, step: 1, unit: "" },
    { path: "iris.notifications.width", kind: "range", label: "Notification width", section: "panels", fallback: 380, min: 340, max: 560, step: 10, unit: "px" },
    { path: "iris.notifications.duration", kind: "range", label: "Banner duration", hint: "How long a notification stays when the app does not choose.", section: "panels", fallback: 4000, min: 2000, max: 12000, step: 500, unit: "ms" },
    { path: "iris.lock.material", kind: "choice", label: "Lock screen plates", section: "panels", fallback: "glass", options: choice([["glass", "Glass"], ["tint", "Tint"], ["none", "Nothing"]]) },
    { path: "background.enableAnimation", kind: "switch", label: "Animated wallpapers", section: "wallpaper", fallback: true },
    { path: "background.hideWhenFullscreen", kind: "switch", label: "Hide under fullscreen windows", section: "wallpaper", fallback: true }
];

var FAMILIES = { iris: "iRiS", material: "Material", waffles: "Waffle" };
// A family name in a look file and the root of its settings.
var FAMILY_ROOTS = { iris: "iris", ii: "material", material: "material", waffle: "waffles", waffles: "waffles" };
var ROOT_WORDS = { appearance: "", background: "Background", lock: "Lock screen" };

function entryFor(text) {
    for (var i = 0; i < CATALOG.length; i += 1) {
        if (CATALOG[i].path === text)
            return CATALOG[i];
    }
    return null;
}

// "iconSize" -> "Icon size", "m3primary" -> "M3 primary", "enableVSCode" -> "Enable VS code".
function words(key) {
    var spaced = String(key).replace(/([a-z0-9])([A-Z])/g, "$1 $2").replace(/([A-Z]+)([A-Z][a-z])/g, "$1 $2")
        .replace(/([0-9])([a-zA-Z])/g, "$1 $2").replace(/[_-]+/g, " ").trim();
    var parts = spaced.split(/\s+/).map(function (w, i) {
        var keep = w.length > 1 && w === w.toUpperCase();
        var low = keep ? w : w.toLowerCase();
        return i === 0 ? low.charAt(0).toUpperCase() + low.slice(1) : low;
    });
    return parts.join(" ");
}

// The family a setting belongs to ("iRiS", "Material", "Waffle") or "".
function familyOf(text) {
    var root = String(text).split(".")[0];
    return Object.prototype.hasOwnProperty.call(FAMILIES, root) ? FAMILIES[root] : "";
}

// A readable name for any setting: its sections as a breadcrumb, never the dotted path. The family is left out
// (familyOf names it). "iris.dock.iconSize" -> "Dock › Icon size".
function labelFor(text) {
    var parts = String(text).split(".");
    if (parts.length > 1 && (Object.prototype.hasOwnProperty.call(FAMILIES, parts[0]) || ROOT_WORDS[parts[0]] === ""))
        parts = parts.slice(1);
    return parts.map(function (p, i) {
        return i === 0 && Object.prototype.hasOwnProperty.call(ROOT_WORDS, p) && ROOT_WORDS[p] !== "" ? ROOT_WORDS[p] : words(p);
    }).join(" › ");
}

function isColour(value) {
    return typeof value === "string" && /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(value);
}

// The control for a setting the catalogue does not know, from its value and name.
function kindOf(text, value) {
    if (typeof value === "boolean")
        return "switch";
    if (typeof value === "number")
        return "number";
    if (typeof value === "string") {
        if (isColour(value))
            return "colour";
        return /Font(Family)?$/.test(String(text).split(".").pop()) ? "font" : "text";
    }
    return "list";
}

// What a row checks a typed or picked value against: ok and the value to store.
function accept(row, value) {
    if (row.kind === "switch")
        return { ok: typeof value === "boolean", value: value };
    if (row.kind === "range" || row.kind === "number") {
        var n = typeof value === "number" ? value : String(value).trim() === "" ? NaN : Number(value);
        return { ok: isFinite(n), value: n };
    }
    if (row.kind === "colour") {
        var text = String(value).trim();
        return { ok: isColour(text) || (text === "" && row.emptyOk === true), value: text };
    }
    if (row.kind === "choice")
        return { ok: (row.options || []).some(function (o) { return o.value === value; }), value: value };
    if (row.kind === "list")
        return { ok: false, value: undefined };
    return { ok: typeof value === "string", value: value };
}

// How many items a list setting holds; -1 for anything that is not a list (null).
function countOf(value) {
    return Array.isArray(value) ? value.length : -1;
}

// rows: the flattened settings of the preset (PresetLogic.flatten). groups: the groups the preset applies; family: the
// preset's shell family. Returns curated (catalogue rows: held ones, and the preset family's ones it does not hold, at
// their default), more (every other held setting) and kept (paths the preset leaves as they are).
function build(rows, groups, family, kept, groupOf) {
    var held = {};
    rows.forEach(function (r) { held[r.text] = r; });
    var root = Object.prototype.hasOwnProperty.call(FAMILY_ROOTS, family) ? FAMILY_ROOTS[family] : "";
    var curated = [];
    CATALOG.forEach(function (e, order) {
        var r = Object.prototype.hasOwnProperty.call(held, e.path) ? held[e.path] : null;
        var first = e.path.split(".")[0];
        var mine = !Object.prototype.hasOwnProperty.call(FAMILIES, first) || root === "" || first === root;
        if (r === null && (!mine || groups.indexOf(groupOf(e.path)) < 0 || kept.indexOf(e.path) >= 0 || e.fallback === undefined))
            return;
        curated.push({
            path: e.path.split("."), text: e.path, label: e.label, hint: e.hint || "", section: e.section, kind: e.kind,
            options: e.options || [], min: e.min, max: e.max, step: e.step, unit: e.unit || "", family: familyOf(e.path),
            value: r !== null ? r.value : e.fallback, held: r !== null, emptyOk: e.fallback === "", order: order, curated: true
        });
    });
    var known = {};
    curated.forEach(function (c) { known[c.text] = true; });
    var more = rows.filter(function (r) { return !known[r.text]; }).map(function (r) {
        var kind = kindOf(r.text, r.value);
        return {
            path: r.path, text: r.text, label: labelFor(r.text), hint: "", section: "more", kind: kind, options: [],
            unit: "", family: familyOf(r.text), value: r.value, held: true, emptyOk: false, curated: false, count: countOf(r.value),
            step: kind === "number" && !(Number.isInteger(r.value)) ? 0.05 : 1
        };
    });
    var keptRows = kept.map(function (text) {
        var e = entryFor(text);
        return { text: text, path: text.split("."), label: e ? e.label : labelFor(text), curated: e !== null, family: familyOf(text) };
    });
    return { curated: curated, more: more, kept: keptRows };
}

function matches(row, query) {
    var q = String(query).trim().toLowerCase();
    if (q === "")
        return true;
    return [row.label, row.hint || "", row.family || "", row.sectionLabel || ""].some(function (t) {
        return String(t).toLowerCase().indexOf(q) >= 0;
    });
}

// The flat list the editor shows: { type: "header" | "row" | "more" | "kept" | "keptHeader", ... }. Labels are already
// translated by the caller (sectionLabels: id -> words). A search opens More settings for its matches.
function arrange(built, query, moreOpen, sectionLabels) {
    var out = [];
    var searching = String(query).trim() !== "";
    SECTIONS.forEach(function (s) {
        var rows = built.curated.filter(function (r) { return r.section === s.id && matches(r, query); });
        if (rows.length === 0)
            return;
        out.push({ type: "header", title: sectionLabels[s.id] || s.label, key: "h:" + s.id });
        rows.forEach(function (r) { out.push({ type: "row", row: r, key: r.text }); });
    });
    var more = built.more.filter(function (r) { return matches(r, query); });
    if (more.length > 0) {
        out.push({ type: "more", count: more.length, open: moreOpen || searching, key: "more" });
        if (moreOpen || searching)
            more.forEach(function (r) { out.push({ type: "row", row: r, key: r.text }); });
    }
    var kept = built.kept.filter(function (r) { return matches(r, query); });
    if (kept.length > 0) {
        out.push({ type: "keptHeader", key: "kept" });
        kept.forEach(function (r) { out.push({ type: "kept", row: r, key: "k:" + r.text }); });
    }
    return out;
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { SECTIONS, CATALOG, entryFor, words, familyOf, labelFor, isColour, kindOf, accept, countOf, build, matches, arrange };
