pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import "../state"
import "StudioThemes.js" as Themes

// Media Corner semantic design tokens: VisionOS Liquid Glass, Apple TV+, and Netflix cinema modes.
// Respects Accessibility text scaling, High Contrast, Reduced Motion, and Performance switches.
Singleton {
    id: root

    readonly property string activeThemeId: {
        const override = ProfileStore.activeProfile ? String(ProfileStore.activeProfile.themeOverride || "") : ""
        return override.length > 0 ? override : MediaOptions.theme
    }
    readonly property var palette: Themes.get(root.activeThemeId, MediaOptions.customThemeObj)
    readonly property bool dark: palette.dark
    readonly property string layoutMode: MediaOptions.layoutMode          // "vision-glass" | "netflix" | "apple-tv"
    readonly property string gridDensity: MediaOptions.gridDensity        // "compact" | "comfortable" | "cinema"
    readonly property string heroSize: MediaOptions.heroSize              // "compact" | "cinematic" | "hidden"
    readonly property string cardAspect: MediaOptions.cardAspect          // "auto" | "poster" | "landscape"
    readonly property bool liquidGlass: MediaOptions.liquidGlass && MediaOptions.perfGlassEffects
    readonly property bool highContrast: MediaOptions.a11yHighContrast
    readonly property bool reduceMotion: MediaOptions.a11yReduceMotion || !MediaOptions.perfAnimations
    readonly property real textScale: Math.max(0.85, Math.min(1.4, Number(MediaOptions.a11yTextScale || 100) / 100.0))

    // Palette tokens
    readonly property color canvas: palette.canvas
    readonly property color surface: palette.surface
    readonly property color card: palette.card
    readonly property color cardHover: palette.cardHover
    readonly property color glass: root.liquidGlass ? Qt.alpha(root.surface, MediaOptions.glassOpacity) : root.surface
    readonly property color glassBorder: root.highContrast ? palette.text : (root.liquidGlass && MediaOptions.glassRim ? palette.glassBorder : palette.edge)
    readonly property color scrim: palette.scrim
    readonly property color scrimSoft: palette.scrimSoft
    readonly property color edge: root.highContrast ? palette.edgeStrong : palette.edge
    readonly property color edgeStrong: root.highContrast ? palette.text : palette.edgeStrong
    readonly property color text: palette.text
    readonly property color muted: root.highContrast ? palette.text : palette.muted
    readonly property color subtle: root.highContrast ? palette.muted : palette.subtle
    readonly property color accent: palette.accent
    readonly property color onAccent: palette.onAccent
    readonly property color brand: palette.brand
    readonly property color onBrand: palette.onBrand
    readonly property color success: palette.success
    readonly property color warning: palette.warning
    readonly property color danger: palette.danger
    readonly property color field: palette.field
    readonly property color progressTrack: palette.progressTrack
    readonly property color shimmerBase: palette.shimmerBase
    readonly property color shimmerPeak: palette.shimmerPeak

    // Photographic & player/reader tokens
    readonly property color heroInk: Themes.HERO_INK
    readonly property color heroMuted: Themes.HERO_MUTED
    readonly property color heroOverlay: Themes.HERO_OVERLAY
    readonly property color playerBg: Themes.PLAYER_BG
    readonly property color playerHud: Themes.PLAYER_HUD
    readonly property color playerSubOpaque: Themes.PLAYER_SUB_OPAQUE
    readonly property color readerPaper: Themes.READER_PAPER
    readonly property color readerPaperInk: Themes.READER_PAPER_INK
    readonly property color readerSepia: Themes.READER_SEPIA
    readonly property color readerSepiaInk: Themes.READER_SEPIA_INK
    readonly property color pageEdge: Themes.PAGE_EDGE

    // Typography scaled from shell metrics + accessibility textScale (no hardcoded font sizes)
    readonly property string fontMain: Appearance.font.family.main
    readonly property string fontTitle: Appearance.font.family.title
    readonly property string fontMono: Appearance.font.family.monospace
    readonly property int fontMicro: Math.max(10, Math.round(Appearance.font.pixelSize.smaller * 0.88 * root.textScale))
    readonly property int fontMeta: Math.round(Appearance.font.pixelSize.smaller * root.textScale)
    readonly property int fontBody: Math.round(Appearance.font.pixelSize.small * root.textScale)
    readonly property int fontSubhead: Math.round(Appearance.font.pixelSize.normal * root.textScale)
    readonly property int fontHeading: Math.round(Appearance.font.pixelSize.larger * root.textScale)
    readonly property int fontDisplay: Math.round(Appearance.font.pixelSize.huge * 1.15 * root.textScale)
    readonly property int fontHero: Math.round(Appearance.font.pixelSize.huge * 1.62 * root.textScale)

    // Spacing & shape
    readonly property real unit: Math.max(12, Appearance.font.pixelSize.small)
    readonly property int gapXs: Math.round(root.unit * 0.42)
    readonly property int gapSm: Math.round(root.unit * 0.72)
    readonly property int gapMd: Math.round(root.unit * 1.12)
    readonly property int gapLg: Math.round(root.unit * 1.68)
    readonly property int padPage: root.layoutMode === "netflix" ? Math.round(root.unit * 1.8) : Math.round(root.unit * 2.2)
    readonly property real cornerMul: MediaOptions.cornerStyle === "sharp" ? 0.45 : MediaOptions.cornerStyle === "pill" ? 1.45 : 1.0
    readonly property int radiusSm: Math.round((root.layoutMode === "netflix" ? root.unit * 0.45 : root.unit * 0.7) * root.cornerMul)
    readonly property int radiusMd: Math.round((root.layoutMode === "netflix" ? root.unit * 0.65 : root.unit * 1.15) * root.cornerMul)
    readonly property int radiusLg: Math.round((root.layoutMode === "netflix" ? root.unit * 0.9 : root.unit * 1.65) * root.cornerMul)
    readonly property int radiusPill: Math.round(root.unit * 3.2)
    readonly property int controlH: Math.round(root.unit * 2.65)
    readonly property int navHeight: Math.round(root.unit * 4.5)

    // Customizable card & hero metrics
    readonly property real densityFactor: root.gridDensity === "compact" ? 0.82 : root.gridDensity === "cinema" ? 1.2 : 1.0
    readonly property int posterWidth: Math.round(root.unit * 11.4 * root.densityFactor)
    readonly property int posterHeight: Math.round(root.posterWidth * 1.48)
    readonly property int landscapeWidth: Math.round(root.unit * 18.2 * root.densityFactor)
    readonly property int landscapeHeight: Math.round(root.landscapeWidth * 0.5625)
    readonly property int heroHeight: root.heroSize === "compact"
        ? Math.round(root.unit * 21)
        : root.heroSize === "hidden" ? 0 : Math.round(root.unit * 29.5)

    // Art resolution cap for low-RAM performance mode
    readonly property int artMaxW: MediaOptions.perfLowResArt ? 280 : 540
    readonly property int artMaxH: MediaOptions.perfLowResArt ? 420 : 810

    // Motion durations (respect Reduced Motion & Performance)
    readonly property int animFast: root.reduceMotion ? 0 : 140
    readonly property int animMedium: root.reduceMotion ? 0 : 240
    readonly property int animSlow: root.reduceMotion ? 0 : 380

    function avatarColor(id: string): color { return Themes.avatarColor(id) }
    function themeList(): var { return Themes.THEMES }
    function customCanvasSwatches(): var { return Themes.CUSTOM_CANVAS_SWATCHES }
    function customBrandSwatches(): var { return Themes.CUSTOM_BRAND_SWATCHES }
    function avatarPalette(): var { return Themes.AVATAR_COLORS }
    function posterPalette(seed: string): var { return Themes.posterPalette(seed) }
}
