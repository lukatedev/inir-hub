import QtQuick

// main: the one thing to do here. Otherwise a quiet button.
Pressable {
    id: root

    property string icon: ""
    property bool filled: true
    property bool main: false
    property bool on: false
    property bool bare: false
    readonly property color ink: root.main ? Skin.room : Skin.screen

    implicitHeight: Skin.px(44)
    implicitWidth: root.label ? row.implicitWidth + Skin.px(root.icon ? 36 : 44) : implicitHeight
    opacity: root.enabled ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.main ? (root.lit ? Skin.screen : Skin.light(0.9))
            : root.bare && !root.lit ? "transparent" : Skin.light(root.on ? 0.26 : root.lit ? 0.22 : 0.12)
        scale: root.pressed ? 0.96 : 1
        Behavior on color { ColorAnimation { duration: Skin.ms(140) } }
        Behavior on scale { NumberAnimation { duration: Skin.ms(120) } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Skin.px(8)
        Icon {
            visible: root.icon.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            fill: root.filled ? 1 : 0
            color: root.ink
        }
        Txt {
            visible: root.label.length > 0
            anchors.verticalCenter: parent.verticalCenter
            role: "label"
            text: root.label
            color: root.ink
        }
    }
}
