import QtQuick

// One of a few words to pick from; the chosen one is lit. Used for genres, seasons and options.
Pressable {
    id: root

    property bool on: false

    implicitHeight: Skin.px(38)
    implicitWidth: text.implicitWidth + Skin.px(26)
    radius: Skin.px(8)
    Accessible.checked: root.on

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.on ? Skin.screen : root.lit ? Skin.light(0.2) : Skin.light(0.09)
        Behavior on color { ColorAnimation { duration: Skin.ms(140) } }
    }
    Txt {
        id: text
        anchors.centerIn: parent
        role: "label"
        text: root.label
        color: root.on ? Skin.room : Skin.screen
    }
}
