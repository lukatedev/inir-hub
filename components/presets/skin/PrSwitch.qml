import QtQuick

// An on/off switch: a track with a knob that slides to the accent side when on.
PrPressable {
    id: root
    property bool checked: false
    property string label: ""
    signal toggled(bool checked)

    name: label
    role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: root.checked
    onClicked: root.toggled(!root.checked)
    implicitWidth: Math.round(PrSkin.body * 3)
    implicitHeight: Math.round(PrSkin.body * 1.7)
    radius: height / 2
    color: root.checked ? PrSkin.accent : root.hovered ? PrSkin.hover : PrSkin.plate
    border.width: root.checked && !root.hovered ? 0 : 1
    border.color: root.checked ? PrSkin.inkOnAccent : PrSkin.line
    opacity: root.enabled ? 1 : 0.4

    Rectangle {
        width: parent.height - PrSkin.small * 1.5
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - PrSkin.small * 0.75 : PrSkin.small * 0.75
        color: root.checked ? PrSkin.inkOnAccent : PrSkin.muted
        Behavior on x { NumberAnimation { duration: PrSkin.quick } }
    }
}
