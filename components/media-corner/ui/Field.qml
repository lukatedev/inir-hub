import QtQuick

// A line to type in, with its label above.
FocusScope {
    id: root

    readonly property bool navStop: true
    property string zone: "page"
    property string label: ""
    property string hint: ""
    property bool secret: false
    property string icon: ""
    property alias text: input.text
    property real size: 15
    signal accepted()

    implicitHeight: (root.label ? caption.height + Skin.px(6) : 0) + Skin.px(root.size * 2 + 16)
    implicitWidth: Skin.px(320)

    Txt { id: caption; visible: root.label.length > 0; role: "small"; text: root.label; color: Skin.aisle }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Skin.px(root.size * 2 + 16)
        radius: Skin.control
        color: Skin.seat
        border.width: input.activeFocus ? Skin.px(2) : 1
        border.color: input.activeFocus ? Skin.screen : Skin.rule

        Icon {
            id: sign
            visible: root.icon.length > 0
            anchors { left: parent.left; leftMargin: Skin.px(14); verticalCenter: parent.verticalCenter }
            text: root.icon
            color: Skin.aisle
        }
        TextInput {
            id: input
            focus: true
            anchors { fill: parent; leftMargin: sign.visible ? Skin.px(48) : Skin.px(14); rightMargin: Skin.px(14) }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Skin.screen
            selectionColor: Skin.screen
            selectedTextColor: Skin.room
            font.family: Skin.face
            font.pixelSize: Skin.px(root.size)
            echoMode: root.secret ? TextInput.Password : TextInput.Normal
            activeFocusOnTab: true
            Accessible.name: root.label || root.hint
            onAccepted: root.accepted()
        }
        Txt {
            anchors.fill: input
            verticalAlignment: Text.AlignVCenter
            visible: input.text.length === 0
            size: root.size
            text: root.hint
            color: Skin.aisle
        }
        HoverHandler { cursorShape: Qt.IBeamCursor }
    }
}
