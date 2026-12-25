import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

// A rounded button with an optional icon and label. primary fills it with the accent; toggled marks the chosen one.
PrPressable {
    id: root
    property string label: ""
    property string symbol: ""
    property string hint: ""
    property bool primary: false
    property bool toggled: false
    property bool quiet: false
    property bool danger: false
    // Laid out like a field: the label at the start, the icon at the end.
    property bool field: false

    readonly property color ink: primary ? PrSkin.inkOnAccent : danger ? PrSkin.danger : toggled ? PrSkin.rowOnInk : PrSkin.text
    readonly property color rest: primary ? PrSkin.accent : toggled ? PrSkin.rowOn : quiet ? "transparent" : PrSkin.plate

    name: label || hint
    Accessible.checkable: toggled
    Accessible.checked: toggled
    implicitHeight: PrSkin.control
    implicitWidth: Math.max(implicitHeight, content.implicitWidth + PrSkin.gap * 2)
    radius: PrSkin.radius
    color: hovered && !primary && !toggled ? PrSkin.hover : rest
    border.width: hovered && (primary || toggled) ? 2 : 0
    border.color: ink
    opacity: enabled ? 1 : 0.4
    scale: pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: PrSkin.quick } }

    RowLayout {
        id: content
        anchors.centerIn: parent
        width: root.field ? parent.width - PrSkin.gap * 2 : Math.min(implicitWidth, parent.width - PrSkin.small * 2)
        layoutDirection: root.field ? Qt.RightToLeft : Qt.LeftToRight
        spacing: PrSkin.small
        PrGlyph { visible: root.symbol !== ""; name: root.symbol; color: root.ink }
        PrText { Layout.fillWidth: true; visible: root.label !== ""; text: root.label; color: root.ink; Accessible.ignored: true }
    }
    StyledToolTip { text: root.hint; extraVisibleCondition: (root.hovered || root.activeFocus) && root.hint !== "" }
}
