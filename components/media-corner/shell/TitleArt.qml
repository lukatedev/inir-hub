import QtQuick
import "../ui"

// A title in its own lettering when the catalogue has it, and in the Corner's poster lettering when not.
Item {
    id: root

    property var item: ({})
    property real tall: Skin.px(150)
    readonly property bool drawn: logo.status === Image.Ready

    height: drawn ? logo.paintedHeight : name.implicitHeight

    Image {
        id: logo
        source: root.item.logo ?? ""
        width: Math.min(root.width, Skin.px(430))
        height: root.tall
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        asynchronous: true
        sourceSize.width: 800
        opacity: root.drawn ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Skin.ms(300) } }
        Accessible.role: Accessible.StaticText
        Accessible.name: root.item.title ?? ""
    }
    Txt {
        id: name
        visible: !root.drawn && logo.status !== Image.Loading
        width: root.width
        role: "display"
        size: String(root.item.title ?? "").length > 26 ? 46 : 64
        text: root.item.title ?? ""
        wrapMode: Text.Wrap
        maximumLineCount: 3
    }
}
