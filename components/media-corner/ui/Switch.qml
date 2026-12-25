import QtQuick

// A setting that is on or off, with what it does under its name.
Pressable {
    id: root

    property bool on: false
    property string detail: ""

    implicitHeight: words.implicitHeight + Skin.px(22)
    ringGap: 0
    Accessible.role: Accessible.CheckBox
    Accessible.checked: root.on

    Rectangle { anchors { fill: parent; leftMargin: -Skin.px(12); rightMargin: -Skin.px(12) } radius: root.radius; color: Skin.light(root.lit ? 0.07 : 0) }
    Column {
        id: words
        anchors { left: parent.left; right: knob.left; rightMargin: Skin.px(12); verticalCenter: parent.verticalCenter }
        spacing: Skin.px(3)
        Txt { width: parent.width; role: "label"; size: 15; text: root.label }
        Txt { width: parent.width; visible: root.detail.length > 0; role: "small"; text: root.detail; color: Skin.aisle; wrapMode: Text.Wrap }
    }
    Rectangle {
        id: knob
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: Skin.px(44); height: Skin.px(26); radius: height / 2
        color: root.on ? Skin.screen : "transparent"
        border.width: Skin.px(2)
        border.color: root.on ? Skin.screen : Skin.aisle
        Rectangle {
            width: Skin.px(14); height: width; radius: width / 2
            y: Skin.px(6)
            x: root.on ? parent.width - width - Skin.px(6) : Skin.px(6)
            color: root.on ? Skin.room : Skin.aisle
            Behavior on x { NumberAnimation { duration: Skin.ms(160); easing.type: Easing.OutCubic } }
        }
    }
}
