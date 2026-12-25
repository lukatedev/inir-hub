pragma Singleton

// The tokens Presets draws with, all taken from the shell's Appearance. Views never name a colour or a size themselves.
import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.functions

Singleton {
    id: root

    // Surfaces, from the window outward.
    readonly property color page: Appearance.colors.colLayer2Base
    readonly property color side: Appearance.colors.colLayer1Base
    readonly property color sheet: Appearance.colors.colLayer4Base
    readonly property color plate: Appearance.colors.colLayer3Base
    readonly property color hover: Appearance.colors.colLayer3Hover
    readonly property color edge: Appearance.colors.colOutlineVariant
    readonly property color scrim: Appearance.colors.colScrim

    // Ink. A family's palette may be made from any wallpaper, so each ink is held to its contrast on every surface above.
    readonly property color text: root.onSurfaces(Appearance.colors.colOnSurface, 4.6)
    readonly property color muted: root.onSurfaces(Appearance.colors.colSubtext, 4.6)
    readonly property color danger: root.onSurfaces(Appearance.colors.colError, 4.6)
    readonly property color accent: Appearance.colors.colPrimary
    readonly property color inkOnAccent: ColorUtils.ensureReadable(Appearance.colors.colOnPrimary, root.accent, 4.6)
    readonly property color rowOn: Appearance.colors.colSecondaryContainer
    readonly property color rowOnInk: ColorUtils.ensureReadable(Appearance.colors.colOnSecondaryContainer, root.rowOn, 4.6)
    // The outline of a control, the mark of a checked one and the keyboard's ring: shapes need 3:1, asked with a little
    // room because ensureReadable stops just under the ratio it is given.
    readonly property color line: root.onSurfaces(Appearance.colors.colOutline, 3.1)
    readonly property color mark: root.onSurfaces(Appearance.colors.colPrimary, 3.1)

    // Shape and spacing.
    readonly property real radius: Appearance.rounding.small
    readonly property real smallRadius: Appearance.rounding.verysmall
    readonly property real cardRadius: Appearance.rounding.normal
    readonly property real small: Appearance.sizes.spacingSmall
    readonly property real gap: Appearance.sizes.spacingMedium
    readonly property real pad: Appearance.sizes.spacingLarge

    // Type; every length that grows with the text is a multiple of body.
    readonly property int body: Appearance.font.pixelSize.small
    readonly property int meta: Appearance.font.pixelSize.smaller
    readonly property int title: Appearance.font.pixelSize.larger
    readonly property string family: Appearance.font.family.main
    readonly property int control: Math.round(body * 2.4)
    readonly property int rowHeight: Math.round(body * 3.2)

    // How long a small change takes; 0 when the person turned animations off.
    readonly property int quick: Appearance.calcEffectiveDuration(120)

    // The menu open now, so Escape closes it before anything under it.
    property var menu: null

    function onSurfaces(ink: color, ratio: real): color {
        let out = ink;
        [root.page, root.side, root.sheet, root.plate, root.hover].forEach(under => out = ColorUtils.ensureReadable(out, under, ratio));
        return out;
    }
}
