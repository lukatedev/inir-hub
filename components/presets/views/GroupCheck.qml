import QtQuick
import QtQuick.Layouts
import "../skin"

// One checkbox row for a group of settings, with a note at the end.
PrPressable {
    id: root
    property string label: ""
    property string note: ""
    property bool checked: false
    signal toggled(bool checked)
    name: root.note !== "" ? root.label + ", " + root.note : root.label
    role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: root.checked
    onClicked: root.toggled(!root.checked)
    implicitHeight: Math.round(PrSkin.body * 2.8)
    implicitWidth: line.implicitWidth + PrSkin.small * 2
    radius: PrSkin.radius
    color: root.hovered ? PrSkin.hover : "transparent"
    opacity: root.enabled ? 1 : 0.45
    RowLayout {
        id: line
        anchors.fill: parent
        anchors.leftMargin: PrSkin.small
        anchors.rightMargin: PrSkin.small
        spacing: PrSkin.small
        PrGlyph { name: root.checked ? "check_box" : "check_box_outline_blank"; color: root.checked ? PrSkin.mark : PrSkin.muted }
        PrText { Layout.fillWidth: true; text: root.label; Accessible.ignored: true }
        PrText { visible: root.note !== ""; text: root.note; role: "meta"; color: PrSkin.muted; Accessible.ignored: true }
    }
}
