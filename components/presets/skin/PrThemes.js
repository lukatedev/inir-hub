.pragma library

// Presets bespoke theme palettes matching the Ink Notes studio design system
// (Apple Notes editorial calm x Excalidraw spatial clarity x Lukate Studio craft).

var DEFAULT_THEME = "apple-dark";

var PRESET_THEMES = [
    {
        id: "apple-dark",
        name: "Apple Dark",
        dark: true,
        page: "#1c1c1e", // literal: Apple Dark workspace surface
        side: "#161618", // literal: Apple Dark sidebar surface
        sheet: "#252528", // literal: elevated card and menu surface
        plate: "#2e2e32", // literal: tactile control fill
        hover: "#38383d", // literal: control hover fill
        edge: "#343439", // literal: crisp hairline separator
        scrim: "#80000000", // literal: modal backdrop scrim
        text: "#f5f5f7", // literal: primary ink on dark surface
        muted: "#98989f", // literal: secondary metadata ink
        accent: "#e8b339", // literal: warm gold primary accent
        onAccent: "#1c1c1e", // literal: dark ink on gold accent
        rowOn: "#383842", // literal: toggled control fill
        rowOnInk: "#f5f5f7", // literal: ink on toggled control
        navOn: "#e8b339", // literal: active folder highlight
        navOnInk: "#1c1c1e", // literal: ink on active folder
        listOn: "#3b321e", // literal: warm amber selected-preset tint
        listOnInk: "#f5f5f7", // literal: ink on selected preset
        field: "#222226", // literal: input field fill
        danger: "#ff6b6b" // literal: destructive action ink
    },
    {
        id: "apple-paper",
        name: "Apple Paper",
        dark: false,
        page: "#fbfaf7", // literal: warm paper workspace surface
        side: "#f2f0ea", // literal: warm stone sidebar surface
        sheet: "#ffffff", // literal: elevated light card surface
        plate: "#eae7df", // literal: tactile light control fill
        hover: "#e0ddd4", // literal: light hover fill
        edge: "#dedad0", // literal: warm paper hairline
        scrim: "#40000000", // literal: light modal backdrop scrim
        text: "#1d1d1f", // literal: deep ink on paper
        muted: "#6e6e73", // literal: secondary ink on paper
        accent: "#d49b1a", // literal: warm gold primary accent
        onAccent: "#ffffff", // literal: light ink on gold accent
        rowOn: "#e5e0d3", // literal: toggled light control fill
        rowOnInk: "#1d1d1f", // literal: ink on toggled control
        navOn: "#d49b1a", // literal: active folder highlight
        navOnInk: "#ffffff", // literal: ink on active folder
        listOn: "#f6e7c1", // literal: warm yellow selected-preset tint
        listOnInk: "#1d1d1f", // literal: ink on selected preset
        field: "#ffffff", // literal: light input field fill
        danger: "#d9383a" // literal: destructive action ink
    },
    {
        id: "excali-night",
        name: "Excalidraw Night",
        dark: true,
        page: "#121214", // literal: Excalidraw dark workspace surface
        side: "#18181c", // literal: Excalidraw sidebar surface
        sheet: "#23232a", // literal: Excalidraw floating panel surface
        plate: "#2e2d39", // literal: Excalidraw tile fill
        hover: "#3a3948", // literal: Excalidraw hover fill
        edge: "#333340", // literal: Excalidraw hairline border
        scrim: "#80000000", // literal: modal backdrop scrim
        text: "#f1f1f5", // literal: crisp light ink
        muted: "#9a9aa8", // literal: muted slate metadata
        accent: "#a8a5ff", // literal: Excalidraw lavender accent
        onAccent: "#121214", // literal: dark ink on lavender
        rowOn: "#38355c", // literal: active lavender tile
        rowOnInk: "#f1f1f5", // literal: ink on active tile
        navOn: "#a8a5ff", // literal: active folder highlight
        navOnInk: "#121214", // literal: ink on active folder
        listOn: "#2c294a", // literal: selected preset lavender tint
        listOnInk: "#f1f1f5", // literal: ink on selected preset
        field: "#1c1c23", // literal: dark input field
        danger: "#ff7a7a" // literal: destructive action ink
    },
    {
        id: "lukate-editorial",
        name: "Lukate Editorial",
        dark: false,
        page: "#ffffff", // literal: Lukate Studio pure white page
        side: "#f1f1f1", // literal: Lukate Studio grey surface
        sheet: "#ffffff", // literal: Lukate Studio crisp card
        plate: "#e7e7ea", // literal: editorial neutral control fill
        hover: "#dcdce0", // literal: editorial hover fill
        edge: "#d4d4d6", // literal: Lukate Studio hairline
        scrim: "#40000000", // literal: light modal backdrop scrim
        text: "#0b0b0c", // literal: Lukate Studio ink
        muted: "#555559", // literal: Lukate Studio secondary grey text
        accent: "#1f3fff", // literal: Lukate Studio cobalt blue accent
        onAccent: "#ffffff", // literal: white ink on cobalt
        rowOn: "#dfe5ff", // literal: cobalt-tinted active tile
        rowOnInk: "#0b0b0c", // literal: ink on active tile
        navOn: "#1f3fff", // literal: active folder highlight
        navOnInk: "#ffffff", // literal: ink on active folder
        listOn: "#e8edff", // literal: selected preset cobalt wash
        listOnInk: "#0b0b0c", // literal: ink on selected preset
        field: "#ffffff", // literal: crisp white input
        danger: "#d92d20" // literal: editorial red error
    },
    {
        id: "sage-studio",
        name: "Sage Studio",
        dark: true,
        page: "#151a18", // literal: calm forest-slate surface
        side: "#111513", // literal: deep sage sidebar
        sheet: "#1d2421", // literal: elevated sage panel
        plate: "#26302c", // literal: tactile sage control
        hover: "#303d38", // literal: sage hover fill
        edge: "#2c3732", // literal: sage hairline
        scrim: "#80000000", // literal: modal backdrop scrim
        text: "#edf2ef", // literal: crisp off-white ink
        muted: "#8fa399", // literal: muted sage metadata
        accent: "#6ec49c", // literal: soft mint-sage accent
        onAccent: "#111513", // literal: dark ink on sage accent
        rowOn: "#294035", // literal: active sage tile
        rowOnInk: "#edf2ef", // literal: ink on active tile
        navOn: "#6ec49c", // literal: active folder highlight
        navOnInk: "#111513", // literal: ink on active folder
        listOn: "#21342b", // literal: selected preset sage tint
        listOnInk: "#edf2ef", // literal: ink on selected preset
        field: "#19201d", // literal: sage input surface
        danger: "#f27474" // literal: destructive action ink
    }
];

function themeById(id) {
    for (var i = 0; i < PRESET_THEMES.length; i++) {
        if (PRESET_THEMES[i].id === id) return PRESET_THEMES[i];
    }
    return PRESET_THEMES[0];
}
