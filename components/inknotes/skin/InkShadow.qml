pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.waffle.looks

// The soft shadow under a floating card, in the family's own: iRiS's body shadow, Waffle's and Material's.
// Put it before the card, filling it.
Loader {
    id: root
    property real radius: 0
    readonly property real d: InkSkin.d
    sourceComponent: InkSkin.iris ? irisShadow : InkSkin.waffle ? waffleShadow : materialShadow

    Component {
        id: irisShadow
        IrisBodyShadow {
            anchors.fill: parent
            radius: root.radius
            offset.y: Math.round(4 * root.d)
            blur: Math.round(18 * root.d)
            spread: -Math.round(3 * root.d)
            color: IrisStyle.shadow
        }
    }
    Component { id: waffleShadow; WRectangularShadow { target: root; radius: root.radius } }
    Component { id: materialShadow; StyledRectangularShadow { target: root; radius: root.radius } }
}
