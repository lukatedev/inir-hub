import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

// Tactile button matching Ink Notes' craft: self-themed via PrSkin with 140ms OutCubic press feedback.
Rectangle {
    id: root
    property string label: ""
    property string symbol: ""
    property string hint: ""
    property bool primary: false
    property bool toggled: false
    property bool quiet: false
    property bool danger: false
    signal clicked()

    readonly property bool iconOnly: root.symbol !== "" && root.label === ""
    readonly property color ink: primary ? PrSkin.onAccent : danger ? PrSkin.danger : toggled ? PrSkin.rowOnInk : PrSkin.text
    readonly property color rest: primary ? PrSkin.accent : toggled ? PrSkin.rowOn : quiet ? "transparent" : PrSkin.plate

    implicitHeight: PrSkin.control
    implicitWidth: root.iconOnly ? PrSkin.control : Math.max(implicitHeight, content.implicitWidth + PrSkin.gap * 2)
    radius: PrSkin.smallRadius
    color: area.containsMouse && !primary && !toggled ? PrSkin.hover : rest
    border.width: root.toggled && !root.primary ? 1 : 0
    border.color: root.toggled && !root.primary ? PrSkin.accent : "transparent"
    opacity: enabled ? 1.0 : 0.42
    scale: area.pressed ? 0.96 : 1.0
    Behavior on scale { NumberAnimation { duration: PrSkin.feedbackMs; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: PrSkin.feedbackMs; easing.type: Easing.OutCubic } }
    Accessible.role: Accessible.Button
    Accessible.name: label || hint

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: PrSkin.small
        PrGlyph { visible: root.symbol !== ""; name: root.symbol; color: root.ink }
        PrText { visible: root.label !== ""; text: root.label; color: root.ink; role: root.primary ? "label" : "body"; elide: Text.ElideNone }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    StyledToolTip { text: root.hint; extraVisibleCondition: area.containsMouse && root.hint !== "" }
}
