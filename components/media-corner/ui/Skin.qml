pragma Singleton

import QtQuick
import Quickshell
import "../state"

// The Corner's own look: a dark room lit by a tungsten lamp, and titles lettered like film posters. It is dark in
// every theme because it is a cinema: the artwork is the light.
Singleton {
    id: root

    property real viewWidth: 1280
    property real viewHeight: 800
    // On a television everything grows until body text is read from the sofa.
    readonly property real u: Corner.tv ? root.viewHeight / 720 : Math.max(0.86, Math.min(1.3, Math.min(root.viewHeight / 820, root.viewWidth / 1240)))

    function px(n: real): int { return Math.round(n * root.u) }

    readonly property color room: "#0b0a0c"      // literal: the dark of the cinema, behind everything
    readonly property color seat: "#17151a"      // literal: raised surface
    readonly property color seatLit: "#26232a"   // literal: raised surface under the pointer
    readonly property color rule: "#322e37"      // literal: hairline between surfaces
    readonly property color screen: "#f6f1e7"    // literal: warm white of a lit screen, for text and main buttons
    readonly property color aisle: "#b5aea6"     // literal: secondary text, 8.9:1 on room
    readonly property color lamp: "#ffb224"      // literal: the projector lamp, the only accent
    readonly property color exit: "#ff8a73"      // literal: failures
    readonly property color paper: "#efe6d2"     // literal: reader page, paper
    readonly property color paperInk: "#2b2620"  // literal: reader text on paper

    function shade(opacity: real): color { return Qt.alpha(root.room, opacity) }
    function light(opacity: real): color { return Qt.alpha(root.screen, opacity) }

    readonly property string face: "Google Sans Flex"
    readonly property var sizes: ({ display: 64, title: 40, heading: 21, label: 14, body: 15, small: 13 })
    // Narrow and heavy like poster lettering where a title speaks, plain where text is read.
    readonly property var axes: ({
        display: { wdth: 46, wght: 860, opsz: 144 },
        title: { wdth: 54, wght: 800, opsz: 100 },
        heading: { wdth: 78, wght: 720, opsz: 32 },
        label: { wdth: 96, wght: 620 },
        body: { wdth: 100, wght: 420 },
        small: { wdth: 100, wght: 460 }
    })

    readonly property int card: root.px(6)
    readonly property int control: root.px(10)
    readonly property int sheet: root.px(20)
    readonly property int margin: root.px(48)
    readonly property int rail: root.px(76)

    function ms(n: int): int { return Corner.motion ? n : 0 }
    readonly property list<real> arrive: [0.16, 1, 0.3, 1, 1, 1]
    readonly property list<real> travel: [0.7, 0, 0.15, 1, 1, 1]
}
