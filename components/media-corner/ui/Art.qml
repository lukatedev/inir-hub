import QtQuick
import "../state"

// A picture that never blinks: the new one fades in over the old one, and a title stands in while there is none.
Item {
    id: root

    property string source: ""
    property string fallback: ""
    property string title: ""
    property int fillMode: Image.PreserveAspectCrop
    property int align: Image.AlignHCenter
    property bool plate: true
    property real decodeWidth: width
    readonly property bool ready: front.status === Image.Ready
    readonly property bool failed: front.status === Image.Error
    property bool _useFallback: false

    onSourceChanged: { root._useFallback = false; Covers.ask(root.source) }

    Rectangle {
        anchors.fill: parent
        visible: root.plate && !root.ready
        color: Skin.seat
        Txt {
            anchors { fill: parent; margins: Skin.px(12) }
            visible: root.title.length > 0 && (root.failed || !root.source)
            role: "heading"
            size: Math.max(13, Math.min(24, root.width / Skin.u / 9))
            text: root.title
            wrapMode: Text.Wrap
            verticalAlignment: Text.AlignBottom
            maximumLineCount: 4
        }
    }
    Image {
        id: front
        anchors.fill: parent
        source: root._useFallback ? root.fallback : Covers.at(root.source)
        fillMode: root.fillMode
        horizontalAlignment: root.align
        asynchronous: true
        retainWhileLoading: true
        sourceSize.width: Math.ceil(root.decodeWidth / 160) * 160
        opacity: status === Image.Ready || (status === Image.Loading && implicitWidth > 0) ? 1 : 0
        onStatusChanged: if (status === Image.Error && root.fallback && !root._useFallback) root._useFallback = true
        Behavior on opacity { NumberAnimation { duration: Skin.ms(260) } }
    }
}
