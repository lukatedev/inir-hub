pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property bool open: false
    property string title: ""
    property int sheetWidth: Math.round(StudioSkin.unit * 44)
    property int sheetMaxHeight: Math.round(parent ? parent.height * 0.88 : StudioSkin.unit * 44)
    default property alias content: bodyColumn.data
    signal closeRequested()

    anchors.fill: parent
    visible: root.open
    z: 60

    Rectangle {
        anchors.fill: parent
        color: StudioSkin.scrim
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: dialog
        anchors.centerIn: parent
        width: Math.min(root.sheetWidth, root.width - StudioSkin.padPage * 2)
        height: Math.min(root.sheetMaxHeight, header.height + scroll.contentHeight + StudioSkin.gapLg * 2)
        radius: StudioSkin.radiusLg
        color: StudioSkin.surface
        border.width: 1
        border.color: StudioSkin.edgeStrong
        clip: true

        MouseArea { anchors.fill: parent }

        RowLayout {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: StudioSkin.gapMd
            height: StudioSkin.controlH
            StText {
                Layout.fillWidth: true
                text: root.title
                role: "heading"
                elide: Text.ElideRight
            }
            StButton {
                glyph: "close"
                variant: "ghost"
                compact: true
                onClicked: root.closeRequested()
            }
        }

        Flickable {
            id: scroll
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: StudioSkin.gapMd
            anchors.rightMargin: StudioSkin.gapMd
            anchors.bottomMargin: StudioSkin.gapMd
            contentWidth: width
            contentHeight: bodyColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: bodyColumn
                width: scroll.width
                spacing: StudioSkin.gapMd
            }
        }
    }
}
