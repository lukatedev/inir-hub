.pragma library

// 8 curated cinema themes + custom user theme builder for Media Corner.
// All literal hex colors live here so QML views stay purely semantic.

var DEFAULT_THEME = "vision-glass";

var THEMES = [
    {
        id: "vision-glass", name: "VisionOS Glass", tagline: "Smoked liquid glass & cinema depth", dark: true,
        canvas: "#101014", surface: "#1a1a20", card: "#222229", cardHover: "#2d2d37", glass: "#cc1b1b22", glassBorder: "#33ffffff", // literal: standalone cinema theme palette
        scrim: "#e00a0a0e", scrimSoft: "#660a0a0e", edge: "#2c2c36", edgeStrong: "#484858", text: "#f7f7fa", muted: "#a0a0b0", // literal: standalone cinema theme palette
        subtle: "#6e6e7e", accent: "#f7f7fa", onAccent: "#101014", brand: "#e50914", onBrand: "#ffffff", success: "#32d74b", // literal: standalone cinema theme palette
        warning: "#ffd60a", danger: "#ff453a", field: "#1e1e26", progressTrack: "#3d3d4a", shimmerBase: "#1e1e26", shimmerPeak: "#2e2e3a" // literal: standalone cinema theme palette
    },
    {
        id: "netflix-cinema", name: "Netflix Pure", tagline: "True theatre black & crimson", dark: true,
        canvas: "#08080a", surface: "#121215", card: "#19191d", cardHover: "#25252b", glass: "#e00d0d10", glassBorder: "#26ffffff", // literal: standalone cinema theme palette
        scrim: "#eb08080a", scrimSoft: "#7808080a", edge: "#26262c", edgeStrong: "#464650", text: "#ffffff", muted: "#a3a3af", // literal: standalone cinema theme palette
        subtle: "#6e6e7a", accent: "#e50914", onAccent: "#ffffff", brand: "#e50914", onBrand: "#ffffff", success: "#46d369", // literal: standalone cinema theme palette
        warning: "#f5c518", danger: "#ff3b30", field: "#16161a", progressTrack: "#36363e", shimmerBase: "#16161b", shimmerPeak: "#262630" // literal: standalone cinema theme palette
    },
    {
        id: "amber-glass", name: "Warm Frosted", tagline: "Golden bronze liquid glass", dark: true,
        canvas: "#1b1611", surface: "#262019", card: "#302820", cardHover: "#3d3328", glass: "#cf2a231b", glassBorder: "#38fff2dc", // literal: standalone cinema theme palette
        scrim: "#e0120e0a", scrimSoft: "#66120e0a", edge: "#40362b", edgeStrong: "#5e5040", text: "#fbf7f0", muted: "#bfb2a0", // literal: standalone cinema theme palette
        subtle: "#8c7f6e", accent: "#fbf7f0", onAccent: "#1b1611", brand: "#f59e0b", onBrand: "#1b1611", success: "#4ade80", // literal: standalone cinema theme palette
        warning: "#facc15", danger: "#fb7185", field: "#2c241c", progressTrack: "#4a3f33", shimmerBase: "#29221a", shimmerPeak: "#3a3025" // literal: standalone cinema theme palette
    },
    {
        id: "apple-obsidian", name: "Apple Obsidian", tagline: "Deep charcoal & sapphire", dark: true,
        canvas: "#0b0c10", surface: "#14161c", card: "#1b1e26", cardHover: "#252935", glass: "#d414161e", glassBorder: "#2effffff", // literal: standalone cinema theme palette
        scrim: "#de08090d", scrimSoft: "#6608090d", edge: "#282c38", edgeStrong: "#40475a", text: "#f5f6fa", muted: "#9aa0b2", // literal: standalone cinema theme palette
        subtle: "#697084", accent: "#f5f6fa", onAccent: "#0b0c10", brand: "#2997ff", onBrand: "#ffffff", success: "#30d158", // literal: standalone cinema theme palette
        warning: "#ffd60a", danger: "#ff453a", field: "#171a22", progressTrack: "#363b4a", shimmerBase: "#171a22", shimmerPeak: "#262b38" // literal: standalone cinema theme palette
    },
    {
        id: "midnight-sapphire", name: "Midnight Sapphire", tagline: "Oceanic cinema & electric cyan", dark: true,
        canvas: "#070c16", surface: "#0e1729", card: "#15223b", cardHover: "#1e3052", glass: "#d60d1628", glassBorder: "#337dd3fc", // literal: standalone cinema theme palette
        scrim: "#e3050912", scrimSoft: "#66050912", edge: "#203354", edgeStrong: "#355487", text: "#f1f5f9", muted: "#94a3b8", // literal: standalone cinema theme palette
        subtle: "#64748b", accent: "#38bdf8", onAccent: "#070c16", brand: "#38bdf8", onBrand: "#070c16", success: "#34d399", // literal: standalone cinema theme palette
        warning: "#fbbf24", danger: "#fb7185", field: "#111b30", progressTrack: "#263b61", shimmerBase: "#111b30", shimmerPeak: "#1d2d4f" // literal: standalone cinema theme palette
    },
    {
        id: "emerald-noir", name: "Emerald Noir", tagline: "Deep forest velvet & jade", dark: true,
        canvas: "#08120e", surface: "#101f19", card: "#172b23", cardHover: "#203b30", glass: "#d60f2019", glassBorder: "#336ee7b7", // literal: standalone cinema theme palette
        scrim: "#e3060d0a", scrimSoft: "#66060d0a", edge: "#213d32", edgeStrong: "#34614f", text: "#eef7f3", muted: "#94b5a7", // literal: standalone cinema theme palette
        subtle: "#5e8072", accent: "#34d399", onAccent: "#08120e", brand: "#10b981", onBrand: "#08120e", success: "#4ade80", // literal: standalone cinema theme palette
        warning: "#fbbf24", danger: "#f87171", field: "#12241d", progressTrack: "#284a3c", shimmerBase: "#12241d", shimmerPeak: "#1e382e" // literal: standalone cinema theme palette
    },
    {
        id: "sakura-velvet", name: "Sakura Velvet", tagline: "Plum anime cinema & rose", dark: true,
        canvas: "#120a14", surface: "#1d1221", card: "#27182d", cardHover: "#35213d", glass: "#d61e1222", glassBorder: "#38f472b6", // literal: standalone cinema theme palette
        scrim: "#e30c060e", scrimSoft: "#660c060e", edge: "#3b2442", edgeStrong: "#5c3966", text: "#fbf4fc", muted: "#bda3c4", // literal: standalone cinema theme palette
        subtle: "#866b8e", accent: "#f472b6", onAccent: "#120a14", brand: "#ec4899", onBrand: "#ffffff", success: "#4ade80", // literal: standalone cinema theme palette
        warning: "#fbbf24", danger: "#fb7185", field: "#211426", progressTrack: "#482c52", shimmerBase: "#211426", shimmerPeak: "#331f3b" // literal: standalone cinema theme palette
    },
    {
        id: "apple-light", name: "Studio Light", tagline: "Alabaster daylight & sapphire", dark: false,
        canvas: "#f4f4f7", surface: "#ffffff", card: "#ffffff", cardHover: "#ebebf0", glass: "#e6ffffff", glassBorder: "#ccffffff", // literal: standalone cinema theme palette
        scrim: "#db0e0e14", scrimSoft: "#590e0e14", edge: "#dcdce4", edgeStrong: "#b5b5c4", text: "#18181c", muted: "#64646f", // literal: standalone cinema theme palette
        subtle: "#8d8d99", accent: "#18181c", onAccent: "#ffffff", brand: "#0071e3", onBrand: "#ffffff", success: "#248a3d", // literal: standalone cinema theme palette
        warning: "#b25000", danger: "#d70015", field: "#e8e8ee", progressTrack: "#d0d0da", shimmerBase: "#e6e6ec", shimmerPeak: "#f5f5fa" // literal: standalone cinema theme palette
    }
];

var CUSTOM_CANVAS_SWATCHES = [
    { name: "Theatre Black", dark: true,  canvas: "#08080a", surface: "#131317" }, // literal: standalone cinema theme palette
    { name: "Vision Smoke",  dark: true,  canvas: "#101014", surface: "#1b1b22" }, // literal: standalone cinema theme palette
    { name: "Abyss Blue",    dark: true,  canvas: "#080e1c", surface: "#111b32" }, // literal: standalone cinema theme palette
    { name: "Velvet Plum",   dark: true,  canvas: "#140b18", surface: "#211328" }, // literal: standalone cinema theme palette
    { name: "Deep Pine",     dark: true,  canvas: "#0a1611", surface: "#12261e" }, // literal: standalone cinema theme palette
    { name: "Espresso",      dark: true,  canvas: "#1b1510", surface: "#292019" }, // literal: standalone cinema theme palette
    { name: "Alabaster",     dark: false, canvas: "#f4f4f7", surface: "#ffffff" }, // literal: standalone cinema theme palette
    { name: "Warm Linen",    dark: false, canvas: "#f8f4ec", surface: "#fffdf8" } // literal: standalone cinema theme palette
]; // literal: curated background swatches for custom theme builder

var CUSTOM_BRAND_SWATCHES = [
    { name: "Crimson",  brand: "#e50914", accent: "#ff4d57" }, // literal: standalone cinema theme palette
    { name: "Sapphire", brand: "#2997ff", accent: "#60b5ff" }, // literal: standalone cinema theme palette
    { name: "Amber",    brand: "#f59e0b", accent: "#fbbf24" }, // literal: standalone cinema theme palette
    { name: "Emerald",  brand: "#10b981", accent: "#34d399" }, // literal: standalone cinema theme palette
    { name: "Rose",     brand: "#ec4899", accent: "#f472b6" }, // literal: standalone cinema theme palette
    { name: "Violet",   brand: "#8b5cf6", accent: "#a78bfa" }, // literal: standalone cinema theme palette
    { name: "Cyan",     brand: "#06b6d4", accent: "#22d3ee" }, // literal: standalone cinema theme palette
    { name: "Tangerine",brand: "#f97316", accent: "#fb923c" } // literal: standalone cinema theme palette
]; // literal: curated accent swatches for custom theme builder

var AVATAR_COLORS = [
    { id: "crimson", color: "#e50914" }, { id: "sapphire", color: "#0071e3" }, // literal: standalone cinema theme palette
    { id: "emerald", color: "#22c55e" }, { id: "amber", color: "#f59e0b" }, // literal: standalone cinema theme palette
    { id: "violet",  color: "#8b5cf6" }, { id: "rose", color: "#ec4899" }, // literal: standalone cinema theme palette
    { id: "cyan",    color: "#06b6d4" }, { id: "indigo", color: "#6366f1" } // literal: standalone cinema theme palette
]; // literal: curated profile avatar swatches

var POSTER_GRADIENTS = [
    { top: "#2c1638", bottom: "#0e1326", accent: "#c084fc" }, // literal: standalone cinema theme palette
    { top: "#38151c", bottom: "#140c10", accent: "#fb7185" }, // literal: standalone cinema theme palette
    { top: "#122c38", bottom: "#0b1420", accent: "#38bdf8" }, // literal: standalone cinema theme palette
    { top: "#183326", bottom: "#0b1712", accent: "#4ade80" }, // literal: standalone cinema theme palette
    { top: "#3b2914", bottom: "#17110a", accent: "#fbbf24" }, // literal: standalone cinema theme palette
    { top: "#1d2240", bottom: "#0d101f", accent: "#818cf8" }, // literal: standalone cinema theme palette
    { top: "#331b2b", bottom: "#140d14", accent: "#f472b6" }, // literal: standalone cinema theme palette
    { top: "#142f2e", bottom: "#0a1617", accent: "#2dd4bf" } // literal: standalone cinema theme palette
]; // literal: deterministic editorial poster fallbacks

var HERO_INK = "#ffffff";          // literal: crisp white ink over hero photo
var HERO_MUTED = "#d8d8e2";        // literal: muted light ink over hero photo
var HERO_OVERLAY = "#38ffffff";    // literal: frosted glass pill over hero photo
var PLAYER_BG = "#000000";         // literal: pure black video background
var PLAYER_HUD = "#cc0a0a0e";      // literal: cinema player HUD bar
var PLAYER_SUB_OPAQUE = "#e808080b"; // literal: high-visibility subtitle backdrop
var READER_PAPER = "#fbf9f5";      // literal: warm book paper page
var READER_PAPER_INK = "#1c1b19";  // literal: warm book paper ink
var READER_SEPIA = "#f4ecd8";      // literal: sepia book page
var READER_SEPIA_INK = "#3b2f21";  // literal: sepia ink
var PAGE_EDGE = "#e8dfd0";         // literal: realistic paper page edge for 3D open-book card

function _validHex(h, fallback) {
    return /^#[0-9a-fA-F]{6}$/.test(String(h || "")) ? String(h) : fallback;
}

function buildCustom(cfg) {
    var dark = !(cfg && cfg.dark === false);
    var base = dark ? THEMES[0] : THEMES[THEMES.length - 1];
    var canvas = _validHex(cfg && cfg.canvas, base.canvas);
    var surface = _validHex(cfg && cfg.surface, base.surface);
    var brand = _validHex(cfg && cfg.brand, base.brand);
    var accent = _validHex(cfg && cfg.accent, dark ? base.accent : brand);
    return Object.assign({}, base, {
        id: "custom",
        name: "Custom",
        tagline: "Your bespoke palette",
        dark: dark,
        canvas: canvas,
        surface: surface,
        card: surface,
        brand: brand,
        accent: accent,
        onBrand: "#ffffff" // literal: crisp white ink on custom brand accent
    });
}

function get(id, customCfg) {
    if (id === "custom") return buildCustom(customCfg);
    for (var i = 0; i < THEMES.length; i++) {
        if (THEMES[i].id === id) return THEMES[i];
    }
    return THEMES[0];
}

function avatarColor(id) {
    for (var i = 0; i < AVATAR_COLORS.length; i++) {
        if (AVATAR_COLORS[i].id === id) return AVATAR_COLORS[i].color;
    }
    return AVATAR_COLORS[0].color;
}

function posterPalette(seedText) {
    var s = String(seedText || "media");
    var hash = 0;
    for (var i = 0; i < s.length; i++) hash = ((hash << 5) - hash + s.charCodeAt(i)) | 0;
    return POSTER_GRADIENTS[Math.abs(hash) % POSTER_GRADIENTS.length];
}
