pragma Singleton
pragma ComponentBehavior: Bound

// Presets' own visual tokens, driven by PrThemes.js for full visual coherence with Ink Notes.
import QtQuick
import Quickshell
import qs.modules.common
import "../state"
import "PrThemes.js" as Themes

Singleton {
    id: root
    readonly property var palette: Themes.themeById(PresetOptions.theme)
    readonly property bool dark: palette.dark
    readonly property bool editorial: PresetOptions.theme === "lukate-editorial"

    // Surfaces, from the window outward.
    readonly property color page: palette.page
    readonly property color side: palette.side
    readonly property color sheet: palette.sheet
    readonly property color plate: palette.plate
    readonly property color hover: palette.hover
    readonly property color edge: palette.edge
    readonly property color scrim: palette.scrim
    readonly property color field: palette.field

    // Ink & semantic selection roles.
    readonly property color text: palette.text
    readonly property color muted: palette.muted
    readonly property color accent: palette.accent
    readonly property color onAccent: palette.onAccent
    readonly property color danger: palette.danger
    readonly property color rowOn: palette.rowOn
    readonly property color rowOnInk: palette.rowOnInk
    readonly property color navOn: palette.navOn
    readonly property color navOnInk: palette.navOnInk
    readonly property color listOn: palette.listOn
    readonly property color listOnInk: palette.listOnInk

    // Shape, spacing and motion (Apple Notes flush panes + Emil Kowalski 140ms OutCubic).
    readonly property real radius: editorial ? 2 : 10
    readonly property real smallRadius: editorial ? 2 : 7
    readonly property real cardRadius: editorial ? 2 : 12
    readonly property real small: 6
    readonly property real gap: 10
    readonly property real pad: 16
    readonly property int feedbackMs: 140

    // Type; every length that grows with the text is a multiple of body.
    readonly property int body: Appearance.font.pixelSize.small
    readonly property int meta: Appearance.font.pixelSize.smaller
    readonly property int title: Appearance.font.pixelSize.larger
    readonly property int control: Math.round(body * 2.25)
    readonly property int rowHeight: Math.round(body * 3.1)
}
