import QtQuick
import Quickshell.Widgets
import qs.modules.common.widgets
import "../skin"

// A preset drawn small: its wallpaper, the bar and the dock on the edges it puts them, and a window in its colours.
// What the preset does not say is left out: no wallpaper shows its background, no palette shows no window.
ClippingRectangle {
    id: root
    required property var preset
    readonly property var swatch: root.preset.swatch
    readonly property color plate: root.swatch ? root.swatch.surface : PrSkin.sheet
    readonly property real unit: root.height / 14

    implicitHeight: width * 10 / 16
    radius: PrSkin.radius
    color: root.swatch ? root.swatch.back : PrSkin.plate
    Accessible.ignored: true

    ThumbnailImage {
        anchors.fill: parent
        visible: root.preset.wallpaper !== ""
        sourcePath: root.preset.wallpaper
        sourceSize: Qt.size(Math.max(256, root.width), Math.max(160, root.height))
        fillMode: Image.PreserveAspectCrop
    }
    component Strip: Rectangle {
        property string edge: ""
        property real reach: 1
        property real gap: 0
        readonly property bool upright: edge === "left" || edge === "right"
        visible: edge !== ""
        width: upright ? root.unit * 1.2 : root.width * reach
        height: upright ? root.height * reach : root.unit * 1.2
        x: edge === "left" ? gap : edge === "right" ? root.width - width - gap : (root.width - width) / 2
        y: edge === "top" ? gap : edge === "bottom" ? root.height - height - gap : (root.height - height) / 2
        color: root.plate
    }
    Strip { edge: root.preset.edges.bar }
    Strip { edge: root.preset.edges.dock; reach: 0.4; gap: root.unit * 0.6; radius: root.unit * 0.4 }

    Rectangle {
        visible: root.swatch !== null
        anchors.centerIn: parent
        width: root.width * 0.5
        height: root.height * 0.42
        radius: root.unit * 0.6
        color: root.plate
        Text {
            x: root.unit
            anchors.verticalCenter: parent.verticalCenter
            text: "Aa"
            font.family: PrSkin.family
            font.pixelSize: root.unit * 2.2
            color: root.swatch ? root.swatch.text : PrSkin.text
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: root.unit
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.unit * 0.4
            Repeater {
                model: root.swatch ? [root.swatch.accent, root.swatch.second, root.swatch.third] : []
                Rectangle { required property string modelData; width: root.unit * 1.2; height: width; radius: root.unit * 0.25; color: modelData }
            }
        }
    }
}
