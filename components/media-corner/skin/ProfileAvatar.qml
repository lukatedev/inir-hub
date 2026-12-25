pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

// Circular profile avatar supporting custom user photo (file:// or https://) OR curated icon + gradient.
Rectangle {
    id: root
    property string photoUrl: ""
    property string glyph: "person"
    property string colorId: "crimson"
    property int avatarSize: Math.round(StudioSkin.unit * 2.4)
    property bool squareStyle: false

    implicitWidth: root.avatarSize
    implicitHeight: root.avatarSize
    radius: root.squareStyle ? StudioSkin.radiusMd : root.avatarSize / 2
    color: StudioSkin.avatarColor(root.colorId)
    clip: true

    readonly property bool hasPhoto: root.photoUrl.length > 0 && photoImg.status === Image.Ready

    StIcon {
        visible: !root.hasPhoto
        anchors.centerIn: parent
        glyph: root.glyph || "person"
        size: Math.round(root.avatarSize * 0.48)
        color: StudioSkin.heroInk
    }

    Image {
        id: photoImg
        anchors.fill: parent
        source: root.photoUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        sourceSize.width: 256
        sourceSize.height: 256
        visible: root.photoUrl.length > 0 && status === Image.Ready
    }
}
